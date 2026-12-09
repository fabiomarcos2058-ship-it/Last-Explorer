# Backup do projeto Last Explorer em backups/ (zip datado).
#   powershell -ExecutionPolicy Bypass -File tools\backup.ps1          -> só código, cenas, shaders, docs e scripts (pequeno)
#   powershell -ExecutionPolicy Bypass -File tools\backup.ps1 -Full    -> inclui também game/assets (~540 MB)
# Nunca inclui: game/.godot (cache reimportável), build/, tools/ (binários), downloads/, screenshots/, references/videos.
param([switch]$Full)
$root = Split-Path -Parent $PSScriptRoot
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$stamp = Get-Date -Format "yyyy-MM-dd_HHmm"
$kind = if ($Full) { "completo" } else { "codigo" }
$dest = Join-Path $root "backups\LastExplorer_${kind}_$stamp.zip"
New-Item -ItemType Directory -Force (Join-Path $root "backups") | Out-Null

$files = @()
$files += Get-ChildItem $root -File | Where-Object { $_.Extension -in ".md", ".bat" }
$files += Get-ChildItem (Join-Path $root "docs") -Recurse -File
$files += Get-ChildItem (Join-Path $root "tools") -File
$files += Get-ChildItem (Join-Path $root "tools\scripts") -Recurse -File
$files += Get-ChildItem (Join-Path $root "references\frames") -Recurse -File
$files += Get-ChildItem (Join-Path $root "installer") -Recurse -File
$files += Get-ChildItem (Join-Path $root "game") -Recurse -File | Where-Object {
    $rel = $_.FullName.Substring($root.Length + 1)
    -not ($rel -like "game\.godot\*") -and ($Full -or -not ($rel -like "game\assets\*") -or $_.Extension -eq ".import")
}

$zip = [System.IO.Compression.ZipFile]::Open($dest, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($root.Length + 1).Replace("\", "/")
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $rel, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally { $zip.Dispose() }
"{0} arquivos -> {1} ({2:N1} MB)" -f $files.Count, $dest, ((Get-Item $dest).Length / 1MB)
