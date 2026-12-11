# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Measure anomaly detection on an explicitly disposable Oracle schema."""

from __future__ import annotations

import argparse
import os
import statistics
import time

import oracledb


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Benchmark ANOMALY_PKG.RUN_ALL_DETECTIONS."
    )
    parser.add_argument(
        "--confirm-disposable",
        action="store_true",
        help="Confirm that the target schema may be cleared.",
    )
    parser.add_argument(
        "--iterations",
        type=int,
        default=3,
        help="Number of measured detection runs.",
    )
    args = parser.parse_args()

    if not args.confirm_disposable:
        parser.error(
            "Refusing to benchmark without --confirm-disposable."
        )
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
    flag_counts: list[int] = []

    try:
        cursor.execute(
            "SELECT COUNT(*) FROM anomaly_flags"
        )
        existing_flags = cursor.fetchone()[0]
        if existing_flags:
            print(
                f"Clearing {existing_flags:,} existing anomaly findings "
                "from the confirmed disposable schema."
            )

        for iteration in range(1, args.iterations + 1):
            cursor.execute("DELETE FROM anomaly_flags")
            cursor.execute(
                "DELETE FROM audit_log WHERE table_name = 'ANOMALY_FLAGS'"
            )
            connection.commit()

            started = time.perf_counter()
            cursor.callproc("ANOMALY_PKG.RUN_ALL_DETECTIONS")
            connection.commit()
            elapsed = time.perf_counter() - started

            cursor.execute("SELECT COUNT(*) FROM anomaly_flags")
            flag_count = cursor.fetchone()[0]
            timings.append(elapsed)
            flag_counts.append(flag_count)
            print(
                f"Run {iteration}: {elapsed:.3f}s, "
                f"{flag_count:,} findings"
            )

        print(f"Median: {statistics.median(timings):.3f}s")
        print(f"Minimum: {min(timings):.3f}s")
        print(f"Maximum: {max(timings):.3f}s")
        print(f"Finding counts: {flag_counts}")
    except Exception:
        connection.rollback()
        raise
    finally:
        cursor.close()
        connection.close()


if __name__ == "__main__":
    main()
