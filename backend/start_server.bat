@echo off
cd /d "%~dp0"
echo Iniciando servidor FLUX Image Generator...
call ".venv\Scripts\activate.bat"
python "%~dp0server.py" %*
