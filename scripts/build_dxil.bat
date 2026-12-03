@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
set "ROOT=%SCRIPT_DIR%.."
set "SRC=%ROOT%\postfx-src\vector_mb_00.hlsl"
set "OUT=%ROOT%\postfx\vector_mb_00.dxil"

if not exist "%ROOT%\postfx" mkdir "%ROOT%\postfx"

set "DXC="
for /f "delims=" %%I in ('dir /b /s "C:\Program Files (x86)\Windows Kits\10\bin\*\x64\dxc.exe" 2^>nul ^| sort /r') do (
  if not defined DXC set "DXC=%%I"
)

if not defined DXC (
  echo Could not find dxc.exe in the Windows 10 SDK.
  echo Install the DirectX Shader Compiler / Windows SDK first.
  exit /b 1
)

echo Using DXC: %DXC%
"%DXC%" -T cs_6_0 -E main -Fo "%OUT%" "%SRC%"
if errorlevel 1 (
  echo DXC compilation failed.
  exit /b 1
)

echo Built: %OUT%
exit /b 0
