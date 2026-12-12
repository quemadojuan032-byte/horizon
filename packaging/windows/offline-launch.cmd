@echo off
setlocal
set "HORIZON_LAUNCHER_HOME=%LOCALAPPDATA%\Horizon Offline Edition\Launcher"
set "HORIZON_HOME=%LOCALAPPDATA%\Horizon Offline Edition\Game"
set "HORIZON_LAUNCHER_NO_SELF_UPDATE=1"
start "" "%~dp0horizon-launcher.exe"
