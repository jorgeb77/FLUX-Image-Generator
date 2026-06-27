@echo off
setlocal enabledelayedexpansion

:: Cambiar al directorio donde esta este script (sin importar desde donde se ejecute)
cd /d "%~dp0"

echo ============================================
echo  FLUX Image Generator - Configuracion
echo ============================================
echo.

:: ============================================================
:: PYTHON A USAR
:: Si tienes varias versiones instaladas, pon aqui la ruta
:: exacta del python.exe que quieres usar (3.10, 3.11, 3.12 o 3.13)
:: ============================================================
set "PYTHON_EXE=C:\Python312\python.exe"

:: Verificar que ese Python existe
if not exist "%PYTHON_EXE%" (
    echo ERROR: No se encontro Python en:
    echo   %PYTHON_EXE%
    echo.
    echo Ajusta la variable PYTHON_EXE al inicio de este archivo.
    echo Pythons disponibles en PATH:
    where python 2>nul
    pause
    exit /b 1
)

:: Mostrar version del Python elegido
for /f "tokens=2" %%v in ('"%PYTHON_EXE%" --version 2^>^&1') do set PYVER=%%v
echo Python seleccionado : %PYTHON_EXE%
echo Version             : %PYVER%
echo.

for /f "tokens=1,2 delims=." %%a in ("%PYVER%") do (
    set PY_MAJOR=%%a
    set PY_MINOR=%%b
)

if %PY_MAJOR% NEQ 3 (
    echo ERROR: Se requiere Python 3.x
    pause
    exit /b 1
)

if %PY_MINOR% LSS 10 (
    echo ERROR: Python %PYVER% es demasiado antiguo.
    echo PyTorch requiere Python 3.10, 3.11, 3.12 o 3.13.
    pause
    exit /b 1
)

if %PY_MINOR% GTR 13 (
    echo ADVERTENCIA: Python %PYVER% puede no ser compatible con PyTorch.
    echo Se recomienda Python 3.10 a 3.13.
    echo.
    echo Presiona ENTER para continuar de todas formas, o cierra esta ventana.
    pause
)

:: ============================================================
:: Crear entorno virtual
:: ============================================================
echo.
if exist ".venv\Scripts\python.exe" (
    echo Entorno virtual ya existe, omitiendo creacion.
) else (
    echo Creando entorno virtual .venv con Python %PYVER%...
    "%PYTHON_EXE%" -m venv .venv
    if errorlevel 1 (
        echo ERROR: No se pudo crear el entorno virtual.
        pause
        exit /b 1
    )
)

echo Activando entorno virtual...
call ".venv\Scripts\activate.bat"

echo Actualizando pip...
python -m pip install --upgrade pip --quiet

:: ============================================================
:: Detectar GPU NVIDIA y version CUDA para elegir el wheel
:: correcto de PyTorch
::
:: Mapa de versiones:
::   CUDA 13.x  -> cu128  (RTX 5000 Blackwell)
::   CUDA 12.x  -> cu124  (RTX 4000 Ada)
::   CUDA 11.x  -> cu118  (RTX 3000 Ampere)
::   Sin GPU    -> cpu
:: ============================================================
echo.
echo Detectando GPU NVIDIA...

set "TORCH_URL=https://download.pytorch.org/whl/cpu"
set "GPU_MSG=No se detecto GPU NVIDIA - instalando PyTorch para CPU"
set "CUDA_MAJOR=0"

nvidia-smi >nul 2>&1
if not errorlevel 1 (
    for /f "tokens=*" %%L in ('nvidia-smi 2^>nul ^| findstr /i "CUDA Version"') do (
        set "CUDA_LINE=%%L"
    )

    if defined CUDA_LINE (
        set "AFTER=!CUDA_LINE:*CUDA Version: =!"
        for /f "tokens=1 delims=. " %%M in ("!AFTER!") do set "CUDA_MAJOR=%%M"
    )

    if !CUDA_MAJOR! GEQ 13 (
        set "TORCH_URL=https://download.pytorch.org/whl/cu128"
        set "GPU_MSG=GPU NVIDIA con CUDA !CUDA_MAJOR!.x (Blackwell) - PyTorch cu128"
    ) else if !CUDA_MAJOR! GEQ 12 (
        set "TORCH_URL=https://download.pytorch.org/whl/cu124"
        set "GPU_MSG=GPU NVIDIA con CUDA !CUDA_MAJOR!.x - PyTorch cu124"
    ) else if !CUDA_MAJOR! GEQ 11 (
        set "TORCH_URL=https://download.pytorch.org/whl/cu118"
        set "GPU_MSG=GPU NVIDIA con CUDA !CUDA_MAJOR!.x - PyTorch cu118"
    ) else (
        set "TORCH_URL=https://download.pytorch.org/whl/cu128"
        set "GPU_MSG=GPU NVIDIA detectada (CUDA version no reconocida) - PyTorch cu128"
    )
)

echo %GPU_MSG%
echo.

:: ============================================================
:: Instalar PyTorch con el wheel correcto
:: ============================================================
echo Instalando PyTorch...
echo URL: %TORCH_URL%
echo (puede tardar varios minutos segun la conexion)...
echo.

pip install torch torchvision --index-url %TORCH_URL%
if errorlevel 1 (
    echo.
    echo ERROR: Fallo la instalacion de PyTorch.
    echo Verifica tu conexion a internet e intenta de nuevo.
    pause
    exit /b 1
)

:: Verificar que CUDA quedo habilitado
if not "%TORCH_URL%"=="https://download.pytorch.org/whl/cpu" (
    echo.
    echo Verificando soporte CUDA en PyTorch instalado...
    python -c "import torch; cuda=torch.cuda.is_available(); gpu=torch.cuda.get_device_name(0) if cuda else 'N/A'; print('  CUDA disponible : ' + str(cuda)); print('  GPU detectada   : ' + gpu); print('  Version PyTorch : ' + torch.__version__)"
    echo.
)

:: ============================================================
:: Instalar el resto de dependencias
:: ============================================================
echo Instalando dependencias (diffusers, fastapi, etc.)...
pip install -r "%~dp0requirements.txt"
if errorlevel 1 (
    echo.
    echo ERROR: Fallo la instalacion de dependencias.
    pause
    exit /b 1
)

echo.
echo ============================================
echo  Configuracion completada exitosamente!
echo ============================================
echo.
echo IMPORTANTE - Pasos siguientes:
echo  1. Crea una cuenta en https://huggingface.co
echo  2. Acepta la licencia FLUX.1-dev en:
echo     https://huggingface.co/black-forest-labs/FLUX.1-dev
echo  3. Genera un token en:
echo     https://huggingface.co/settings/tokens
echo  4. Ingresa el token en la app de Delphi y guarda la configuracion
echo.
echo NOTA: El modelo ya descargado en tu carpeta Modelos no se volvera a descargar.
echo.
pause
