@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0..\.." || exit /b 1
set "GODOT=.\engine\Godot_v4.5.2-stable_win64_console.exe"
if not exist "%GODOT%" goto :fail
"%GODOT%" --headless --path . --script tools/sprites/inspect.gd
if errorlevel 1 goto :fail
"%GODOT%" --headless --path . --import
if errorlevel 1 goto :fail
echo Sprite import complete. Start the project version to play.
popd
if /i not "%~1"=="--quiet" pause
exit /b 0
:fail
popd
echo Import stopped. Check the messages above and correct the source file.
if /i not "%~1"=="--quiet" pause
exit /b 1
