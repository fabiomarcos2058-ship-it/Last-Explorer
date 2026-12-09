# Verifica scripts do projeto: importa (headless) e lista erros de script/parse.
param([switch]$Import)
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$g = Join-Path $root "tools\godot\Godot_v4.7.2-stable_win64_console.exe"
$proj = Join-Path $root "game"
$out = & $g --headless --path $proj --import 2>&1 | ForEach-Object { "$_" }
$out | Where-Object { $_ -match 'SCRIPT ERROR|Parse Error|ERROR:|WARNING: .*gd|at: ' -and $_ -notmatch '\[ *\d+% \]' } | Select-Object -First 80
