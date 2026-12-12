# Placeholders to replace

This inventory is a starting scan for the requested patterns, not a claim that every bracketed example in documentation is a defect. Many SQL placeholders are deliberately generic so readers do not paste real passwords into source files. Keep secrets in ignored local `.env` files.

## Search command

From PowerShell at repository root:

```powershell
Get-ChildItem -Path . -Recurse -File -Include *.md,*.sql,*.py |
  Select-String -Pattern '<your_password>|<YOUR NAME>|<YOUR STUDENT ID>|<YOUR GROUP>|<GITHUB URL>|<PDB NAME>|TODO|FIXME|ChangeMe|ReplaceMe'
```

This scans Markdown, SQL, and Python text files. It does not inspect presentation binaries or images. To inspect the slides, open the `.pptx` and search each slide per `PRESENTATION_TO_FILL.md`.

## Known user-owned values

| File path | Line | Placeholder text | Replace with |
|---|---:|---|---|
| `README.md` | 338 | `<your_password>` | Keep as a safe example; do not replace with a real password. |
| `innovation/README.md` | 42 | `<your_password>` | Keep as a safe example; do not replace with a real password. |
| `innovation/README.md` | 52 | `<your_password>` | Documentation example; keep as a safe placeholder. |
| `README.md` | 10 | `ecom_pdb` | This is the current service label, not a requested placeholder. Update only if your deployment differs. |
| `scripts/diagnose_reviews.py` | 110, 111, 148 | `replacement` text in metric names | These are Unicode diagnostic labels, not unfinished placeholders; do not edit. |
| `docs/MY_TODO_BEFORE_DEFENCE.md` | 18 | `TODO` in the search expression | This is the required search pattern, not an unfinished TODO; do not edit. |
| `docs/PRESENTATION_TO_FILL.md` | Slide 1 section | `[YOUR NAME]`, `[STUDENT ID]`, `[GROUP]`, `[GITHUB URL]`, `[PDB NAME]` | Your verified identity, repository URL, and live PDB name. |
| `docs/EMAIL_TO_INSTRUCTOR.md` | Subject/body | named blanks | Your verified identity, repository URL, PDB, and presentation filename. |

The scan also finds the `TODO` search term in the checklist and the word “replacement” in Unicode metric labels; those are intentional matches. The `.pptx` is binary and is not scanned by this command. Run it after edits to confirm current line numbers because they can change. Do not replace credential placeholders in tracked files with real secrets. Keep actual demo passwords in ignored `innovation/.env` only.

## Files you personally complete

- `docs/presentation/GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx`: fill the named slide 1 fields, verify the other slide text, and insert your own screenshots/diagram. Save the completed presentation.
- `README.md`: add your GitHub URL or identity only where the instructor's submission instructions require it; retain password placeholders.
- `docs/pipeline/data_pipeline.png`: redraw/export your own diagram following `HOW_TO_DRAW_PIPELINE.md`.
- `screenshots/phase6/` and `screenshots/phase7/`: add human-captured evidence; do not use fabricated screenshots.
