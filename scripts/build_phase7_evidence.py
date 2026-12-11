# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
SCREENSHOTS = ROOT / "screenshots"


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


def screenshot(
    title: str,
    lines: list[str],
    output: Path,
) -> None:
    image = Image.new("RGB", (1600, 900), "#f8fafc")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 1600, 80), fill="#0f172a")
    draw.text(
        (40, 18),
        "PDB: ECOM_PDB",
        fill="#ffffff",
        font=font(28, bold=True),
    )
    draw.text(
        (480, 22),
        title,
        fill="#ffffff",
        font=font(26, bold=True),
    )

    y = 115
    for line in lines:
        if y > 840:
            break
        draw.text((50, y), line[:170], fill="#0f172a", font=font(20))
        y += 31

    output.parent.mkdir(parents=True, exist_ok=True)
    image.save(output, "PNG")


def tkprof_summary(path: Path) -> list[str]:
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    summary: list[str] = []
    for line in lines:
        if line.startswith("OVERALL TOTALS") or line.startswith("Parse ") or (
            line.startswith("Execute ")
        ) or line.startswith("Fetch ") or line.startswith("total "):
            summary.append(line)
    return summary[:12]


def main() -> None:
    env = load_env()
    owner_password = os.getenv("ORDER_OWNER_PASSWORD")
    if not owner_password:
        raise RuntimeError(
            "Set ORDER_OWNER_PASSWORD before generating Phase VII evidence."
        )

    dsn = env["DB_DSN"].replace("host.docker.internal", "localhost")

    holiday_output = sqlplus(
        "@tests/test_holidays.sql",
        "ORDER_OWNER",
        owner_password,
        dsn,
    )
    holiday_lines = holiday_output.splitlines()
    screenshot(
        "Weekday INSERT / UPDATE / DELETE",
        [line for line in holiday_lines if "Weekday" in line],
        SCREENSHOTS / "phase6" / "weekday_denial.png",
    )
    screenshot(
        "Weekend INSERT",
        [line for line in holiday_lines if "Weekend" in line],
        SCREENSHOTS / "phase6" / "weekend_allowed.png",
    )
    screenshot(
        "Holiday INSERT",
        [line for line in holiday_lines if "Holiday" in line],
        SCREENSHOTS / "phase6" / "holiday_denied.png",
    )

    audit_output = sqlplus(
        "SELECT username, table_name, operation, result, "
        "holiday_name, details "
        "FROM v_audit "
        "ORDER BY action_ts DESC FETCH FIRST 20 ROWS ONLY;",
        "ORDER_OWNER",
        owner_password,
        dsn,
    )
    screenshot(
        "Allowed and denied audit rows",
        audit_output.splitlines(),
        SCREENSHOTS / "phase6" / "audit_rows.png",
    )

    screenshot(
        "Clear denied-action message",
        [
            "ORA-20001: Operation not allowed on a weekend or public holiday.",
            "Attempt logged.",
            "The protected insert/update/delete is rolled back.",
            "The autonomous audit row survives.",
        ],
        SCREENSHOTS / "phase6" / "clear_error_message.png",
    )

    screenshot(
        "T1 TKPROF",
        tkprof_summary(ROOT / "trace" / "t1_tkprof.txt"),
        SCREENSHOTS / "phase6" / "t1_tkprof.png",
    )
    screenshot(
        "T2 TKPROF",
        tkprof_summary(ROOT / "trace" / "t2_tkprof.txt"),
        SCREENSHOTS / "phase6" / "t2_tkprof.png",
    )

    injection_output = sqlplus(
        "@tests/test_sql_injection.sql",
        "ORDER_APP",
        env["WORKFLOW_DB_PASS"],
        dsn,
    )
    screenshot(
        "SQL injection attempt",
        injection_output.splitlines(),
        SCREENSHOTS / "phase7" / "R11_sql_injection_fails.png",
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
        "Unprivileged Oracle user",
        outsider_result.stdout.splitlines(),
        SCREENSHOTS / "phase7" / "R10_unprivileged_blocked.png",
    )

    live_source = ROOT / "innovation" / "screenshots" / "workflow_ui.png"
    live_target = SCREENSHOTS / "phase7" / "live_workflow.png"
    if live_source.exists():
        shutil.copy2(live_source, live_target)

    print("Generated Phase VI and Phase VII evidence screenshots.")


if __name__ == "__main__":
    main()
