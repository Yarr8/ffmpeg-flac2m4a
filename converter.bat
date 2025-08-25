@echo off
setlocal enableextensions enabledelayedexpansion

REM ============================================
REM converter.bat — FLAC -> M4A (ALAC) converter
REM Options:
REM   -r           : recursive search in subfolders
REM   -d           : delete source .flac on successful convert
REM   -ar <Hz>     : force sample rate (digits only, e.g., 44100 or 48000)
REM   -h or /?     : show help
REM Notes:
REM   - Preserves cover art by copying video stream (if any).
REM   - Skips files if destination .m4a already exists.
REM   - Deletes source only on successful conversion.
REM ============================================

REM -------- Defaults --------
set "RECURSIVE=false"
set "DELETE=false"
set "SAMPLERATE="
set "AWAIT_AR=false"

REM -------- Parse arguments (state machine) --------
:parse_args
if "%~1"=="" (
    if /i "%AWAIT_AR%"=="true" (
        echo [ERROR] -ar requires a numeric value, e.g., 44100
        exit /b 2
    )
    goto after_args
)

set "ARG=%~1"

REM If previous token was -ar, current token must be its value
if /i "%AWAIT_AR%"=="true" (
    set "AWAIT_AR=false"
    echo %ARG%| findstr /R "^[0-9][0-9]*$" >nul
    if errorlevel 1 (
        echo [ERROR] Invalid -ar value "%ARG%". Must be digits only.
        exit /b 2
    )
    set "SAMPLERATE=%ARG%"
    shift
    goto parse_args
)

if /i "%ARG%"=="-h"  ( call :print_help & exit /b 0 )
if /i "%ARG%"=="/?"  ( call :print_help & exit /b 0 )
if /i "%ARG%"=="-r"  ( set "RECURSIVE=true"  & shift & goto parse_args )
if /i "%ARG%"=="-d"  ( set "DELETE=true"     & shift & goto parse_args )
if /i "%ARG%"=="-ar" ( set "AWAIT_AR=true"   & shift & goto parse_args )

echo [ERROR] Unknown option: "%ARG%"
call :print_help
exit /b 2

:after_args

REM -------- Check ffmpeg availability --------
where ffmpeg >nul 2>&1
if errorlevel 1 (
    echo [ERROR] ffmpeg not found in PATH.
    echo Install ffmpeg and ensure "ffmpeg.exe" is in PATH, then try again.
    exit /b 1
)

REM -------- Counters --------
set /a COUNT_CONVERTED=0
set /a COUNT_FAILED=0
set /a COUNT_SKIPPED=0

REM -------- Iterate files --------
if /i "%RECURSIVE%"=="true" (
    for /r %%F in (*.flac) do call :process_one "%%~fF"
) else (
    for %%F in (*.flac) do call :process_one "%%~fF"
)

echo.
echo ===== Summary =====
echo Converted : %COUNT_CONVERTED%
echo Failed    : %COUNT_FAILED%
echo Skipped   : %COUNT_SKIPPED%
echo ================

exit /b 0


:process_one
REM %~1 = full path to source .flac
set "SRC=%~1"
set "DST=%~dpn1.m4a"

REM Skip if destination already exists (avoid overwrite)
if exist "%DST%" (
    echo [SKIP] Destination exists: "%DST%"
    set /a COUNT_SKIPPED+=1
    goto :eof
)

echo Converting: "%SRC%"

REM Preserve cover art:
REM  -map 0    : include all input streams
REM  -c:v copy : copy embedded cover (if present)
REM  -c:a alac : encode audio to ALAC
if defined SAMPLERATE (
    ffmpeg -n -i "%SRC%" -map 0 -c:v copy -c:a alac -ar %SAMPLERATE% "%DST%"
) else (
    ffmpeg -n -i "%SRC%" -map 0 -c:v copy -c:a alac "%DST%"
)

if errorlevel 1 (
    echo [ERROR] Conversion failed: "%SRC%"
    set /a COUNT_FAILED+=1
    if exist "%DST%" del /q "%DST%" >nul 2>&1
    goto :eof
)

echo [OK] "%SRC%" ^> "%DST%"
set /a COUNT_CONVERTED+=1

if /i "%DELETE%"=="true" (
    echo Deleting source: "%SRC%"
    del /q "%SRC%"
)

goto :eof


:print_help
echo Usage:
echo   converter.bat [-r] [-d] [-ar ^<Hz^>] [-h]
echo.
echo Options:
echo   -r           Recursively search subfolders for *.flac
echo   -d           Delete source .flac after successful conversion
echo   -ar ^<Hz^>    Force sample rate in Hz (digits only, e.g., 44100 or 48000)
echo   -h, /?       Show this help
echo.
echo Notes:
echo   * Requires ffmpeg in PATH.
echo   * Output: .m4a (ALAC). Cover art is preserved.
echo   * Existing .m4a files are skipped (no overwrite).
goto :eof
