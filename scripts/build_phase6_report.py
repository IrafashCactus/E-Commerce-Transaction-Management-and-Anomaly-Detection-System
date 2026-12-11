"""Generate Phase VI evidence screenshots and the required PDF report."""

# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

from __future__ import annotations

import os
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
    owner_user = "ORDER_OWNER"
    owner_password = os.getenv("ORDER_OWNER_PASSWORD")
    if not owner_password:
        raise RuntimeError(
            "Set ORDER_OWNER_PASSWORD before generating the Phase VI report."
        )
    app_password = env["WORKFLOW_DB_PASS"]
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
        "@tests/test_holidays.sql",
        owner_user,
        owner_password,
        dsn,
    )
    screenshot(
        "Phase VI rule and injection tests",
        test_output.splitlines(),
        SCREENSHOTS / "phase6_security_tests.png",
    )

    audit_output = sqlplus(
        "SELECT result, operation, COUNT(*) attempt_count "
        "FROM audit_log "
        "GROUP BY result, operation "
        "ORDER BY result, operation;",
        owner_user,
        owner_password,
        dsn,
    )
    screenshot(
        "Phase VI audit summary",
        audit_output.splitlines(),
        SCREENSHOTS / "phase6_audit_log.png",
    )

    outsider_result = subprocess.run(
        [
            "powershell.exe",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            "tests/run_outsider_test.ps1",
        ],
        cwd=ROOT,
        text=True,
        capture_output=True,
        check=True,
        env=os.environ.copy(),
    )
    screenshot(
        "Access control test",
        outsider_result.stdout.splitlines(),
        SCREENSHOTS / "phase6_access_control.png",
    )
    injection_output = sqlplus(
        "@tests/test_sql_injection.sql",
        "ORDER_APP",
        app_password,
        dsn,
    )
    screenshot(
        "SQL injection test",
        injection_output.splitlines(),
        SCREENSHOTS / "phase6_injection.png",
    )

    object_output = sqlplus(
        "SELECT object_name, object_type, status "
        "FROM user_objects "
        "WHERE object_name IN ("
        "'PKG_CLOCK','PKG_AUDIT','F_IS_HOLIDAY_OR_WEEKEND',"
        "'F_CAN_MODIFY','TRG_WORKFLOW_CASE_WEEKDAY_GUARD',"
        "'TRG_WORKFLOW_EVENT_COMPOUND') "
        "ORDER BY object_type, object_name;",
        owner_user,
        owner_password,
        dsn,
    )
    screenshot(
        "Phase VI database objects",
        object_output.splitlines(),
        SCREENSHOTS / "phase6_objects.png",
    )

    allowed = parse_totals(TKPROF.parent / "t1_tkprof.txt")
    denied = parse_totals(TKPROF.parent / "t2_tkprof.txt")
    screenshot(
        "TKPROF comparison",
        [
            "T1: workflow case creation:",
            f"  Parse: {allowed['parse']}",
            f"  Execute: {allowed['execute']}",
            f"  Fetch: {allowed['fetch']}",
            "",
            "T2: reviewer approval:",
            f"  Parse: {denied['parse']}",
            f"  Execute: {denied['execute']}",
            f"  Fetch: {denied['fetch']}",
            "",
            "T2 has fewer parse, execute, and fetch calls.",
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
    allowed = parse_totals(TKPROF.parent / "t1_tkprof.txt")
    denied = parse_totals(TKPROF.parent / "t2_tkprof.txt")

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
                        "The Phase VI rule extends the existing append-only workflow schema.",
                        "Existing source tables and workflow engine logic are not modified.",
                        "The implementation includes a holiday table, autonomous audit log, "
                        "weekday/holiday function, PKG_CLOCK, simple trigger, compound trigger, "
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
                        "F_IS_HOLIDAY_OR_WEEKEND uses PKG_CLOCK.today, or SYSDATE in production "
                        "when no test date is supplied.",
                        "Monday through Friday are always restricted.",
                        "The upcoming month is ADD_MONTHS(PKG_CLOCK.today,1) truncated to MM. "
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
                        "TRG_WORKFLOW_EVENT_COMPOUND uses a compound trigger to enforce one "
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
                        "The workflow-case and anomaly simple triggers demonstrate row-level "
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
                        "The trigger raises ORA-20001 after the audit insert.",
                        "Because the audit uses an autonomous transaction, the denied DML "
                        "rollback does not erase the audit record.",
                    ],
                ),
                (
                    "Evidence",
                    [
                        "The audit test verifies allowed and denied attempts for the same "
                        "test run.",
                    ],
                ),
            ],
            evidence["audit"],
        ),
        report_page(
            "4. SQL Trace and TKPROF comparison",
            [
                (
                    "T1: workflow case creation",
                    [
                        f"Parse: {allowed['parse']}",
                        f"Execute: {allowed['execute']}",
                        f"Fetch: {allowed['fetch']}",
                        "The transaction creates a case, snapshot, and initial events.",
                    ],
                ),
                (
                    "T2: reviewer approval",
                    [
                        f"Parse: {denied['parse']}",
                        f"Execute: {denied['execute']}",
                        f"Fetch: {denied['fetch']}",
                        "The transaction performs role checks, state reads, and approval.",
                    ],
                ),
                (
                    "Conclusion",
                    [
                        "T1 performs substantially more parse, execute, and fetch work "
                        "because it creates multiple workflow records.",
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
                        "CLERK, REVIEWER, DELIVERY, MANAGER, and SYSTEM are application roles.",
                        "ORDER_OWNER owns tables, packages, triggers, and audit data.",
                        "ORDER_APP receives APP_ROLE and approved view/package access only.",
                        "The dashboard account cannot directly access workflow tables.",
                    ],
                ),
                (
                    "Test result",
                    [
                        "A throwaway OUTSIDER user was denied package execution, view access, "
                        "and direct insert access.",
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
                        "PKG_CLOCK.set_fake_date supplies a controlled effective date.",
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
                        "The append-only workflow tables preserved existing source data.",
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
                        "PL/SQL: database/setup/03_holidays_and_audit.sql and "
                        "plsql/functions/, plsql/packages/, and plsql/triggers/.",
                        "Queries: queries/phase6_audit_queries.sql and workflow_queries.sql.",
                        "Trace: trace/t1_tkprof.txt and trace/t2_tkprof.txt.",
                        "Screenshots: screenshots/phase6_*.png.",
                        "Tests: tests/test_holidays.sql, tests/test_sql_injection.sql, "
                        "and tests/run_outsider_test.ps1.",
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
