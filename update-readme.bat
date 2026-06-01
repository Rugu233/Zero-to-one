@echo off
:: ============================================================
:: zero-to-one README editor - double-click to launch
:: ============================================================

cd /d "%~dp0"
set "HERE=%CD%"

:: Convert Windows path to Unix style (e.g. C:\foo\bar -> /c/foo/bar)
set "UNIX_PATH=%HERE:\=/%"
set "UNIX_PATH=/%UNIX_PATH:~0,1%%UNIX_PATH:~2%"

set "MINTTY=C:\Program Files\Git\usr\bin\mintty.exe"
set "BASH=C:\Program Files\Git\bin\bash.exe"

if exist "%MINTTY%" (
    start "" "%MINTTY%" ^
        -o FontHeight=16 ^
        -o Font=Consolas ^
        -o BoldFont=Consolas ^
        -o BoldAsFont=yes ^
        -s 100,30 ^
        -t "zero-to-one README Editor" ^
        -h always ^
        -e "%BASH%" --login -c "cd '%UNIX_PATH%' && ./update-readme.sh"
) else (
    echo [ERROR] Git Bash not found. Please install Git.
    echo Expected path: %MINTTY%
    pause
)
