@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Portable Godot 4.7.2 Standard for Riverwatch. No admin rights or global install.
set "PROJECT=%~dp0village"
set "OUT=%PROJECT%\build\windows"
set "ENGINE=Godot_v4.7.2-stable_win64"
set "TPL=export_templates\4.7.2.stable\windows_release_x86_64.exe"
if not exist "%PROJECT%\project.godot" goto missing
if not exist "%PROJECT%\export_presets.cfg" goto missing

rem Reuse the standard installation described in the earlier instructions.
set "TOOLS=C:\Tools\Godot"
if exist "%TOOLS%\%ENGINE%.exe" if exist "%TOOLS%\%ENGINE%_console.exe" if exist "%APPDATA%\Godot\%TPL%" goto build

if not defined LOCALAPPDATA goto failed
set "TOOLS=%LOCALAPPDATA%\War_RTS\Godot-4.7.2"
set "TEMPLATE=%TOOLS%\editor_data\%TPL%"
set "BASE=https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable"
if not exist "%TOOLS%" mkdir "%TOOLS%"
if not exist "%TOOLS%" goto failed
if not exist "%TOOLS%\_sc_" type nul > "%TOOLS%\_sc_"
if not exist "%TOOLS%\_sc_" goto failed
if exist "%TOOLS%\%ENGINE%.exe" if exist "%TOOLS%\%ENGINE%_console.exe" if exist "%TOOLS%\editor.ready" goto template

echo Downloading the official Godot 4.7.2 editor ...
set "ARCHIVE=%TOOLS%\editor.zip"
curl.exe --fail --location --retry 2 --progress-bar --output "%ARCHIVE%" "%BASE%_win64.exe.zip"
if errorlevel 1 goto failed
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "if ((Get-FileHash -LiteralPath $env:ARCHIVE -Algorithm SHA512).Hash -ne '83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993') { throw 'Godot checksum mismatch' };" ^
  "Expand-Archive -LiteralPath $env:ARCHIVE -DestinationPath $env:TOOLS -Force"
if errorlevel 1 goto failed
if not exist "%TOOLS%\%ENGINE%.exe" goto failed
if not exist "%TOOLS%\%ENGINE%_console.exe" goto failed
type nul > "%TOOLS%\editor.ready"
del /q "%ARCHIVE%"

:template
if exist "%TEMPLATE%" goto build
echo Downloading the official Windows x64 release template ...
rem Only the compressed bytes of templates/windows_release_x86_64.exe in the
rem pinned 4.7.2 TPZ. Update range and both SHA256 checks together on upgrades.
set "PART=%TOOLS%\windows.deflate"
curl.exe --fail --location --retry 2 --progress-bar --range 1243455810-1281346115 --max-filesize 37890306 --output "%PART%" "%BASE%_export_templates.tpz"
if errorlevel 1 goto failed
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "if ((Get-FileHash -LiteralPath $env:PART -Algorithm SHA256).Hash -ne '7c34e5082ce8b686cfb52c37f7490419c1bfab8666cce19efb9c47308d976ae1') { throw 'Unexpected template download' };" ^
  "$tmp = $env:TEMPLATE + '.tmp'; [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($tmp));" ^
  "$src = [IO.File]::OpenRead($env:PART); $zip = [IO.Compression.DeflateStream]::new($src, [IO.Compression.CompressionMode]::Decompress);" ^
  "try { $dst = [IO.File]::Create($tmp); try { $zip.CopyTo($dst) } finally { $dst.Dispose() } } finally { $zip.Dispose() };" ^
  "if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne 'd34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562') { throw 'Template checksum mismatch' };" ^
  "[IO.File]::Move($tmp, $env:TEMPLATE)"
if errorlevel 1 goto failed
if not exist "%TEMPLATE%" goto failed
del /q "%PART%"

:build
echo [1/2] Importing Riverwatch ...
"%TOOLS%\%ENGINE%_console.exe" --headless --path "%PROJECT%" --import
if errorlevel 1 goto failed
if not exist "%OUT%" mkdir "%OUT%"
if not exist "%OUT%" goto failed
echo [2/2] Creating Riverwatch.exe ...
set "TMPGAME=%OUT%\Riverwatch-%RANDOM%.exe"
if exist "%TMPGAME%" goto failed
"%TOOLS%\%ENGINE%_console.exe" --headless --path "%PROJECT%" --export-release "Windows Desktop" "%TMPGAME%"
if errorlevel 1 goto failed
if not exist "%TMPGAME%" goto failed
move /y "%TMPGAME%" "%OUT%\Riverwatch.exe" >nul
if errorlevel 1 goto failed
echo Ready: "%OUT%\Riverwatch.exe"
if /i "%~1"=="--build-only" exit /b 0
start "" /d "%OUT%" "%OUT%\Riverwatch.exe"
exit /b 0

:missing
echo Missing village\project.godot or export_presets.cfg. Run this file in the War_RTS source folder.
:failed
echo Build failed. Check the messages above and close any running copy of Riverwatch.
if /i not "%~1"=="--build-only" pause
exit /b 1
