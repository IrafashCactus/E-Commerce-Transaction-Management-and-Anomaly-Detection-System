# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Oracle connection and query helpers shared by the Streamlit pages."""

from __future__ import annotations

import os
from collections.abc import Mapping
from typing import Any

import oracledb
import pandas as pd

from config import load_local_environment


load_local_environment()


def get_db_connection() -> oracledb.Connection:
    password = os.getenv("DB_PASS")
    if not password:
        raise RuntimeError(
            "Database password is not configured. Set DB_PASS before starting."
        )

    connection = oracledb.connect(
        user=os.getenv("DB_USER", "irafasha"),
        password=password,
        dsn=os.getenv("DB_DSN", "host.docker.internal:1521/ecom_pdb"),
    )
    cursor = connection.cursor()
    try:
        cursor.execute("SET TRANSACTION READ ONLY")
    finally:
        cursor.close()
    return connection


def fetch_dataframe(
    connection: oracledb.Connection,
    query: str,
    params: Mapping[str, Any] | None = None,
) -> pd.DataFrame:
    cursor = connection.cursor()
    try:
        cursor.execute(query, params or {})
        columns = [column[0] for column in cursor.description]
        return pd.DataFrame(cursor.fetchall(), columns=columns)
    finally:
        cursor.close()


def fetch_one(
    connection: oracledb.Connection,
    query: str,
    params: Mapping[str, Any] | None = None,
) -> tuple[Any, ...]:
    cursor = connection.cursor()
    try:
        cursor.execute(query, params or {})
        row = cursor.fetchone()
        if row is None:
            raise RuntimeError("Expected one database row but none was returned.")
        return row
    finally:
        cursor.close()
