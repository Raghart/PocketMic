"""Configuración del log del receptor en un archivo rotativo."""

from __future__ import annotations

import logging
import os
import sys
from logging.handlers import RotatingFileHandler
from pathlib import Path

APP_DIR_NAME = "CellphoneSpeaker"
LOG_FILE_NAME = "receptor.log"

# El log se rota para no crecer sin límite en equipos que dejan la app abierta.
MAX_LOG_BYTES = 1_000_000
BACKUP_COUNT = 3

_LOG_FORMAT = "%(asctime)s %(levelname)s %(name)s: %(message)s"
_DATE_FORMAT = "%Y-%m-%d %H:%M:%S"

_configured = False


def log_directory() -> Path:
    """Carpeta donde vive el log, escribible incluso si el .exe está protegido."""
    if sys.platform == "win32":
        base = os.environ.get("LOCALAPPDATA")
        if not base:
            base = str(Path.home() / "AppData" / "Local")
    else:
        base = os.environ.get("XDG_STATE_HOME")
        if not base:
            base = str(Path.home() / ".local" / "state")
    return Path(base) / APP_DIR_NAME


def log_file_path() -> Path:
    """Ruta completa del archivo de log del receptor."""
    return log_directory() / LOG_FILE_NAME


def configure_logging(*, console: bool | None = None) -> None:
    """Registra los eventos en consola (código fuente) o en el .log (.exe).

    En ejecución local desde el código fuente solo se escribe en la consola.
    Cuando el empaquetado se ejecuta como `.exe` (`sys.frozen`) solo se escribe
    en el archivo rotativo.
    """
    global _configured
    if _configured:
        return

    formatter = logging.Formatter(_LOG_FORMAT, datefmt=_DATE_FORMAT)
    root = logging.getLogger()
    root.setLevel(logging.INFO)

    if console is None:
        console = not getattr(sys, "frozen", False)

    if console:
        if sys.stderr is not None:
            console_handler = logging.StreamHandler()
            console_handler.setFormatter(formatter)
            root.addHandler(console_handler)
    else:
        path = log_file_path()
        try:
            path.parent.mkdir(parents=True, exist_ok=True)
            file_handler = RotatingFileHandler(
                path,
                maxBytes=MAX_LOG_BYTES,
                backupCount=BACKUP_COUNT,
                encoding="utf-8",
            )
        except OSError as error:
            _warn_without_logger(f"No pude abrir el archivo de log {path}: {error}")
        else:
            file_handler.setFormatter(formatter)
            root.addHandler(file_handler)

    _configured = True


def _warn_without_logger(message: str) -> None:
    """Avisa por consola cuando el log todavía no existe."""
    if sys.stderr is not None:
        print(message, file=sys.stderr)
