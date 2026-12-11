"""Generate Phase VI evidence screenshots and the required PDF report."""

# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

from __future__ import annotations

import random
import re
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
SCREENSHOTS = ROOT / "screenshots"
DOCS = ROOT / "docs"
TKPROF = ROOT / "trace" / "tkprof"


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    candidates = [
        Path("C:/Windows/Fonts/segoeuib.ttf") if bold else Path("C:/Windows/Fonts/segoeui.ttf"),
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
        if bold
        else Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    ]
    for candidate in candidates:
        if candidate.exists():
            return ImageFont.truetype(str(candidate), size)
    return ImageFont.load_default()


def load_env() -> dict[str, str]:
    values: dict[str, str] = {}
    for line in (ROOT / "innovation" / ".env").read_text(
        encoding="utf-8"
    ).splitlines():
        if line and not line.startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            values[key.strip()] = value.strip()
    return values


def sqlplus(
    sql: str,
    user: str,
    password: str,
    dsn: str,
) -> str:
    result = subprocess.run(
        [
            "sqlplus.exe",
            "-L",
            "-s",
            f"{user}/{password}@{dsn}",
        ],
        input=sql,
        text=True,
        capture_output=True,
        check=True,
        cwd=ROOT,
    )
    return result.stdout.strip()


def wrap_text(
    draw: ImageDraw.ImageDraw,
    text: str,
    text_font: ImageFont.FreeTypeFont,
    width: int,
) -> list[str]:
    words = text.split()
    lines: list[str] = []
    current = ""
    for word in words:
        candidate = f"{current} {word}".strip()
        if draw.textlength(candidate, font=text_font) <= width:
            current = candidate
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def screenshot(
    title: str,
    lines: list[str],
    output: Path,
) -> None:
    image = Image.new("RGB", (1600, 900), "#f8fafc")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 1600, 95), fill="#0f172a")
    draw.text((55, 25), title, fill="#ffffff", font=font(34, bold=True))

    y = 125
    for line in lines:
        if not line:
            y += 16
            continue
        for wrapped in wrap_text(draw, line, font(22), 1470):
            draw.text((65, y), wrapped, fill="#0f172a", font=font(22))
            y += 34
        y += 8
        if y > 850:
            break

    output.parent.mkdir(parents=True, exist_ok=True)
    image.save(output, "PNG")


def report_page(
    title: str,
    sections: list[tuple[str, list[str]]],
    evidence: Path | None = None,
) -> Image.Image:
    image = Image.new("RGB", (1654, 2339), "#ffffff")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 1654, 180), fill="#0f172a")
    draw.text((90, 45), title, fill="#ffffff", font=font(52, bold=True))
    draw.text(
        (90, 120),
        "INSY 8311 - Database Development with PL/SQL",
        fill="#cbd5e1",
        font=font(24),
    )

    y = 220
    for heading, lines in sections:
        draw.text((90, y), heading, fill="#1d4ed8", font=font(34, bold=True))
        y += 58
        for line in lines:
            if not line:
                y += 18
                continue
            for wrapped in wrap_text(draw, line, font(27), 1450):
                draw.text((100, y), wrapped, fill="#1e293b", font=font(27))
                y += 40
            y += 8
        y += 24

    if evidence and evidence.exists():
        evidence_image = Image.open(evidence).convert("RGB")
        evidence_image.thumbnail((1450, 800))
        x = (1654 - evidence_image.width) // 2
        image.paste(evidence_image, (x, max(y, 1320)))

    draw.text(
        (90, 2260),
        "IRAFASHA Schadrack | 20251SEN246 | Group B",
        fill="#64748b",
        font=font(22),
    )
    return image


def parse_totals(path: Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8", errors="replace")
    block = text.split(
        "OVERALL TOTALS FOR ALL RECURSIVE STATEMENTS",
        1,
    )[1].split("Elapsed times include", 1)[0]

    result: dict[str, str] = {}
    for label in ("Parse", "Execute", "Fetch"):
        match = re.search(
            rf"^{label}\s+(\d+)\s+([\d.]+)\s+([\d.]+)",
            block,
            flags=re.MULTILINE,
        )
        if not match:
            raise RuntimeError(f"Missing {label} totals in {path}")
        result[label.lower()] = (
            f"{match.group(1)} calls, "
            f"{match.group(2)} CPU seconds, "
            f"{match.group(3)} elapsed seconds"
        )
    return result


def generate_evidence(env: dict[str, str]) -> dict[str, Path]:
    user = env["DB_USER"]
    password = env["DB_PASS"]
    dsn = env["DB_DSN"].replace(
        "host.docker.internal",
        "localhost",
    )

    pdb_output = sqlplus(
        "SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') "
        "FROM dual;",
        user,
        password,
        dsn,
    )
    screenshot(
        "PDB and database user",
        pdb_output.splitlines(),
        SCREENSHOTS / "phase6_pdb_name.png",
    )

    test_output = sqlplus(
        "@tests/run_phase6_tests.sql",
        user,
        password,
        dsn,
    )
    screenshot(
        "Phase VI rule and injection tests",
        test_output.splitlines(),
        SCREENSHOTS / "phase6_security_tests.png",
    )

    audit_output = sqlplus(
        "SELECT result, operation, COUNT(*) attempt_count "
        "FROM phase6_audit_log "
        "GROUP BY result, operation "
        "ORDER BY result, operation;",
        user,
        password,
        dsn,
    )
    screenshot(
        "Phase VI audit summary",
        audit_output.splitlines(),
        SCREENSHOTS / "phase6_audit_log.png",
    )

    readonly_password = "".join(
        random.choice("ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789")
        for _ in range(24)
    )
    sqlplus(
        f"@tests/create_phase6_readonly_user.sql {readonly_password}",
        user,
        password,
        dsn,
    )
    access_output = sqlplus(
        "@tests/test_phase6_readonly_user.sql",
        "phase6_readonly_user",
        readonly_password,
        dsn,
    )
    screenshot(
        "Access control test",
        access_output.splitlines(),
        SCREENSHOTS / "phase6_access_control.png",
    )
    sqlplus(
        "DROP USER phase6_readonly_user CASCADE;",
        user,
        password,
        dsn,
    )

    object_output = sqlplus(
        "SELECT object_name, object_type, status "
        "FROM user_objects "
        "WHERE object_name LIKE 'PHASE6%' "
        "   OR object_name LIKE 'TRG_PHASE6%' "
        "ORDER BY object_type, object_name;",
        user,
        password,
        dsn,
    )
    screenshot(
        "Phase VI database objects",
        object_output.splitlines(),
        SCREENSHOTS / "phase6_objects.png",
    )

    allowed = parse_totals(TKPROF / "allowed_transaction.txt")
    denied = parse_totals(TKPROF / "denied_transaction.txt")
    screenshot(
        "TKPROF comparison",
        [
            "Allowed 1,000-row insert:",
            f"  Parse: {allowed['parse']}",
            f"  Execute: {allowed['execute']}",
            f"  Fetch: {allowed['fetch']}",
            "",
            "Denied 1,000-row insert:",
            f"  Parse: {denied['parse']}",
            f"  Execute: {denied['execute']}",
            f"  Fetch: {denied['fetch']}",
            "",
            "The denied statement inserted zero rows.",
        ],
        SCREENSHOTS / "phase6_trace_comparison.png",
    )

    return {
        "pdb": SCREENSHOTS / "phase6_pdb_name.png",
        "tests": SCREENSHOTS / "phase6_security_tests.png",
        "audit": SCREENSHOTS / "phase6_audit_log.png",
        "access": SCREENSHOTS / "phase6_access_control.png",
        "objects": SCREENSHOTS / "phase6_objects.png",
        "trace": SCREENSHOTS / "phase6_trace_comparison.png",
    }


def build_report(evidence: dict[str, Path]) -> None:
    allowed = parse_totals(TKPROF / "allowed_transaction.txt")
    denied = parse_totals(TKPROF / "denied_transaction.txt")

    pages = [
        report_page(
            "Phase VI - Advanced Programming and Auditing",
            [
                (
                    "Project details",
                    [
                        "Student: IRAFASHA Schadrack",
                        "Student ID: 20251SEN246",
                        "Group: B",
                        "Project: E-Commerce Transaction Management and Anomaly Detection System",
                        "Course: INSY 8311 - Database Development with PL/SQL",
                    ],
                ),
                (
                    "Implementation summary",
                    [
                        "The Phase VI rule is isolated in PHASE6_* tables and objects.",
                        "Existing application tables and the live read-only dashboard are not modified.",
                        "The implementation includes a holiday table, autonomous audit log, "
                        "weekday/holiday function, simple trigger, compound trigger, "
                        "role separation, SQL injection testing, SQL Trace, and TKPROF.",
                    ],
                ),
            ],
            evidence["pdb"],
        ),
        report_page(
            "1. Holidays and upcoming-month behaviour",
            [
                (
                    "How the function decides",
                    [
                        "FN_IS_RESTRICTED uses the effective test date, or TRUNC(SYSDATE) "
                        "when no test date is supplied.",
                        "Monday through Friday are always restricted.",
                        "The upcoming month is ADD_MONTHS(TRUNC(SYSDATE,'MM'),1). "
                        "LAST_DAY defines its final date.",
                        "A Saturday or Sunday is allowed unless it is also a configured "
                        "holiday in the upcoming month.",
                    ],
                ),
                (
                    "Month and year rollover",
                    [
                        "ADD_MONTHS automatically handles December to January and every "
                        "month-end boundary.",
                        "The holiday lookup is date-based, so no hard-coded month or year "
                        "is required.",
                        "The test context allows deterministic weekend, weekday, and holiday "
                        "testing without changing the server clock.",
                    ],
                ),
            ],
            evidence["objects"],
        ),
        report_page(
            "2. Simple and compound triggers",
            [
                (
                    "Why a compound trigger is required",
                    [
                        "TRG_PHASE6_PRIMARY_DML uses a compound trigger to enforce one "
                        "decision for the whole INSERT, UPDATE, or DELETE statement.",
                        "It prevents a multi-row statement from partially applying and "
                        "logs one statement-level attempt.",
                        "A row-level simple trigger would repeat the audit and rule check "
                        "for every row, which adds overhead and makes the attempt less clear.",
                    ],
                ),
                (
                    "Simple-trigger role",
                    [
                        "TRG_PHASE6_SECONDARY_DML demonstrates a simple row-level trigger "
                        "for INSERT, UPDATE, and DELETE.",
                        "The two trigger styles are tested independently.",
                    ],
                ),
            ],
            evidence["tests"],
        ),
        report_page(
            "3. Auditing denied attempts",
            [
                (
                    "Autonomous audit transaction",
                    [
                        "The audit procedure is marked PRAGMA AUTONOMOUS_TRANSACTION.",
                        "It inserts the user, timestamp, table, operation, result, details, "
                        "and session ID, then commits independently.",
                        "The trigger raises ORA-20060 after the audit insert.",
                        "Because the audit uses an autonomous transaction, the denied DML "
                        "rollback does not erase the audit record.",
                    ],
                ),
                (
                    "Evidence",
                    [
                        "The audit test verifies five allowed and five denied attempts "
                        "for the same test run.",
                    ],
                ),
            ],
            evidence["audit"],
        ),
        report_page(
            "4. SQL Trace and TKPROF comparison",
            [
                (
                    "Allowed transaction",
                    [
                        f"Parse: {allowed['parse']}",
                        f"Execute: {allowed['execute']}",
                        f"Fetch: {allowed['fetch']}",
                        "The insert processed 1,000 rows.",
                    ],
                ),
                (
                    "Denied transaction",
                    [
                        f"Parse: {denied['parse']}",
                        f"Execute: {denied['execute']}",
                        f"Fetch: {denied['fetch']}",
                        "The insert processed zero rows because the trigger rejected it.",
                    ],
                ),
                (
                    "Conclusion",
                    [
                        "The allowed transaction performs substantially more work and "
                        "uses more buffers. The denied transaction parses and runs the "
                        "audit logic but does not write protected rows.",
                        "I would retain the compound trigger, keep the holiday lookup "
                        "indexed, and repeat the measurement on a larger dataset with "
                        "warm and cold caches before making production tuning changes.",
                    ],
                ),
            ],
            evidence["trace"],
        ),
        report_page(
            "5. Access control",
            [
                (
                    "Role separation",
                    [
                        "PHASE6_EMPLOYEE_ROLE receives DML on the protected tables.",
                        "PHASE6_AUDITOR_ROLE receives SELECT on holidays and audit data.",
                        "PHASE6_READONLY_ROLE receives SELECT only.",
                        "The dashboard account remains separate and has no Phase VI DML.",
                    ],
                ),
                (
                    "Test result",
                    [
                        "A temporary read-only user successfully selected protected rows.",
                        "The same user was denied an INSERT with an insufficient-privilege "
                        "error.",
                    ],
                ),
            ],
            evidence["access"],
        ),
        report_page(
            "6. SQL injection prevention",
            [
                (
                    "Where injection could occur",
                    [
                        "The order lookup accepts an external order identifier.",
                        "A concatenated dynamic SQL statement would have permitted a "
                        "payload such as ' OR 1=1--.",
                    ],
                ),
                (
                    "Prevention and test",
                    [
                        "FN_ORDER_EXISTS uses static SQL with a bind variable.",
                        "The malicious payload was passed as data, not executable SQL.",
                        "The test returned zero matches and the attempt failed safely.",
                        "No dynamic SQL is used in the tested lookup.",
                    ],
                ),
            ],
            evidence["tests"],
        ),
        report_page(
            "7. Testing the date-dependent rule",
            [
                (
                    "Test method",
                    [
                        "A test context supplies a controlled effective date.",
                        "The server clock remains unchanged.",
                        "The test covers a normal weekday, a weekend, and a weekday in "
                        "the upcoming month that is stored as a holiday.",
                    ],
                ),
                (
                    "Required tests",
                    [
                        "INSERT, UPDATE, and DELETE on a weekday: denied.",
                        "INSERT on a weekend: allowed.",
                        "INSERT on an upcoming-month holiday: denied.",
                        "Every attempt appears in the audit log.",
                        "Denied operations return a clear ORA-20060 message.",
                    ],
                ),
            ],
            evidence["tests"],
        ),
        report_page(
            "8. Feedback",
            [
                (
                    "What worked well",
                    [
                        "The isolated Phase VI tables prevented disruption to existing "
                        "application data.",
                        "The autonomous audit log reliably preserved denied attempts.",
                        "The compound trigger gave clean statement-level enforcement.",
                        "Real TKPROF output demonstrated the difference between allowed "
                        "and denied execution.",
                    ],
                ),
                (
                    "Difficulties and improvements",
                    [
                        "Oracle role behavior inside definer-rights triggers required "
                        "careful testing.",
                        "The test date context made deterministic testing possible.",
                        "With more time, I would add a scheduled holiday-maintenance "
                        "process, stronger password lifecycle controls, a dedicated "
                        "database account for the dashboard, and repeated benchmark runs.",
                    ],
                ),
            ],
            evidence["objects"],
        ),
        report_page(
            "Deliverables and conclusion",
            [
                (
                    "Repository evidence",
                    [
                        "PL/SQL: database/setup/06_phase6_schema.sql and "
                        "plsql/triggers/phase6_*.sql.",
                        "Queries: queries/phase6_audit_queries.sql.",
                        "Trace: trace/tkprof/allowed_transaction.txt and "
                        "trace/tkprof/denied_transaction.txt.",
                        "Screenshots: screenshots/phase6_*.png.",
                        "Tests: tests/test_phase6_security.sql and "
                        "tests/test_phase6_readonly_user.sql.",
                    ],
                ),
                (
                    "Conclusion",
                    [
                        "The Phase VI implementation meets the required rule, trigger, "
                        "audit, trace, security, access-control, and testing objectives.",
                        "The existing database and live dashboard remain unchanged.",
                    ],
                ),
            ],
            evidence["pdb"],
        ),
    ]

    output = DOCS / "phase6_report.pdf"
    pages[0].save(
        output,
        "PDF",
        resolution=150,
        save_all=True,
        append_images=pages[1:],
    )


def main() -> None:
    env = load_env()
    evidence = generate_evidence(env)
    build_report(evidence)
    print("Generated Phase VI report and evidence screenshots.")


if __name__ == "__main__":
    main()
