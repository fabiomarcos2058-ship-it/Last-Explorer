# Renderiza capturas de teste sem atrapalhar quem está usando o PC:
# janela no canto inferior direito, quase toda fora da tela, sem foco e sem ficar por cima.
# Uso: powershell -File tools\render.ps1 time=4 shots=bankb   (mesmos argumentos do dev/shots.tscn)
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$ShotArgs)
$root = Split-Path $PSScriptRoot -Parent
Add-Type -AssemblyName System.Windows.Forms
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$cfg = Join-Path $root "game\override.cfg"
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/no_focus=true`nwindow/size/always_on_top=false`n", (New-Object Text.UTF8Encoding $false))
try {
	$a = @('--path', (Join-Path $root 'game'), '--position', "$($b.Width - 24),$($b.Height - 24)", '--resolution', '1280x720', 'res://dev/shots.tscn', '--') + $ShotArgs
	# exe de console: a saída (tempos de GPU, erros) fica em screenshots\render_log.txt
	& (Join-Path $root 'tools\godot\Godot_v4.7.2-stable_win64_console.exe') @a 2>&1 | Out-File -Encoding utf8 (Join-Path $root 'screenshots\render_log.txt')
} finally {
	Remove-Item $cfg -ErrorAction SilentlyContinue
}