@echo off
rem Reexporta o pacote do jogo (build\LastExplorer.pck) a partir da pasta game.
cd /d "%~dp0.."
if not exist build mkdir build
if not exist build\LastExplorer.exe copy /y "tools\godot\Godot_v4.7.2-stable_win64.exe" build\LastExplorer.exe
"tools\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path game --export-pack "Windows Desktop" "../build/LastExplorer.pck"
pause
