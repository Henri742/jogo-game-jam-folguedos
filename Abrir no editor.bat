@echo off
rem Abre o projeto no editor do o Godot 4.7. Procura o Godot nesta pasta, em Downloads e na Area de Trabalho.
set "P=%~dp0"
set "G="
for %%D in ("%P%" "%USERPROFILE%\Downloads" "%USERPROFILE%\Desktop") do (
  if not defined G for /f "delims=" %%F in ('dir /b /s /a-d "%%~D\Godot_v4*_win64.exe" 2^>nul ^| findstr /v /i "console"') do if not defined G set "G=%%F"
)
if not defined G (
  echo Nao achei o Godot 4.7. Baixe em https://godotengine.org/download/windows/
  echo e coloque o Godot_v4...win64.exe nesta pasta ou em Downloads.
  pause
  exit /b
)
if "%1"=="teste" (echo GODOT=%G% & exit /b)
start "" "%G%" -e --path "%P:~0,-1%"
