# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Append every parsed raw review CSV record to the review staging table."""

from __future__ import annotations

import argparse
import csv
import os
import sys
from datetime import datetime
from pathlib import Path
from typing import Any

import oracledb

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from innovation.config import load_local_environment


SOURCE = ROOT / "data" / "raw" / "olist_order_reviews_dataset.csv"
EXPECTED_COLUMNS = (
    "review_id",
    "order_id",
    "review_score",
    "review_comment_title",
    "review_comment_message",
    "review_creation_date",
    "review_answer_timestamp",
)
EXPECTED_RECORDS = 99_224
INSERT_SQL = """
    INSERT INTO reviews_load_stage_csv (
        source_record_no, review_id, order_id, review_score,
        review_comment_title, review_comment_message,
        review_creation_date, review_answer_timestamp
    ) VALUES (:1, :2, :3, :4, :5, :6, :7, :8)
"""


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dsn", default=os.getenv("DB_DSN", "localhost:1521/ecom_pdb"))
    parser.add_argument("--batch-size", type=int, default=2_000)
    args = parser.parse_args()
    if args.batch_size <= 0:
        parser.error("--batch-size must be greater than zero")
    return args


def parse_date(value: str) -> datetime | None:
    if not value:
        return None
    return datetime.strptime(value, "%Y-%m-%d %H:%M:%S")


def parse_row(record_no: int, row: dict[str, str]) -> tuple[Any, ...]:
    score = row["review_score"].strip()
    return (
        record_no,
        row["review_id"] or None,
        row["order_id"],
        int(score) if score else None,
        row["review_comment_title"] or None,
        row["review_comment_message"] or None,
        parse_date(row["review_creation_date"]),
        parse_date(row["review_answer_timestamp"]),
    )


def load() -> int:
    load_local_environment()
    args = parse_args()
    user = os.getenv("DB_USER")
    password = os.getenv("DB_PASS")
    if not user or not password:
        raise RuntimeError("Set DB_USER and DB_PASS in the environment or ignored innovation/.env.")

    connection = oracledb.connect(user=user, password=password, dsn=args.dsn)
    cursor = connection.cursor()
    try:
        cursor.execute("SELECT COUNT(*) FROM reviews_load_stage_csv")
        existing = cursor.fetchone()[0]
        if existing:
            raise RuntimeError(
                f"REVIEWS_LOAD_STAGE_CSV already contains {existing:,} rows; "
                "refusing a second append. No rows were changed."
            )

        inserted = 0
        batch: list[tuple[Any, ...]] = []
        with SOURCE.open("r", encoding="utf-8-sig", newline="") as source:
            reader = csv.DictReader(source, strict=True)
            if tuple(reader.fieldnames or ()) != EXPECTED_COLUMNS:
                raise ValueError(f"Unexpected CSV columns: {reader.fieldnames!r}")
            for record_no, row in enumerate(reader, start=1):
                if None in row or any(value is None for value in row.values()):
                    raise ValueError(f"Malformed CSV record {record_no}")
                batch.append(parse_row(record_no, row))
                if len(batch) >= args.batch_size:
                    cursor.executemany(INSERT_SQL, batch)
                    inserted += len(batch)
                    batch.clear()
            if batch:
                cursor.executemany(INSERT_SQL, batch)
                inserted += len(batch)

        cursor.execute("SELECT COUNT(*) FROM reviews_load_stage_csv")
        staged = cursor.fetchone()[0]
        if staged != inserted:
            raise RuntimeError(
                f"Stage count {staged:,} does not match parsed record count {inserted:,}."
            )
        if inserted != EXPECTED_RECORDS:
            raise RuntimeError(
                f"Expected {EXPECTED_RECORDS:,} source records, parsed {inserted:,}."
            )
        connection.commit()
        print(f"Raw CSV logical records parsed: {inserted:,}")
        print(f"REVIEWS_LOAD_STAGE_CSV rows committed: {staged:,}")
        print("Existing REVIEWS, ORDERS, PAYMENTS, and ORDER_ITEMS were not changed.")
        return inserted
    except Exception:
        connection.rollback()
        raise
    finally:
        cursor.close()
        connection.close()


if __name__ == "__main__":
    load()
