@echo off
python --version >nul 2>&1
if errorlevel 1 py --version >nul 2>&1
if errorlevel 1 (
  echo Falta Python 3.10 o mas nuevo. Instalalo desde https://www.python.org/downloads/
  echo o con: winget install -e --id Python.Python.3.13 --scope user
  pause
  exit /b 1
)
if exist "%USERPROFILE%\powerbi-puente" (
  echo Ya existe %USERPROFILE%\powerbi-puente; no se toca.
) else (
  xcopy "%~dp0archivos" "%USERPROFILE%\powerbi-puente" /E /I /Q
  echo Puente instalado. Lee LEEME.md en esa carpeta.
)
if not exist "%USERPROFILE%\.claude\skills\powerbi-puente" (
  xcopy "%~dp0archivos\skill" "%USERPROFILE%\.claude\skills\powerbi-puente" /E /I /Q
  echo Claude ya sabe usar el puente.
)
pause
