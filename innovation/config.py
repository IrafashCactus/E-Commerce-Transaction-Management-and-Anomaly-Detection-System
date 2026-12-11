# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Load ignored local configuration without overriding process settings."""

from __future__ import annotations

import os
from pathlib import Path


def load_local_environment() -> None:
    env_file = Path(__file__).resolve().parent / ".env"
    if not env_file.is_file():
        return

    for raw_line in env_file.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue

        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        if value.startswith(("'", '"')) and value.endswith(value[0]):
            value = value[1:-1]
        if key:
            os.environ.setdefault(key, value)
