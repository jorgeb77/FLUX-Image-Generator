# 🎨 FLUX Image Generator

Aplicación de escritorio Windows para generar imágenes con inteligencia artificial usando el modelo **FLUX.1-dev** de Black Forest Labs, ejecutado completamente en local (sin enviar datos a la nube).

---

## 🏗️ Arquitectura

```
┌─────────────────────────────┐        HTTP REST         ┌──────────────────────────────┐
│   Frontend (Delphi VCL)     │ ◄──────────────────────► │   Backend (Python FastAPI)   │
│   uPrincipal.pas            │   localhost:8787          │   backend/server.py          │
│   DevExpress components     │                           │   FLUX.1-dev via Diffusers   │
└─────────────────────────────┘                           └──────────────────────────────┘
```

✅ El frontend Delphi arranca el servidor Python automáticamente al iniciar
✅ La comunicación es HTTP local (ningún dato sale del equipo)
✅ **Optimización para Laptops**: Se utiliza `sequential_cpu_offload` para garantizar la estabilidad en GPUs con VRAM limitada
✅ **Progreso en Tiempo Real**: La aplicación muestra el avance paso a paso (ej. 1/30) mediante polling constante al backend
✅ El modelo se descarga una sola vez y queda guardado en la carpeta configurada

---

## 💻 Requisitos del Sistema

| Componente | Mínimo recomendado |
|---|---|
| OS | Windows 10/11 (64 bits) |
| GPU | NVIDIA con 12+ GB VRAM (bfloat16) |
| VRAM | 12 GB mínimo / 16+ GB recomendado |
| RAM | 32 GB recomendado |
| Disco | ~25 GB libres para el modelo |
| Python | 3.10, 3.11, 3.12 o 3.13 |
| CUDA | 11.8 o superior |
| Delphi | 13.1 Florence |

---

## 📁 Estructura del Proyecto

```
FLUX Image Generator/
├── FLUXImageGenerator.dpr      # Proyecto Delphi
├── uPrincipal.pas / .dfm       # Formulario principal
├── uServerManager.pas          # Gestor del proceso Python
├── README.md
├── Estado.md                   # Estado actual y pendientes
└── backend/
    ├── server.py               # Servidor FastAPI con FLUX.1-dev
    ├── requirements.txt        # Dependencias Python (sin torch)
    ├── setup_venv.bat          # Instalación del entorno virtual
    └── start_server.bat        # Arranque manual del servidor
```

---

## ⚙️ Instalación (Primera Vez)

### 1. Instalar Python 3.12

Descargar desde https://www.python.org/downloads/

> Asegurarse de instalarlo en `C:\Python312\` y **NO marcar** "Add to PATH" si ya tienes otra versión.

### 2. Crear el entorno virtual e instalar dependencias

Ejecutar como administrador:
```bat
backend\setup_venv.bat
```

El script detecta automáticamente la GPU y CUDA, e instala el wheel de PyTorch correcto:

| CUDA | Versión | GPU |
|---|---|---|
| CUDA 13.x | `cu128` | RTX 5000 Blackwell |
| CUDA 12.x | `cu124` | RTX 4000 Ada |
| CUDA 11.x | `cu118` | RTX 3000 Ampere |
| Sin GPU | CPU | (muy lento) |

### 3. Obtener Token de HuggingFace

1. Crear cuenta en https://huggingface.co
2. Aceptar la licencia del modelo en: https://huggingface.co/black-forest-labs/FLUX.1-dev
3. Generar token en: https://huggingface.co/settings/tokens

### 4. Configurar la App

Al abrir la app por primera vez:
1. Ingresar el **Token HuggingFace** en el campo correspondiente
2. Configurar la **carpeta donde se descarga el modelo** (~24 GB, solo la primera vez)
3. Hacer clic en **Guardar configuración**
4. Reiniciar la app

---

## 🚀 Uso

1. Abre la aplicación Delphi compilada
2. El servidor Python arranca automáticamente en segundo plano
3. La barra de progreso muestra el estado de carga del modelo (puede tardar 1–2 min)
4. Cuando el status muestre `Modelo listo | GPU: [nombre]`, el sistema está listo
5. Escribe el prompt en el campo de texto
6. Ajusta los parámetros opcionales (aspecto, pasos, guía, semilla)
7. Haz clic en **Generar imagen**

---

## 🎛️ Parámetros de Generación

| Parámetro | Descripción | Valor recomendado |
|---|---|---|
| Pasos de muestreo | Más pasos = más detalle, más tiempo | 20–30 |
| Escala de guía | Qué tanto sigue el prompt el modelo | 3.0–7.0 |
| Semilla | -1 = aleatoria, cualquier número = reproducible | -1 |

---

## 🌐 API REST del Servidor

| Endpoint | Método | Descripción |
|---|---|---|
| `/health` | GET | Estado del servidor y progreso de carga |
| `/generar` | POST | Genera una imagen con los parámetros dados |
| `/cancelar` | POST | Cancela la generación en curso |

---

## 📦 Dependencias Principales

- [FLUX.1-dev](https://huggingface.co/black-forest-labs/FLUX.1-dev) — Black Forest Labs
- [Diffusers](https://github.com/huggingface/diffusers) — HuggingFace
- [FastAPI](https://fastapi.tiangolo.com/) + [Uvicorn](https://www.uvicorn.org/)
- [PyTorch](https://pytorch.org/) con soporte CUDA
- [DevExpress VCL](https://www.devexpress.com/) para la interfaz Delphi

---

**Desarrollado con ❤️ en Delphi 13.1 Florence**
