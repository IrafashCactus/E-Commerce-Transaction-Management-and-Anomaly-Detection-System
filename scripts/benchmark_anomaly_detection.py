# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Benchmark a read-only workflow query without changing database data."""

from __future__ import annotations

import argparse
import os
import statistics
import time

import oracledb


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Measure a read-only workflow status query."
    )
    parser.add_argument(
        "--iterations",
        type=int,
        default=3,
        help="Number of measured queries.",
    )
    args = parser.parse_args()

    if args.iterations < 1:
        parser.error("--iterations must be greater than zero")
    return args


def require_env(name: str) -> str:
    value = os.getenv(name)
    if not value:
        raise RuntimeError(f"Set the {name} environment variable.")
    return value


def main() -> None:
    args = parse_args()
    connection = oracledb.connect(
        user=require_env("DB_USER"),
        password=require_env("DB_PASS"),
        dsn=require_env("DB_DSN"),
    )
    cursor = connection.cursor()
    timings: list[float] = []

    try:
        query = """
            SELECT COUNT(*)
            FROM v_case_status
            WHERE current_state IS NOT NULL
        """

        for iteration in range(1, args.iterations + 1):
            started = time.perf_counter()
            cursor.execute(query)
            row_count = cursor.fetchone()[0]
            elapsed = time.perf_counter() - started
            timings.append(elapsed)
            print(
                f"Run {iteration}: {elapsed:.3f}s, "
                f"{row_count:,} cases"
            )

        print(f"Median: {statistics.median(timings):.3f}s")
        print(f"Minimum: {min(timings):.3f}s")
        print(f"Maximum: {max(timings):.3f}s")
    finally:
        cursor.close()
        connection.close()


if __name__ == "__main__":
    main()
