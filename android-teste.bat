@echo off
setlocal
where py >nul 2>&1
if errorlevel 1 goto python
py -3 --version >nul 2>&1
if errorlevel 1 goto python
py -3 "%~dp0tools\android_test.py" %*
exit /b %errorlevel%
:python
where python >nul 2>&1
if errorlevel 1 goto missing
python "%~dp0tools\android_test.py" %*
exit /b %errorlevel%
:missing
echo Python 3 nao encontrado.
exit /b 1
