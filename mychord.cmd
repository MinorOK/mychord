@echo off
setlocal
node "%~dp0tool\mychord.mjs" %*
exit /b %errorlevel%
