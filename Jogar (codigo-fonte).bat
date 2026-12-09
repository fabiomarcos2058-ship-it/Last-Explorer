@echo off
rem Executa direto do codigo-fonte (pasta game), sem exportar.
cd /d "%~dp0"
start "" "tools\godot\Godot_v4.7.2-stable_win64.exe" --path game %*
