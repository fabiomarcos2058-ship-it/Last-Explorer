@echo off
rem Gera dist\LastExplorer_Setup_<versao>.exe a partir de build\ (rode tools\exportar.bat antes se mudou o jogo).
cd /d "%~dp0.."
"tools\innosetup\ISCC.exe" "installer\LastExplorer.iss"
pause
