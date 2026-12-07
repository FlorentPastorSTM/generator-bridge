@echo off
rem Launch STM32CubeMX2 in OpenCMSIS generator mode on Windows.
rem Creates an application project (.ioc2) from a .cbuild-gen-idx.yml file, then opens it in MX.
rem Usage: launch-STM32CubeMX.bat <path\to\.cbuild-gen-idx.yml>

setlocal EnableExtensions

set "idxFile=%~1"
if "%idxFile%"=="" goto usage
set "idxFile=%idxFile:/=\%"
if not exist "%idxFile%" goto usage
for %%i in ("%idxFile%") do set "idxFile=%%~fi"

rem Exit script if the cube launcher is not found
where cube >nul 2>&1
if errorlevel 1 (
  echo STM32Cube 'cube' launcher was not found in PATH!
  exit /b 1
)

rem Create the project; the CLI prints a JSON result containing the created .ioc2 path
set "resultFile=%TEMP%\cubemx-create-%RANDOM%%RANDOM%.json"
call cube mx project create-from-cbuildgen --idx-file "%idxFile%" --override --empty-project > "%resultFile%" 2>&1
set "status=%ERRORLEVEL%"
if not "%status%"=="0" goto createfailed

rem Extract "ioc2Path" (\x22 = double quote) and unescape JSON backslashes
set "ioc2File="
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "[regex]::Match([IO.File]::ReadAllText($env:resultFile), '\x22ioc2Path\x22\s*:\s*\x22([^\x22]*)\x22').Groups[1].Value.Replace('\\','\').Replace('/','\')"`) do set "ioc2File=%%i"
if not defined ioc2File goto noioc2
if not exist "%ioc2File%" goto noioc2
del "%resultFile%" >nul 2>&1

rem Start MX on the created project (detached by default), hide console output
call cube mx start "%ioc2File%" >nul 2>&1
exit /b 0

:createfailed
type "%resultFile%"
del "%resultFile%" >nul 2>&1
echo Project creation from "%idxFile%" failed!
exit /b %status%

:noioc2
type "%resultFile%"
del "%resultFile%" >nul 2>&1
echo Could not find the created .ioc2 file!
exit /b 1

:usage
echo Usage: %~nx0 ^<path\to\.cbuild-gen-idx.yml^>
exit /b 1
