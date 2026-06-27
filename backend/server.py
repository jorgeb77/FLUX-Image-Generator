"""
FLUX Image Generator - Servidor Local
Usa HuggingFace Diffusers con el modelo FLUX.1-dev
Expone una API REST en http://127.0.0.1:8787
"""
import argparse
import logging
import os
import sys
import threading
import uuid
from pathlib import Path
from typing import Optional

import uvicorn
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="FLUX Image Generator", version="1.0.0")

# Estado global
pipe             = None
model_loaded     = False
loading_progress = 0
loading_message  = "Servidor iniciado, cargando modelo..."
dispositivo_activo = "desconocido"
gpu_nombre       = ""
cancel_event     = threading.Event()
generando_actual = False
paso_actual      = 0
pasos_totales    = 0


# --------------------------------------------------------------------------- #
#  Esquemas de datos                                                          #
# --------------------------------------------------------------------------- #

class GenerarRequest(BaseModel):
    prompt: str = Field(..., min_length=1, max_length=2000)
    ancho:  int   = Field(default=1024, ge=256, le=2048, multiple_of=8)
    alto:   int   = Field(default=1024, ge=256, le=2048, multiple_of=8)
    pasos:  int   = Field(default=25, ge=1, le=150)
    guia:   float = Field(default=3.5, ge=0.0, le=20.0)
    semilla: Optional[int] = Field(default=-1)
    directorio_salida: str = Field(default="")


class GenerarResponse(BaseModel):
    status: str
    ruta_imagen: str
    semilla_usada: int
    ancho: int
    alto: int


class HealthResponse(BaseModel):
    status: str
    modelo_cargado: bool
    mensaje: str
    progreso: int
    dispositivo: str = ""
    gpu_nombre: str  = ""
    generando: bool = False
    paso: int = 0
    pasos_totales: int = 0


# --------------------------------------------------------------------------- #
#  Endpoints                                                                  #
# --------------------------------------------------------------------------- #

@app.get("/health", response_model=HealthResponse)
def health():
    return HealthResponse(
        status="ok" if model_loaded else "cargando",
        modelo_cargado=model_loaded,
        mensaje=loading_message,
        progreso=loading_progress,
        dispositivo=dispositivo_activo,
        gpu_nombre=gpu_nombre,
        generando=generando_actual,
        paso=paso_actual,
        pasos_totales=pasos_totales
    )


@app.post("/cancelar")
def cancelar():
    cancel_event.set()
    logger.info("Cancelacion solicitada por el cliente.")
    return {"status": "ok"}


@app.post("/generar", response_model=GenerarResponse)
def generar(req: GenerarRequest):
    global pipe, model_loaded, generando_actual, paso_actual, pasos_totales

    if not model_loaded:
        raise HTTPException(status_code=503, detail="Modelo no cargado aun, espera unos minutos")

    if generando_actual:
        raise HTTPException(status_code=409, detail="Ya hay una generacion en curso")

    try:
        import torch

        generando_actual = True
        paso_actual = 0
        pasos_totales = req.pasos
        
        semilla_usada = req.semilla
        if semilla_usada is None or semilla_usada < 0:
            semilla_usada = int(torch.randint(0, 2**31 - 1, (1,)).item())

        generador = torch.Generator().manual_seed(semilla_usada)

        logger.info(f"Generando {req.ancho}x{req.alto}, pasos={req.pasos}, guia={req.guia}")
        logger.info(f"Prompt: {req.prompt[:80]}...")

        # Limpiar flag de cancelacion antes de iniciar
        cancel_event.clear()

        def simple_callback(pipe, step, timestep, callback_kwargs):
            global paso_actual
            paso_actual = step + 1
            if cancel_event.is_set():
                raise Exception("CANCELLED")
            return callback_kwargs

        logger.info("Iniciando pipeline de generacion...")
        resultado = pipe(
            prompt=req.prompt,
            height=req.alto,
            width=req.ancho,
            num_inference_steps=req.pasos,
            guidance_scale=req.guia,
            generator=generador,
            callback_on_step_end=simple_callback,
            callback_on_step_end_tensor_inputs=["latents"]
        )

        imagen = resultado.images[0]

        if req.directorio_salida:
            dir_salida = Path(req.directorio_salida)
        else:
            dir_salida = Path.home() / "Pictures" / "FLUX Images"

        dir_salida.mkdir(parents=True, exist_ok=True)

        nombre = f"flux_{uuid.uuid4().hex[:12]}.png"
        ruta = dir_salida / nombre
        imagen.save(str(ruta), format="PNG")

        logger.info(f"Imagen guardada: {ruta}")

        return GenerarResponse(
            status="ok",
            ruta_imagen=str(ruta.absolute()),
            semilla_usada=semilla_usada,
            ancho=req.ancho,
            alto=req.alto,
        )

    except Exception as e:
        if "CANCELLED" in str(e):
            logger.info("Generacion detenida por cancelacion del usuario.")
            raise HTTPException(status_code=499, detail="Generacion cancelada por el usuario")
        
        logger.error(f"Error en generacion: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))
    
    finally:
        generando_actual = False
        paso_actual = 0


# --------------------------------------------------------------------------- #
#  Carga del modelo (en hilo separado para no bloquear el servidor)           #
# --------------------------------------------------------------------------- #

def cargar_modelo(hf_token: Optional[str] = None, dispositivo: str = "auto",
                  ruta_modelos: Optional[str] = None):
    global pipe, model_loaded, loading_progress, loading_message, dispositivo_activo, gpu_nombre

    try:
        loading_message = "Importando librerias..."
        loading_progress = 5
        logger.info("Importando PyTorch y Diffusers...")

        import torch
        from diffusers import FluxPipeline

        loading_message = "Detectando hardware..."
        loading_progress = 10

        logger.info(f"CUDA disponible segun PyTorch: {torch.cuda.is_available()}")
        if torch.cuda.is_available():
            logger.info(f"GPU detectada: {torch.cuda.get_device_name(0)}")
        else:
            logger.warning("torch.cuda.is_available() = False.")
            logger.warning("Reinstala PyTorch con soporte CUDA: pip install torch --index-url https://download.pytorch.org/whl/cu128")

        if dispositivo == "auto":
            if torch.cuda.is_available():
                dispositivo = "cuda"
                dtype = torch.bfloat16
                vram = torch.cuda.get_device_properties(0).total_memory / 1e9
                gpu_nombre = torch.cuda.get_device_name(0)
                dispositivo_activo = "cuda"
                logger.info(f"GPU: {gpu_nombre} ({vram:.1f} GB VRAM)")
            else:
                dispositivo = "cpu"
                dtype = torch.float32
                dispositivo_activo = "cpu"
                gpu_nombre = ""
                logger.warning("Sin GPU detectada. La generacion sera muy lenta en CPU.")
        elif dispositivo == "cuda":
            dtype = torch.bfloat16
            if torch.cuda.is_available():
                gpu_nombre = torch.cuda.get_device_name(0)
            dispositivo_activo = "cuda"
        else:
            dtype = torch.float32
            dispositivo_activo = "cpu"

        loading_message = "Cargando modelo FLUX.1-dev..."
        loading_progress = 20

        if ruta_modelos:
            cache_dir = Path(ruta_modelos)
            cache_dir.mkdir(parents=True, exist_ok=True)
            logger.info(f"Carpeta de modelos: {cache_dir.absolute()}")
        else:
            cache_dir = None
            logger.info("Carpeta de modelos: cache HuggingFace por defecto")

        kwargs = {}
        if hf_token:
            kwargs["token"] = hf_token
        if cache_dir is not None:
            kwargs["cache_dir"] = str(cache_dir)

        # Cargar desde cache local para evitar consultas a HuggingFace.
        # Si el modelo no esta descargado, se cae al except y descarga online.
        try:
            logger.info("Cargando FLUX.1-dev desde cache local...")
            pipe = FluxPipeline.from_pretrained(
                "black-forest-labs/FLUX.1-dev",
                torch_dtype=dtype,
                local_files_only=True,
                **kwargs,
            )
            logger.info("Modelo cargado desde cache local.")
        except Exception:
            logger.info("Modelo no encontrado en cache local. Descargando desde HuggingFace...")
            loading_message = "Descargando modelo FLUX.1-dev (~24 GB)..."
            pipe = FluxPipeline.from_pretrained(
                "black-forest-labs/FLUX.1-dev",
                torch_dtype=dtype,
                **kwargs,
            )

        loading_message = "Moviendo modelo al dispositivo..."
        loading_progress = 80

        if dispositivo == "cuda":
            # Forzamos sequential_cpu_offload para máxima compatibilidad y evitar bloqueos al 0%
            logger.info("Activando sequential CPU offload (Modo Máxima Compatibilidad)")
            pipe.enable_sequential_cpu_offload()
        else:
            pipe = pipe.to("cpu")

        device_label = f"GPU: {gpu_nombre}" if gpu_nombre else dispositivo_activo.upper()
        loading_message = f"Modelo listo  |  {device_label}"
        loading_progress = 100
        model_loaded = True
        logger.info(f"FLUX.1-dev cargado y listo en {dispositivo_activo.upper()} ({gpu_nombre or 'CPU'}).")

    except Exception as e:
        loading_message = f"Error cargando modelo: {e}"
        loading_progress = 0
        logger.error(f"Fallo al cargar modelo: {e}", exc_info=True)


# --------------------------------------------------------------------------- #
#  Punto de entrada                                                           #
# --------------------------------------------------------------------------- #

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="FLUX Image Generator - Servidor Local")
    parser.add_argument("--puerto",      type=int, default=8787,  help="Puerto del servidor")
    parser.add_argument("--host",        default="127.0.0.1",     help="Host del servidor")
    parser.add_argument("--token",       default=None,            help="Token de HuggingFace")
    parser.add_argument("--dispositivo", default="auto",          choices=["auto", "cuda", "cpu"])
    parser.add_argument("--modelos",     default=None,
                        help="Carpeta donde se descarga/guarda el modelo")
    args = parser.parse_args()

    hilo = threading.Thread(
        target=cargar_modelo,
        kwargs={
            "hf_token":     args.token,
            "dispositivo":  args.dispositivo,
            "ruta_modelos": args.modelos,
        },
        daemon=True,
    )
    hilo.start()

    logger.info(f"Servidor iniciando en http://{args.host}:{args.puerto}")
    uvicorn.run(app, host=args.host, port=args.puerto, log_level="warning")
