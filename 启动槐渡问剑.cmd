@echo off
setlocal EnableExtensions DisableDelayedExpansion
for /f "tokens=2 delims=:" %%C in ('chcp') do set "OLDCP=%%C"
chcp 65001 >nul
rem Keep multibyte strings before all jumps. CMD seeks to labels by byte offset.
set "GAME=槐渡问剑"
set "BOOK=文案剧本"
set "BAG=卷册"
set "PREPARE=首次运行，正在准备槐渡镇的场景、字库与声音，请稍候。"
set "MISSING=文件未齐。请完整解压后启动，保留同目录下的游戏程序和资源包。"
set "NOIMPORT=资源导入失败。请检查上方提示及目录写入权限。"
set "NOSTART=启动失败。请检查游戏文件及显卡驱动。"
set "NODIR=无法打开游戏目录，请先解压到可读写的本地文件夹。"
pushd "%~dp0" || goto :badpath
if exist "project.godot" goto :project

rem Windows release. Both game files must stay together.
if not exist ".\%GAME%.exe" goto :incomplete
if not exist ".\%GAME%.pck" goto :incomplete
start "" ".\%GAME%.exe" --rendering-method forward_plus %*
if errorlevel 1 goto :launchfailed
goto :ok

:project
set "APP=.\engine\Godot_v4.5.2-stable_win64.exe"
set "IMPORTER=.\engine\Godot_v4.5.2-stable_win64_console.exe"
if not exist "%APP%" goto :incomplete
if not exist "scenes\Ferry.tscn" goto :incomplete
if not exist "data\%BOOK%.json" goto :incomplete
if not exist "data\%BAG%.json" goto :incomplete
if not exist "assets\fonts\NotoSerifSC-VF.ttf" goto :incomplete
call :cache
if not errorlevel 1 goto :play
if not exist "%IMPORTER%" goto :incomplete
echo %PREPARE%
"%IMPORTER%" --headless --path . --import
if errorlevel 1 goto :importfailed
call :cache
if errorlevel 1 goto :importfailed

:play
start "" "%APP%" --path . --rendering-method forward_plus %*
if errorlevel 1 goto :launchfailed
:ok
popd
if defined OLDCP chcp %OLDCP% >nul
exit /b 0

:cache
if not exist ".godot\uid_cache.bin" exit /b 1
if not exist ".godot\imported\huaidu.glb-*.scn" exit /b 1
if not exist ".godot\imported\hero_wuxia.png-*.ctex" exit /b 1
if not exist ".godot\imported\rival_wuxia.png-*.ctex" exit /b 1
if not exist ".godot\imported\sockets.png-*.ctex" exit /b 1
if not exist ".godot\imported\tingming.png-*.ctex" exit /b 1
if not exist ".godot\imported\wind.png-*.ctex" exit /b 1
if not exist ".godot\imported\currents.png-*.ctex" exit /b 1
if not exist ".godot\imported\boarding.png-*.ctex" exit /b 1
if not exist ".godot\imported\steel.png-*.ctex" exit /b 1
if not exist ".godot\imported\air.png-*.ctex" exit /b 1
if not exist ".godot\imported\lingjian.png-*.ctex" exit /b 1
if not exist ".godot\imported\armory.png-*.ctex" exit /b 1
if not exist ".godot\imported\sword_forms.svg-*.ctex" exit /b 1
if not exist ".godot\imported\xuan.png-*.ctex" exit /b 1
if not exist ".godot\imported\chop.png-*.ctex" exit /b 1
if not exist ".godot\imported\NotoSerifSC-VF.ttf-*.fontdata" exit /b 1
if not exist ".godot\imported\portrait_wenyan.svg-*.ctex" exit /b 1
if not exist ".godot\imported\ref_bgm.ogg-*.oggvorbisstr" exit /b 1
if not exist ".godot\imported\duel.ogg-*.oggvorbisstr" exit /b 1
if not exist ".godot\imported\chime3_01.wav-*.sample" exit /b 1
if not exist ".godot\imported\2_note1.wav-*.sample" exit /b 1
if not exist ".godot\imported\execute3_01.wav-*.sample" exit /b 1
if not exist ".godot\imported\swing3_04.wav-*.sample" exit /b 1
if not exist ".godot\imported\parry_glow.png-*.ctex" exit /b 1
if not exist ".godot\imported\river_wash.png-*.ctex" exit /b 1
exit /b 0

:incomplete
echo %MISSING%
goto :failed
:importfailed
echo %NOIMPORT%
goto :failed
:launchfailed
echo %NOSTART%
:failed
popd
goto :error
:badpath
echo %NODIR%
:error
pause
if defined OLDCP chcp %OLDCP% >nul
exit /b 1

