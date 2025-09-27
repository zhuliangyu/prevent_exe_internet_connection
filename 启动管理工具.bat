@echo off
echo 正在以管理员权限启动程序联网管理工具...
powershell -Command "Start-Process PowerShell -ArgumentList '-ExecutionPolicy Bypass -File \"%~dp0gui_script.ps1\"' -Verb RunAs"
pause