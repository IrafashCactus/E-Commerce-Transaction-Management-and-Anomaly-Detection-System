"""Generate the project diagrams, presentation, and PDF report."""

# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

from __future__ import annotations

import html
import zipfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"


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


def draw_diagram(
    output: Path,
    title: str,
    nodes: list[tuple[str, str]],
    columns: int = 5,
) -> None:
    image = Image.new("RGB", (1400, 820), "#f8fafc")
    draw = ImageDraw.Draw(image)
    draw.text((60, 35), title, fill="#0f172a", font=font(34, bold=True))

    box_width = 250
    box_height = 120
    gap = 45
    columns = min(columns, len(nodes))
    rows = (len(nodes) + columns - 1) // columns
    total_width = columns * box_width + (columns - 1) * gap
    x = (1400 - total_width) // 2
    row_y = [240 + row * 220 for row in range(rows)]

    for index, (heading, detail) in enumerate(nodes):
        row, column = divmod(index, columns)
        left = x + column * (box_width + gap)
        y = row_y[row]
        right = left + box_width
        draw.rounded_rectangle(
            (left, y, right, y + box_height),
            radius=18,
            fill="#ffffff",
            outline="#2563eb",
            width=4,
        )
        draw.text(
            (left + 18, y + 20),
            heading,
            fill="#1e3a8a",
            font=font(22, bold=True),
        )
        wrapped = detail.split("\n")
        for line_index, line in enumerate(wrapped):
            draw.text(
                (left + 18, y + 58 + line_index * 24),
                line,
                fill="#334155",
                font=font(16),
            )

        if column < columns - 1 and index < len(nodes) - 1:
            arrow_y = y + box_height // 2
            arrow_start = right + 8
            arrow_end = right + gap - 8
            draw.line(
                (arrow_start, arrow_y, arrow_end, arrow_y),
                fill="#2563eb",
                width=5,
            )
            draw.polygon(
                (
                    (arrow_end, arrow_y),
                    (arrow_end - 12, arrow_y - 8),
                    (arrow_end - 12, arrow_y + 8),
                ),
                fill="#2563eb",
            )
        elif row < rows - 1:
            arrow_x = left + box_width // 2
            arrow_start = y + box_height + 8
            arrow_end = row_y[row + 1] - 8
            draw.line(
                (arrow_x, arrow_start, arrow_x, arrow_end),
                fill="#2563eb",
                width=5,
            )
            draw.polygon(
                (
                    (arrow_x, arrow_end),
                    (arrow_x - 8, arrow_end - 12),
                    (arrow_x + 8, arrow_end - 12),
                ),
                fill="#2563eb",
            )

    draw.text(
        (60, 730),
        "E-Commerce Transaction Management and Anomaly Detection System",
        fill="#64748b",
        font=font(18),
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    image.save(output, "PNG")


def build_diagrams() -> None:
    draw_diagram(
        DOCS / "design" / "system_architecture.png",
        "System architecture",
        [
            ("Olist CSVs", "Historical source\nfiles"),
            ("Preparation", "Cleaning and\naggregation"),
            ("Oracle 26ai", "Normalized tables\nand constraints"),
            ("PL/SQL", "Eight anomaly\nrules"),
            ("Streamlit", "Dashboard and\ninvestigation"),
        ],
    )


def build_erd() -> None:
    image = Image.new("RGB", (2400, 1900), "#f8fafc")
    draw = ImageDraw.Draw(image)
    draw.text(
        (70, 35),
        "Complete database ERD",
        fill="#0f172a",
        font=font(38, bold=True),
    )
    draw.text(
        (70, 90),
        "Source schema + append-only workflow and Phase VI security objects",
        fill="#475569",
        font=font(22),
    )

    tables = [
        ("CUSTOMERS", "customer_id PK"),
        ("GEOLOCATION", "zip_prefix PK"),
        ("SELLERS", "seller_id PK"),
        ("PRODUCT_CATEGORIES", "category_id PK"),
        ("PRODUCTS", "product_id PK"),
        ("ORDERS", "order_id PK"),
        ("ORDER_ITEMS", "(order_id, item_id) PK"),
        ("PAYMENTS", "(order_id, sequence) PK"),
        ("REVIEWS", "review_id PK"),
        ("ROLES", "role_code PK"),
        ("USERS", "username PK"),
        ("WORKFLOW_CASES", "case_id PK"),
        ("WORKFLOW_ORDER_SNAPSHOTS", "snapshot_id PK"),
        ("WORKFLOW_STATE", "state_id PK"),
        ("WORKFLOW_TRANSITION_RULES", "(from_state, action) PK"),
        ("ANOMALY_FLAGS", "anomaly_id PK"),
        ("ANOMALY_RESOLUTIONS", "resolution_id PK"),
        ("DELIVERY_EVENTS", "delivery_event_id PK"),
        ("CLOSEOUT_EVENTS", "closeout_event_id PK"),
        ("HOLIDAYS", "holiday_id PK"),
        ("AUDIT_LOG", "audit_id PK"),
        ("PHASE6_PROTECTED_RECORDS", "record_id PK"),
        ("PHASE6_SECONDARY_RECORDS", "record_id PK"),
    ]

    box_width = 540
    box_height = 118
    gap_x = 35
    gap_y = 25
    columns = 4
    start_x = 70
    start_y = 150

    for index, (table_name, key_text) in enumerate(tables):
        row, column = divmod(index, columns)
        left = start_x + column * (box_width + gap_x)
        top = start_y + row * (box_height + gap_y)
        draw.rounded_rectangle(
            (left, top, left + box_width, top + box_height),
            radius=12,
            fill="#ffffff",
            outline="#2563eb",
            width=3,
        )
        draw.text(
            (left + 18, top + 18),
            table_name,
            fill="#1e3a8a",
            font=font(19, bold=True),
        )
        draw.text(
            (left + 18, top + 58),
            key_text,
            fill="#334155",
            font=font(16),
        )

    draw.text(
        (70, 1810),
        "Key relationships: ORDERS -> ORDER_ITEMS/PAYMENTS/REVIEWS; "
        "WORKFLOW_CASES -> snapshots/state/anomalies/delivery/closeout; "
        "ANOMALY_FLAGS -> ANOMALY_RESOLUTIONS.",
        fill="#475569",
        font=font(18),
    )
    (DOCS / "design").mkdir(parents=True, exist_ok=True)
    image.save(DOCS / "design" / "erd.png", "PNG")
    draw_diagram(
        DOCS / "pipeline" / "data_pipeline.png",
        "Data pipeline",
        [
            ("Data source", "Olist CSV files\nCC BY-NC-SA 4.0\n137.66 MB"),
            ("Quality & design", "Dataset card, missing values,\nduplicates, UNF -> 3NF, ERD"),
            ("Database", "ECOM_PDB,\nORDER_OWNER / ORDER_APP"),
            ("Cleaning & loading", "Timestamp and type cleaning,\nappend-only workflow tables"),
            ("Business logic", "WORKFLOW_PKG,\nprocedures and state machine"),
            ("Rules & security", "Weekday/holiday triggers,\nroles, audit, bind vars"),
            ("Innovation", "Streamlit 9_Workflow.py,\nviews and package calls"),
            ("Final results", "Case status, anomaly resolution,\ndelivery, close-out, audit"),
        ],
        columns=4,
    )
    draw_diagram(
        DOCS / "business_process" / "process_flow.png",
        "Analysis workflow",
        [
            ("Load", "Historical records\nin Oracle"),
            ("Analyze", "Run eight\nrules"),
            ("Persist", "Flags and\naudit rows"),
            ("Investigate", "Set status and\nnotes"),
            ("Report", "Dashboard and\nexport"),
        ],
    )


SLIDES = [
    (
        "E-Commerce Transaction Management",
        [
            "Order-to-delivery anomaly workflow",
            "IRAFASHA Schadrack | 20251SEN246 | Group B",
            "Course: INSY 8311 | Instructor: Eric Maniraguha",
            "GitHub: IrafashCactus/E-Commerce-Transaction-Management-and-Anomaly-Detection-System",
        ],
    ),
    (
        "Problem",
        [
            "Clerks, reviewers, delivery staff, managers, and auditors",
            "Manual review is slow and inconsistent",
            "Existing data must remain unchanged",
        ],
    ),
    (
        "Solution",
        [
            "Append-only workflow tables and state history",
            "Role-gated PL/SQL state machine",
            "Read-only monitoring and role-based innovation UI",
            "Objectives: control, audit, explain, and demonstrate",
        ],
    ),
    (
        "Data and database design",
        [
            "Olist source dataset and documented quality checks",
            "Normalized source schema plus immutable workflow extension",
            "ERD, data dictionary, sequences, indexes, and constraints",
        ],
    ),
    (
        "Business process",
        [
            "Order Intake -> Validation -> Decision/Resolution",
            "Delivery/Execution -> Close-out",
            "CLERK, SYSTEM, REVIEWER, DELIVERY, and MANAGER",
        ],
    ),
    (
        "PL/SQL approach",
        [
            "Role-check helper used by every public procedure",
            "Transition-table validation",
            "Append-only anomaly, resolution, delivery, and close-out records",
        ],
    ),
    (
        "Triggers, security, and auditing",
        [
            "Weekday and upcoming-month holiday enforcement",
            "Simple and compound triggers",
            "Autonomous audit logging",
            "ORDER_OWNER / ORDER_APP and APP_ROLE least privilege",
        ],
    ),
    (
        "Innovation live demo",
        [
            "Python Streamlit role-based workflow UI",
            "Calls WORKFLOW_PKG only",
            "Cannot bypass role checks or triggers",
            "Real Oracle PDB connection",
        ],
    ),
    (
        "Results and data pipeline",
        [
            "Role, state-machine, injection, and privilege tests pass",
            "SQL Trace and TKPROF evidence",
            "Eight-stage pipeline: source -> quality/design -> database -> cleaning/loading -> business logic -> rules/security/audit -> innovation -> final results",
        ],
    ),
    (
        "Conclusion and future work",
        [
            "Immutable source data with append-only workflow history",
            "Future: external integration and scheduled holiday loading",
            "Future: stronger identity federation and repeated benchmarks",
        ],
    ),
]


def xml_text(value: str) -> str:
    return html.escape(value)


def slide_xml(title: str, bullets: list[str]) -> str:
    shapes = [
        (
            "title",
            457200,
            274320,
            8229600,
            914400,
            title,
            28,
            True,
        )
    ]
    for index, bullet in enumerate(bullets):
        shapes.append(
            (
                f"bullet{index}",
                914400,
                1500000 + index * 700000,
                7315200,
                600000,
                bullet,
                20,
                False,
            )
        )

    xml_shapes = []
    for shape_id, x, y, cx, cy, text, size, bold in shapes:
        xml_shapes.append(
            f"""
            <p:sp>
              <p:nvSpPr>
                <p:cNvPr id="{len(xml_shapes) + 2}" name="{shape_id}"/>
                <p:cNvSpPr txBox="1"/>
                <p:nvPr/>
              </p:nvSpPr>
              <p:spPr>
                <a:xfrm><a:off x="{x}" y="{y}"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm>
                <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
                <a:noFill/><a:ln><a:noFill/></a:ln>
              </p:spPr>
              <p:txBody>
                <a:bodyPr/><a:lstStyle/>
                <a:p>
                  <a:r>
                    <a:rPr lang="en-US" sz="{size * 100}" b="{1 if bold else 0}">
                      <a:solidFill><a:srgbClr val="{'1E3A8A' if bold else '334155'}"/></a:solidFill>
                    </a:rPr>
                    <a:t>{xml_text(text)}</a:t>
                  </a:r>
                  <a:endParaRPr lang="en-US" sz="{size * 100}"/>
                </a:p>
              </p:txBody>
            </p:sp>
            """
        )

    return f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
       xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
       xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
  <p:cSld><p:spTree>
    <p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>
    <p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/>
      <a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>
    {''.join(xml_shapes)}
  </p:spTree></p:cSld>
  <p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
</p:sld>
"""


def build_presentation() -> None:
    output = (
        DOCS
        / "presentation"
        / "GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx"
    )
    output.parent.mkdir(parents=True, exist_ok=True)

    slide_ids = "".join(
        f'<p:sldId id="{255 + index}" r:id="rId{index + 2}"/>'
        for index in range(len(SLIDES))
    )
    relationships = "".join(
        f'<Relationship Id="rId{index + 2}" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" '
        f'Target="slides/slide{index + 1}.xml"/>'
        for index in range(len(SLIDES))
    )

    files = {
        "[Content_Types].xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>
<Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>
<Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>
<Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>
<Override PartName="/ppt/presProps.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presProps+xml"/>
<Override PartName="/ppt/viewProps.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.viewProps+xml"/>
<Override PartName="/ppt/tableStyles.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.tableStyles+xml"/>
<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>
<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>
</Types>""",
        "_rels/.rels": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>
</Relationships>""",
        "docProps/core.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties"
xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/"
xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
<dc:title>E-Commerce Anomaly Detection</dc:title><dc:creator>Project team</dc:creator>
<dcterms:created xsi:type="dcterms:W3CDTF">2026-12-10T00:00:00Z</dcterms:created>
</cp:coreProperties>""",
        "docProps/app.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties"
xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">
<Application>Microsoft Office PowerPoint</Application><Slides>{len(SLIDES)}</Slides>
</Properties>""",
        "ppt/presentation.xml": f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
<p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst>
<p:sldIdLst>{slide_ids}</p:sldIdLst>
<p:sldSz cx="9144000" cy="6858000" type="screen4x3"/><p:notesSz cx="6858000" cy="9144000"/>
</p:presentation>""",
        "ppt/_rels/presentation.xml.rels": f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>
{relationships}
</Relationships>""",
        "ppt/slideMasters/slideMaster1.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
<p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>
<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>
</p:spTree></p:cSld><p:clrMap accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" bg1="lt1" bg2="lt2" folHlink="folHlink" hlink="hlink" tx1="dk1" tx2="dk2"/>
<p:sldLayoutIdLst><p:sldLayoutId id="1" r:id="rId1"/></p:sldLayoutIdLst>
</p:sldMaster>""",
        "ppt/slideMasters/_rels/slideMaster1.xml.rels": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/>
</Relationships>""",
        "ppt/slideLayouts/slideLayout1.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank">
<p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>
<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>
</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
</p:sldLayout>""",
        "ppt/slideLayouts/_rels/slideLayout1.xml.rels": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/>
</Relationships>""",
        "ppt/theme/theme1.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="Project Theme">
<a:themeElements><a:clrScheme name="Project"><a:dk1><a:srgbClr val="0F172A"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="334155"/></a:dk2><a:lt2><a:srgbClr val="F8FAFC"/></a:lt2><a:accent1><a:srgbClr val="2563EB"/></a:accent1><a:accent2><a:srgbClr val="0EA5E9"/></a:accent2><a:accent3><a:srgbClr val="14B8A6"/></a:accent3><a:accent4><a:srgbClr val="8B5CF6"/></a:accent4><a:accent5><a:srgbClr val="F59E0B"/></a:accent5><a:accent6><a:srgbClr val="EF4444"/></a:accent6><a:hlink><a:srgbClr val="2563EB"/></a:hlink><a:folHlink><a:srgbClr val="7C3AED"/></a:folHlink></a:clrScheme><a:fontScheme name="Project"><a:majorFont><a:latin typeface="Arial"/></a:majorFont><a:minorFont><a:latin typeface="Arial"/></a:minorFont></a:fontScheme><a:fmtScheme name="Project"><a:fillStyleLst/><a:lnStyleLst/><a:effectStyleLst/><a:bgFillStyleLst/></a:fmtScheme></a:themeElements>
</a:theme>""",
        "ppt/presProps.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:presentationPr xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"/>""",
        "ppt/viewProps.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:viewPr xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:normalViewPr/><p:gridSpacing cx="78028800" cy="78028800"/></p:viewPr>""",
        "ppt/tableStyles.xml": """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<a:tblStyleLst xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" def="{5C22544A-7EE6-4342-B048-85BDC9FD1C3A}"/>""",
    }

    for index, (title, bullets) in enumerate(SLIDES, start=1):
        files[f"ppt/slides/slide{index}.xml"] = slide_xml(title, bullets)
        files[f"ppt/slides/_rels/slide{index}.xml.rels"] = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
</Relationships>"""

    slide_overrides = "".join(
        f'<Override PartName="/ppt/slides/slide{index}.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>'
        for index in range(1, len(SLIDES) + 1)
    )
    files["[Content_Types].xml"] = files["[Content_Types].xml"].replace(
        "</Types>",
        slide_overrides + "</Types>",
    )

    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, content in files.items():
            archive.writestr(name, content)


def pdf_escape(value: str) -> str:
    return value.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")


def build_report() -> None:
    output = DOCS / "phase6_report.pdf"
    objects: list[bytes] = []

    def add(value: bytes) -> int:
        objects.append(value)
        return len(objects)

    font_id = add(b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>")
    page_ids: list[int] = []
    for title, bullets in SLIDES:
        lines = [title, ""] + [f"- {bullet}" for bullet in bullets]
        commands = [
            "BT",
            "/F1 18 Tf",
            "72 750 Td",
        ]
        for index, line in enumerate(lines):
            if index:
                commands.append("0 -28 Td")
            commands.append(f"({pdf_escape(line)}) Tj")
        commands.append("ET")
        stream = ("\n".join(commands) + "\n").encode("ascii")
        content_id = add(
            f"<< /Length {len(stream)} >>\nstream\n".encode("ascii")
            + stream
            + b"endstream"
        )
        page_id = add(b"")
        page_ids.append(page_id)

    pages_id = add(b"")
    objects[pages_id - 1] = (
        "<< /Type /Pages /Kids ["
        + " ".join(f"{page_id} 0 R" for page_id in page_ids)
        + f"] /Count {len(page_ids)} >>"
    ).encode("ascii")

    for page_id, content_id in zip(page_ids, range(2, len(page_ids) * 2 + 1, 2)):
        objects[page_id - 1] = (
            f"<< /Type /Page /Parent {pages_id} 0 R /MediaBox [0 0 612 792] "
            f"/Resources << /Font << /F1 {font_id} 0 R >> >> "
            f"/Contents {content_id} 0 R >>"
        ).encode("ascii")

    catalog_id = add(f"<< /Type /Catalog /Pages {pages_id} 0 R >>".encode("ascii"))

    pdf = bytearray(b"%PDF-1.4\n")
    offsets = [0]
    for object_id, value in enumerate(objects, start=1):
        offsets.append(len(pdf))
        pdf.extend(f"{object_id} 0 obj\n".encode("ascii"))
        pdf.extend(value)
        pdf.extend(b"\nendobj\n")

    xref = len(pdf)
    pdf.extend(f"xref\n0 {len(objects) + 1}\n".encode("ascii"))
    pdf.extend(b"0000000000 65535 f\r\n")
    for offset in offsets[1:]:
        pdf.extend(f"{offset:010d} 00000 n\r\n".encode("ascii"))
    pdf.extend(
        (
            f"trailer\n<< /Size {len(objects) + 1} /Root {catalog_id} 0 R >>\n"
            f"startxref\n{xref}\n%%EOF\n"
        ).encode("ascii")
    )
    output.write_bytes(pdf)


def main() -> None:
    build_diagrams()
    build_erd()
    build_presentation()
    print("Generated diagrams and the Phase VII presentation.")


if __name__ == "__main__":
    main()
