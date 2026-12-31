"""Small rotating-free application log setup suitable for desktop use."""

from __future__ import annotations

import logging
import sys
from pathlib import Path


def default_log_path() -> Path:
    """Per-user, per-OS log location.

    Never bundle-relative: the packaged macOS app can run straight off a
    read-only, ephemeral .dmg-mounted volume, so the app must not assume it
    can write next to its own executable.
    """
    home = Path.home()
    if sys.platform == "darwin":
        base = home / "Library" / "Application Support" / "BioLab Studio"
    elif sys.platform.startswith("win"):
        import os

        base = Path(os.environ.get("APPDATA", home)) / "BioLab Studio"
    else:
        base = home / ".local" / "share" / "biolab-studio"
    return base / "biolab-studio.log"


def configure_logging(log_path: str | Path | None = None) -> None:
    handlers: list[logging.Handler] = [logging.StreamHandler()]
    if log_path is not None:
        target = Path(log_path)
        target.parent.mkdir(parents=True, exist_ok=True)
        handlers.append(logging.FileHandler(target, encoding="utf-8"))
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
        handlers=handlers,
    )
