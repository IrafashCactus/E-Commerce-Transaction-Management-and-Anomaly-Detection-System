# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Database access for the role-based workflow UI."""

from __future__ import annotations

import os
from collections.abc import Mapping
from typing import Any

import oracledb
import pandas as pd

from config import load_local_environment


load_local_environment()


def get_workflow_connection() -> oracledb.Connection:
    password = os.getenv("WORKFLOW_DB_PASS")
    if not password:
        raise RuntimeError(
            "Set WORKFLOW_DB_PASS before using the workflow UI."
        )

    return oracledb.connect(
        user=os.getenv("WORKFLOW_DB_USER", "ORDER_APP"),
        password=password,
        dsn=os.getenv("DB_DSN", "host.docker.internal:1521/ecom_pdb"),
    )


def fetch_dataframe(
    query: str,
    params: Mapping[str, Any] | None = None,
) -> pd.DataFrame:
    connection = get_workflow_connection()
    cursor = connection.cursor()
    try:
        cursor.execute(query, params or {})
        columns = [column[0] for column in cursor.description]
        return pd.DataFrame(cursor.fetchall(), columns=columns)
    finally:
        cursor.close()
        connection.close()


def fetch_scalar(
    query: str,
    params: Mapping[str, Any] | None = None,
) -> Any:
    connection = get_workflow_connection()
    cursor = connection.cursor()
    try:
        cursor.execute(query, params or {})
        row = cursor.fetchone()
        if row is None:
            raise RuntimeError("Expected a scalar database result.")
        return row[0]
    finally:
        cursor.close()
        connection.close()


def call_procedure(
    procedure_name: str,
    parameters: list[Any],
) -> None:
    connection = get_workflow_connection()
    cursor = connection.cursor()
    try:
        cursor.callproc(procedure_name, parameters)
        connection.commit()
    except Exception:
        connection.rollback()
        raise
    finally:
        cursor.close()
        connection.close()


def fetch_cursor(
    procedure_name: str,
    parameters: list[Any],
) -> pd.DataFrame:
    connection = get_workflow_connection()
    cursor = connection.cursor()
    try:
        cursor_output = cursor.var(oracledb.DB_TYPE_CURSOR)
        cursor.callproc(
            procedure_name,
            [*parameters, cursor_output],
        )
        columns = [column[0] for column in cursor_output.getvalue().description]
        return pd.DataFrame(
            cursor_output.getvalue().fetchall(),
            columns=columns,
        )
    finally:
        cursor.close()
        connection.close()
