# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Load the Olist CSV files into the Oracle schema in dependency order."""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path
from typing import Any, Iterable

import oracledb
import pandas as pd


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from innovation.config import load_local_environment


DATA_DIR = ROOT / "data" / "raw"

TABLES = (
    "product_categories",
    "geolocation",
    "customers",
    "sellers",
    "products",
    "orders",
    "order_items",
    "payments",
    "reviews",
)

RAW_REVIEW_RECORDS = 99_224

EXPECTED_COUNTS = {
    "product_categories": 71,
    "geolocation": 19_015,
    "customers": 99_441,
    "sellers": 3_095,
    "products": 32_951,
    "orders": 99_441,
    "order_items": 112_650,
    "payments": 103_886,
    # REVIEWS has review_id as its primary key. Repeated raw IDs are preserved
    # in REVIEWS_LOAD_STAGE_CSV; the canonical table receives one per ID.
    "reviews": 98_410,
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Load Olist CSV files into Oracle."
    )
    parser.add_argument(
        "--verify-only",
        action="store_true",
        help="Only verify existing table counts and relationships.",
    )
    parser.add_argument(
        "--batch-size",
        type=int,
        default=5_000,
        help="Rows inserted per executemany call.",
    )
    args = parser.parse_args()

    if args.batch_size <= 0:
        parser.error("--batch-size must be greater than zero")
    return args


def require_env(name: str) -> str:
    value = os.getenv(name)
    if not value:
        raise RuntimeError(f"Set the {name} environment variable.")
    return value


def read_csv(filename: str, required_columns: Iterable[str]) -> pd.DataFrame:
    path = DATA_DIR / filename
    if not path.is_file():
        raise FileNotFoundError(f"Missing source CSV: {path}")

    frame = pd.read_csv(path, keep_default_na=True)
    missing = sorted(set(required_columns) - set(frame.columns))
    if missing:
        raise ValueError(f"{filename} is missing columns: {', '.join(missing)}")
    return frame


def nullable(value: Any) -> Any:
    if pd.isna(value):
        return None
    return value


def timestamp(value: Any) -> Any:
    if pd.isna(value):
        return None
    parsed = pd.to_datetime(value, errors="raise")
    return parsed.to_pydatetime()


def numeric(value: Any) -> Any:
    if pd.isna(value):
        return None
    return float(value)


def integer(value: Any) -> Any:
    if pd.isna(value):
        return None
    return int(value)


def text(value: Any) -> Any:
    if pd.isna(value):
        return None
    return str(value)


def load_frame(
    cursor: oracledb.Cursor,
    table: str,
    sql: str,
    rows: list[tuple[Any, ...]],
    batch_size: int,
) -> int:
    for offset in range(0, len(rows), batch_size):
        cursor.executemany(sql, rows[offset : offset + batch_size])
    print(f"{table}: loaded {len(rows):,} rows")
    return len(rows)


def build_rows() -> dict[str, tuple[str, list[tuple[Any, ...]]]]:
    categories = read_csv(
        "product_category_name_translation.csv",
        ("product_category_name", "product_category_name_english"),
    )
    geolocation = read_csv(
        "olist_geolocation_dataset_clean.csv",
        ("zip_prefix", "lat", "lng", "city", "state"),
    )
    customers = read_csv(
        "olist_customers_dataset.csv",
        (
            "customer_id",
            "customer_unique_id",
            "customer_zip_code_prefix",
            "customer_city",
            "customer_state",
        ),
    )
    sellers = read_csv(
        "olist_sellers_dataset.csv",
        (
            "seller_id",
            "seller_zip_code_prefix",
            "seller_city",
            "seller_state",
        ),
    )
    products = read_csv(
        "olist_products_dataset.csv",
        (
            "product_id",
            "product_category_name",
            "product_name_lenght",
            "product_description_lenght",
            "product_photos_qty",
            "product_weight_g",
            "product_length_cm",
            "product_height_cm",
            "product_width_cm",
        ),
    )
    orders = read_csv(
        "olist_orders_dataset_clean.csv",
        (
            "order_id",
            "customer_id",
            "order_status",
            "order_purchase_timestamp",
            "order_approved_at",
            "order_delivered_carrier_date",
            "order_delivered_customer_date",
            "order_estimated_delivery_date",
        ),
    )
    items = read_csv(
        "olist_order_items_dataset.csv",
        (
            "order_id",
            "order_item_id",
            "product_id",
            "seller_id",
            "shipping_limit_date",
            "price",
            "freight_value",
        ),
    )
    payments = read_csv(
        "olist_order_payments_dataset.csv",
        (
            "order_id",
            "payment_sequential",
            "payment_type",
            "payment_installments",
            "payment_value",
        ),
    )
    return {
        "product_categories": (
            """
            INSERT INTO product_categories (category_id, category_name_en)
            VALUES (:1, :2)
            """,
            [
                (text(row.product_category_name), text(row.product_category_name_english))
                for row in categories.itertuples(index=False)
            ],
        ),
        "geolocation": (
            """
            INSERT INTO geolocation (zip_prefix, lat, lng, city, state)
            VALUES (:1, :2, :3, :4, :5)
            """,
            [
                (
                    text(row.zip_prefix),
                    numeric(row.lat),
                    numeric(row.lng),
                    text(row.city),
                    text(row.state),
                )
                for row in geolocation.itertuples(index=False)
            ],
        ),
        "customers": (
            """
            INSERT INTO customers (
                customer_id, customer_unique_id, zip_prefix, city, state
            ) VALUES (:1, :2, :3, :4, :5)
            """,
            [
                (
                    text(row.customer_id),
                    text(row.customer_unique_id),
                    text(row.customer_zip_code_prefix),
                    text(row.customer_city),
                    text(row.customer_state),
                )
                for row in customers.itertuples(index=False)
            ],
        ),
        "sellers": (
            """
            INSERT INTO sellers (seller_id, zip_prefix, city, state)
            VALUES (:1, :2, :3, :4)
            """,
            [
                (
                    text(row.seller_id),
                    text(row.seller_zip_code_prefix),
                    text(row.seller_city),
                    text(row.seller_state),
                )
                for row in sellers.itertuples(index=False)
            ],
        ),
        "products": (
            """
            INSERT INTO products (
                product_id, category_id, name_length, description_length,
                photos_qty, weight_g, length_cm, height_cm, width_cm
            ) VALUES (:1, :2, :3, :4, :5, :6, :7, :8, :9)
            """,
            [
                (
                    text(row.product_id),
                    nullable(row.product_category_name),
                    integer(row.product_name_lenght),
                    integer(row.product_description_lenght),
                    integer(row.product_photos_qty),
                    integer(row.product_weight_g),
                    integer(row.product_length_cm),
                    integer(row.product_height_cm),
                    integer(row.product_width_cm),
                )
                for row in products.itertuples(index=False)
            ],
        ),
        "orders": (
            """
            INSERT INTO orders (
                order_id, customer_id, order_status, purchase_ts, approved_at,
                delivered_carrier_date, delivered_customer_date,
                estimated_delivery_date
            ) VALUES (:1, :2, :3, :4, :5, :6, :7, :8)
            """,
            [
                (
                    text(row.order_id),
                    text(row.customer_id),
                    text(row.order_status),
                    timestamp(row.order_purchase_timestamp),
                    timestamp(row.order_approved_at),
                    timestamp(row.order_delivered_carrier_date),
                    timestamp(row.order_delivered_customer_date),
                    timestamp(row.order_estimated_delivery_date),
                )
                for row in orders.itertuples(index=False)
            ],
        ),
        "order_items": (
            """
            INSERT INTO order_items (
                order_id, order_item_id, product_id, seller_id,
                shipping_limit_date, price, freight_value
            ) VALUES (:1, :2, :3, :4, :5, :6, :7)
            """,
            [
                (
                    text(row.order_id),
                    integer(row.order_item_id),
                    text(row.product_id),
                    text(row.seller_id),
                    timestamp(row.shipping_limit_date),
                    numeric(row.price),
                    numeric(row.freight_value),
                )
                for row in items.itertuples(index=False)
            ],
        ),
        "payments": (
            """
            INSERT INTO payments (
                order_id, payment_sequential, payment_type,
                payment_installments, payment_value
            ) VALUES (:1, :2, :3, :4, :5)
            """,
            [
                (
                    text(row.order_id),
                    integer(row.payment_sequential),
                    text(row.payment_type),
                    integer(row.payment_installments),
                    numeric(row.payment_value),
                )
                for row in payments.itertuples(index=False)
            ],
        ),
    }


def verify(connection: oracledb.Connection) -> None:
    cursor = connection.cursor()
    try:
        for table, expected in EXPECTED_COUNTS.items():
            cursor.execute(f"SELECT COUNT(*) FROM {table}")
            actual = cursor.fetchone()[0]
            if actual != expected:
                raise RuntimeError(
                    f"{table}: expected {expected:,} rows, found {actual:,}"
                )

        cursor.execute("SELECT COUNT(*) FROM reviews_load_stage_csv")
        staged_reviews = cursor.fetchone()[0]
        if staged_reviews != RAW_REVIEW_RECORDS:
            raise RuntimeError(
                "reviews_load_stage_csv: expected "
                f"{RAW_REVIEW_RECORDS:,} raw records, found {staged_reviews:,}"
            )

        cursor.execute(
            """
            SELECT COUNT(*)
            FROM order_items oi
            LEFT JOIN orders o ON o.order_id = oi.order_id
            LEFT JOIN products p ON p.product_id = oi.product_id
            LEFT JOIN sellers s ON s.seller_id = oi.seller_id
            WHERE o.order_id IS NULL
               OR p.product_id IS NULL
               OR s.seller_id IS NULL
            """
        )
        invalid_items = cursor.fetchone()[0]
        if invalid_items:
            raise RuntimeError(
                f"Found {invalid_items:,} order items with invalid references."
            )

        print("Verification passed.")
    finally:
        cursor.close()


def main() -> None:
    load_local_environment()
    args = parse_args()
    if args.verify_only:
        connection = oracledb.connect(
            user=require_env("DB_USER"),
            password=require_env("DB_PASS"),
            dsn=require_env("DB_DSN"),
        )
        try:
            verify(connection)
        finally:
            connection.close()
        return

    rows_by_table = build_rows()
    for table, (_, rows) in rows_by_table.items():
        if len(rows) != EXPECTED_COUNTS[table]:
            raise RuntimeError(
                f"{table}: expected {EXPECTED_COUNTS[table]:,} source rows "
                f"but found {len(rows):,}"
            )

    connection = oracledb.connect(
        user=require_env("DB_USER"),
        password=require_env("DB_PASS"),
        dsn=require_env("DB_DSN"),
    )
    cursor = connection.cursor()
    try:
        cursor.execute("SELECT COUNT(*) FROM reviews_load_stage_csv")
        staged_reviews = cursor.fetchone()[0]
        if staged_reviews != RAW_REVIEW_RECORDS:
            raise RuntimeError(
                "Load raw reviews to REVIEWS_LOAD_STAGE_CSV first: "
                f"expected {RAW_REVIEW_RECORDS:,} records, found {staged_reviews:,}."
            )

        for table in TABLES:
            cursor.execute(f"SELECT COUNT(*) FROM {table}")
            existing_count = cursor.fetchone()[0]
            if existing_count:
                raise RuntimeError(
                    f"{table} already contains {existing_count:,} rows; "
                    "refusing to modify existing source data."
                )

        for table in TABLES:
            if table == "reviews":
                cursor.execute(
                    """
                    INSERT INTO reviews (
                        review_id, order_id, review_score, comment_title,
                        comment_message, creation_date, answer_timestamp
                    )
                    SELECT review_id, order_id, review_score,
                           review_comment_title, review_comment_message,
                           review_creation_date, review_answer_timestamp
                    FROM (
                        SELECT staged.*,
                               ROW_NUMBER() OVER (
                                   PARTITION BY review_id
                                   ORDER BY source_record_no
                               ) AS duplicate_rank
                        FROM reviews_load_stage_csv staged
                    )
                    WHERE duplicate_rank = 1
                    """
                )
                print(f"reviews: loaded {cursor.rowcount:,} distinct review IDs")
            else:
                sql, rows = rows_by_table[table]
                load_frame(cursor, table, sql, rows, args.batch_size)

        verify(connection)
        connection.commit()
    except Exception:
        connection.rollback()
        raise
    finally:
        cursor.close()
        connection.close()


if __name__ == "__main__":
    main()
