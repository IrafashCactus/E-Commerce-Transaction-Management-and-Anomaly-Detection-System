"""Generate the project diagrams, presentation, and PDF report."""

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
) -> None:
    image = Image.new("RGB", (1400, 820), "#f8fafc")
    draw = ImageDraw.Draw(image)
    draw.text((60, 35), title, fill="#0f172a", font=font(34, bold=True))

    box_width = 250
    box_height = 120
    gap = 45
    total_width = len(nodes) * box_width + (len(nodes) - 1) * gap
    x = (1400 - total_width) // 2
    y = 320

    for index, (heading, detail) in enumerate(nodes):
        left = x + index * (box_width + gap)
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

        if index < len(nodes) - 1:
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
    draw_diagram(
        DOCS / "pipeline" / "data_pipeline.png",
        "Data pipeline",
        [
            ("Raw data", "Nine Olist CSV\nfiles"),
            ("Validate", "Schema and\nquality checks"),
            ("Load", "Ordered bulk\ninserts"),
            ("Detect", "Package execution\nand audit"),
            ("Review", "Dashboard and\nCSV report"),
        ],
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
        "E-Commerce Anomaly Detection",
        ["Oracle, Streamlit, and Docker", "Live read-only monitoring"],
    ),
    (
        "Problem and scope",
        [
            "Related transaction records are difficult to review manually",
            "Upstream systems ingest transactions and generate findings",
            "The dashboard provides live read-only visibility",
        ],
    ),
    (
        "System architecture",
        [
            "Upstream transaction systems",
            "Oracle normalized schema",
            "ANOMALY_FLAGS and AUDIT_LOG",
            "Streamlit dashboard",
            "Docker Compose deployment",
        ],
    ),
    (
        "Database design",
        [
            "Transaction and anomaly tables",
            "ANOMALY_FLAGS and AUDIT_LOG",
            "Primary and foreign keys",
            "Indexes for joins and reporting",
        ],
    ),
    (
        "Anomaly rules",
        [
            "Payment mismatch",
            "Late shipment and delivery",
            "Missing delivery",
            "Duplicate review",
            "Missing category",
            "Freight outlier",
            "Seller risk",
        ],
    ),
    (
        "Detection workflow",
        [
            "Upstream systems run detection",
            "Insert only new natural-key findings",
            "Write audit records",
            "Dashboard reads without changing the database",
        ],
    ),
    (
        "Dashboard",
        [
            "KPIs and rule summaries",
            "Severity and status distributions",
            "Recent evidence",
            "Order, payment, shipment, seller, audit, and report pages",
        ],
    ),
    (
        "Investigation workflow",
        [
            "Review open findings",
            "View current status",
            "Upstream processes manage status changes",
            "Audit changes remain visible",
        ],
    ),
    (
        "Data loading",
        [
            "Upstream transaction ingestion",
            "Oracle transaction and anomaly tables",
            "Read-only dashboard connection",
            "No application database writes",
            "SELECT-only queries",
        ],
    ),
    (
        "Testing",
        [
            "All eight anomaly rules",
            "Duplicate suppression",
            "Payment constraints and audit",
            "Read-only dashboard pages",
            "Oracle read-only transaction mode",
        ],
    ),
    (
        "Deployment",
        [
            "Docker Compose on port 8501",
            "Oracle host access through host.docker.internal",
            "Environment-based credentials",
            "30-second dashboard refresh",
            "Restart policy",
        ],
    ),
    (
        "Results and limitations",
        [
            "Findings are analytical signals, not confirmed fraud",
            "Upstream systems own ingestion and detection",
            "The dashboard never changes the database",
            "Use a SELECT-only database account",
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
    output = DOCS / "presentation" / "final_presentation.pptx"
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
<Application>Microsoft Office PowerPoint</Application><Slides>12</Slides>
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
    build_presentation()
    build_report()
    print("Generated diagrams, presentation, and report.")


if __name__ == "__main__":
    main()
