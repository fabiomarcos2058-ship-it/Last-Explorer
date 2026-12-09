@echo off
rem Executa a build de teste (build\LastExplorer.exe + LastExplorer.pck).
rem Pular o menu: Jogar.bat -- start=4,0   (horario 0-5: manha..madrugada; ponto de partida 0..)
cd /d "%~dp0build"
start "" "LastExplorer.exe" %*
