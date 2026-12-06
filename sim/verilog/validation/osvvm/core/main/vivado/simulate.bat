:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::                                            __ _      _     _                  ::
::                                           / _(_)    | |   | |                 ::
::                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |                 ::
::               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |                 ::
::              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |                 ::
::               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|                 ::
::                  | |                                                          ::
::                  |_|                                                          ::
::                                                                               ::
::                                                                               ::
::              Peripheral for MPSoC                                             ::
::              Multi-Processor System on Chip                                   ::
::                                                                               ::
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::

:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::                                                                               ::
:: Copyright (c) 2015-2016 by the author(s)                                      ::
::                                                                               ::
:: Permission is hereby granted, free of charge, to any person obtaining a copy  ::
:: of this software and associated documentation files (the "Software"), to deal ::
:: in the Software without restriction, including without limitation the rights  ::
:: to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ::
:: copies of the Software, and to permit persons to whom the Software is         ::
:: furnished to do so, subject to the following conditions:                      ::
::                                                                               ::
:: The above copyright notice and this permission notice shall be included in    ::
:: all copies or substantial portions of the Software.                           ::
::                                                                               ::
:: THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ::
:: IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ::
:: FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ::
:: AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ::
:: LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ::
:: OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ::
:: THE SOFTWARE.                                                                 ::
::                                                                               ::
:: ============================================================================= ::
:: Author(s):                                                                    ::
::   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ::
::                                                                               ::
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::

@echo off
setlocal
call ../../../../../../../settings64_vivado.bat
if errorlevel 1 exit /b %errorlevel%

powershell -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop'; $sourceDir = $env:OSVVM_SRC; $temporaryDir = $null;" ^
  "try { if (-not $sourceDir) {" ^
  "  $temporaryDir = Join-Path ([IO.Path]::GetTempPath()) ('noc-osvvm-' + [guid]::NewGuid());" ^
  "  New-Item -ItemType Directory -Path $temporaryDir | Out-Null;" ^
  "  $revision = '0042ec469302291a2324625874adaa7539ef0f97';" ^
  "  $zip = Join-Path $temporaryDir 'source.zip';" ^
  "  Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 ('https://codeload.github.com/OSVVM/OSVVM/zip/' + $revision) -OutFile $zip;" ^
  "  Expand-Archive -LiteralPath $zip -DestinationPath $temporaryDir;" ^
  "  $sourceDir = Join-Path $temporaryDir ('OSVVM-' + $revision);" ^
  "}; $sources = @('NamePkg','SortListPkg_int','RandomBasePkg','RandomPkg','MessagePkg','CoveragePkg') | ForEach-Object { Join-Path $sourceDir ($_ + '.vhd') };" ^
  "& xvhdl --2008 --work osvvm @sources; exit $LASTEXITCODE" ^
  "} finally { if ($temporaryDir) { Remove-Item -LiteralPath $temporaryDir -Recurse -Force } }"
if errorlevel 1 exit /b %errorlevel%

xelab peripheral_noc_traffic_testbench -prj system.prj -L osvvm -timescale 1ns/1ps
if errorlevel 1 exit /b %errorlevel%
xsim -R peripheral_noc_traffic_testbench
if errorlevel 1 exit /b %errorlevel%
set "pass_message=NoC suite PASS"
for %%I in ("..") do for %%D in ("%%~fI") do if /i "%%~nxD"=="topology" set "pass_message=NoC core PASS"
findstr /C:"%pass_message%" xsim.log >nul || exit /b 1
pause
