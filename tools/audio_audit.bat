@echo off
rem The audio audit: listen to every line a player says beside his or her model,
rem approve it or ask for it again with a note, or ask for a whole new voice
rem (see tools/audio_audit.gd). What is marked is kept in resources/audio_audit.json.
rem
rem Usage: tools\audio_audit.bat [player=<id>] [report]
rem   player=cool_hand_fuji   opens on that player
rem   report                  prints what is asked for again, without a window
rem Set GODOT to the Godot console exe if it is not where this file expects it.
setlocal
if "%GODOT%"=="" set GODOT=C:\Users\Andre\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
cd /d "%~dp0.."
set HEADLESS=
if "%1"=="report" set HEADLESS=--headless
"%GODOT%" %HEADLESS% --path . res://tools/audio_audit.tscn -- %*
endlocal
