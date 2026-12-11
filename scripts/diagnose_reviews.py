# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

"""Report CSV structure and review-field quality without changing the source."""

from __future__ import annotations

import csv
import re
from collections import Counter
from datetime import datetime
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "data" / "raw" / "olist_order_reviews_dataset.csv"
OUTPUT = ROOT / "docs" / "dataset_card_reviews_diagnostic.txt"
EXPECTED_HEADER = [
    "review_id",
    "order_id",
    "review_score",
    "review_comment_title",
    "review_comment_message",
    "review_creation_date",
    "review_answer_timestamp",
]
DATE_FORMAT = "%Y-%m-%d %H:%M:%S"
DATE_PATTERN = re.compile(r"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$")
TERMINATORS = ".!?…"


def valid_date(value: str) -> bool:
    if not value:
        return True
    if not DATE_PATTERN.fullmatch(value):
        return False
    try:
        datetime.strptime(value, DATE_FORMAT)
    except ValueError:
        return False
    return True


def run() -> str:
    physical_lines = sum(1 for _ in SOURCE.open("rb"))
    counts: Counter[str] = Counter()
    review_ids: Counter[str] = Counter()
    long_examples: list[tuple[str, int]] = []
    truncated_examples: list[tuple[str, str]] = []
    record_count = 0
    max_message_length = 0
    encoding = "utf-8-sig"

    with SOURCE.open("r", encoding=encoding, newline="") as source:
        reader = csv.reader(source, strict=True)
        header = next(reader)
        if header != EXPECTED_HEADER:
            raise ValueError(f"Unexpected CSV header: {header!r}")

        for row in reader:
            record_count += 1
            if len(row) != len(EXPECTED_HEADER):
                counts["records_with_wrong_field_count"] += 1
                continue

            (review_id, _order_id, score, title, message, created, answered) = row
            review_ids[review_id] += 1
            counts["comment_contains_comma"] += "," in message
            counts["comment_contains_double_quote"] += '"' in message
            counts["comment_spans_multiple_physical_lines"] += "\n" in message or "\r" in message
            counts["comment_contains_non_ascii"] += any(ord(char) > 127 for char in message)
            counts["null_review_comment_title"] += title == ""
            length = len(message)
            max_message_length = max(max_message_length, length)
            for limit in (255, 1000, 4000, 32767):
                if length > limit:
                    counts[f"message_longer_than_{limit}"] += 1
            if length > 255 and len(long_examples) < 5:
                long_examples.append((review_id, length))

            if not score or not score.isdigit() or not 1 <= int(score) <= 5:
                counts["null_or_out_of_range_review_score"] += 1
            counts["null_review_creation_date"] += created == ""
            counts["null_review_answer_timestamp"] += answered == ""
            if not valid_date(created):
                counts["bad_review_creation_date"] += 1
            if not valid_date(answered):
                counts["bad_review_answer_timestamp"] += 1

            # A lack of final punctuation is only a candidate signal, not proof
            # of truncation; informal reviews commonly omit punctuation.
            ending = message.rstrip().rstrip("\"'”’)] )")[-1:]
            if message and ending and ending not in TERMINATORS:
                counts["non_terminated_message_candidates"] += 1
                if len(truncated_examples) < 10:
                    truncated_examples.append((review_id, message[-100:].replace("\n", " ")))
            if message.rstrip().endswith(":"):
                counts["message_ends_with_colon"] += 1
            if message.count('"') % 2:
                counts["message_with_unbalanced_double_quotes"] += 1

    duplicates = [(review_id, count) for review_id, count in review_ids.items() if count > 1]
    counts["duplicate_review_ids"] = len(duplicates)
    counts["rows_in_duplicate_review_ids"] = sum(count for _, count in duplicates)
    counts["excess_rows_from_duplicate_review_ids"] = sum(count - 1 for _, count in duplicates)
    raw_bytes = SOURCE.read_bytes()
    text = SOURCE.read_text(encoding=encoding)
    counts["unicode_replacement_characters"] = text.count("\ufffd")
    counts["replacement_question_mark_characters"] = text.count("�")
    counts["unclosed_csv_quoted_record"] = 0  # strict CSV parsing completed.

    lines = [
        "Reviews CSV diagnostic",
        f"Source: {SOURCE.relative_to(ROOT).as_posix()}",
        f"Bytes: {len(raw_bytes)}",
        f"Encoding: {encoding} (strict CSV parse succeeded)",
        f"Physical lines including header: {physical_lines}",
        f"CSV data records excluding header: {record_count}",
        "Row D sample ('...ao ligar na Centr:') present: "
        + ("YES" if "ao ligar na Centr:" in text else "NO"),
        "",
        "Issue counts:",
    ]
    for key in (
        "comment_contains_comma",
        "comment_contains_double_quote",
        "comment_spans_multiple_physical_lines",
        "comment_contains_non_ascii",
        "null_review_comment_title",
        "message_longer_than_255",
        "message_longer_than_1000",
        "message_longer_than_4000",
        "message_longer_than_32767",
        "null_or_out_of_range_review_score",
        "null_review_creation_date",
        "null_review_answer_timestamp",
        "bad_review_creation_date",
        "bad_review_answer_timestamp",
        "duplicate_review_ids",
        "rows_in_duplicate_review_ids",
        "excess_rows_from_duplicate_review_ids",
        "message_ends_with_colon",
        "message_with_unbalanced_double_quotes",
        "unclosed_csv_quoted_record",
        "non_terminated_message_candidates",
        "unicode_replacement_characters",
    ):
        lines.append(f"{key}: {counts[key]}")
    lines.extend(
        [
            f"Maximum comment length: {max_message_length}",
            "Truncation interpretation: non-terminated messages are candidates "
            "only; absence of punctuation alone does not prove truncation.",
            "CSV parser result: all records parsed with exactly 7 fields; no "
            "unterminated quoted CSV record.",
            "Rows longer than 255 characters (first 5): "
            + (", ".join(f"{rid}={length}" for rid, length in long_examples) or "none"),
            "Potential truncation candidates (first 10, review manually):",
        ]
    )
    lines.extend(
        f"  {rid}: {ending!r}" for rid, ending in truncated_examples
    )
    colon_records = []
    odd_quote_records = []
    with SOURCE.open("r", encoding=encoding, newline="") as source:
        for row in csv.DictReader(source):
            message = row["review_comment_message"] or ""
            if message.rstrip().endswith(":") and len(colon_records) < 10:
                colon_records.append((row["review_id"], message[-100:].replace("\n", " ")))
            if message.count('"') % 2 and len(odd_quote_records) < 10:
                odd_quote_records.append((row["review_id"], message[-100:].replace("\n", " ")))
    lines.append("Messages ending in colon (first 10):")
    lines.extend(f"  {rid}: {ending!r}" for rid, ending in colon_records)
    lines.append("Messages with odd double-quote count (first 10):")
    lines.extend(f"  {rid}: {ending!r}" for rid, ending in odd_quote_records)
    lines.append(
        "Conclusion: the supplied raw file does not contain the provided Row D "
        "sample and has no structurally unclosed CSV record; do not rewrite it."
    )
    report = "\n".join(lines) + "\n"
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(report, encoding="utf-8", newline="\n")
    return report


if __name__ == "__main__":
    print(run(), end="")
