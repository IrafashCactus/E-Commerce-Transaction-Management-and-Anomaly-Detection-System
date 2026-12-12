# Draw the pipeline diagram yourself

Create this diagram in draw.io (diagrams.net). Use a wide landscape page and arrange eight stages left to right. The repository already has `docs/pipeline/data_pipeline.png`; export your finished redraw to that exact path to replace it after you have checked the result.

## Stages and box text

Use one short title inside each box, then place the bullets beneath it in smaller text.

| # | Box text (4–6 words) | Shape / color | Bullets under the stage |
|---|---|---|---|
| 1 | Olist Order Data Source | Cylinder, blue | Orders and order items; payments and reviews; customers and sellers; CSV source files |
| 2 | Quality Checks and Design | Rounded rectangle, teal | Inspect missing values; check duplicates and keys; define normalized schema; document data dictionary |
| 3 | Oracle Relational Database | Cylinder, navy | Source tables; constraints and indexes; ORDER_OWNER schema; ECOM_PDB service |
| 4 | Clean, Transform, and Load | Rounded rectangle, green | Parse CSV values; normalize date/text; load with SQL scripts; verify row counts |
| 5 | PL/SQL Workflow Logic | Rounded rectangle, purple | WORKFLOW_PKG API; state transition rules; anomaly checks; append-only case history |
| 6 | Security Rules and Audit | Shield or rounded rectangle, orange | Role checks; weekday/holiday triggers; bind variables; allowed/denied audit rows |
| 7 | Streamlit Workflow Dashboard | Rounded rectangle, cyan | CLERK intake; SYSTEM validation; REVIEWER decision; DELIVERY and MANAGER actions |
| 8 | Traceable Delivery Results | Document / rounded rectangle, dark green | Case status; anomaly resolutions; delivery confirmation; manager close-out and evidence |

## Arrow labels

Connect each adjacent box with a single arrow and label it:

1 → 2 `CSV records` · 2 → 3 `validated schema` · 3 → 4 `tables and constraints` · 4 → 5 `loaded orders` · 5 → 6 `workflow actions` · 6 → 7 `checked and audited API` · 7 → 8 `role-based case outcomes`.

Suggested legend: blue/cylinders = data or database; teal/green rounded boxes = preparation; purple = business logic; orange = security; cyan = user interface; dark green = outcomes. Keep text readable and avoid crossing arrows.

## ASCII sketch

```text
 [Olist Order Data] --CSV records--> [Quality Checks & Design]
       --validated schema--> [Oracle Database]
       --tables and constraints--> [Clean / Transform / Load]
       --loaded orders--> [PL/SQL Workflow Logic]
       --workflow actions--> [Security Rules & Audit]
       --checked, audited API--> [Streamlit Dashboard]
       --role-based outcomes--> [Traceable Delivery Results]
```

## Export and caption

In draw.io choose **File → Export as → PNG**. Set **Transparent Background** to off and **Scale** to **2x**. Export/save as `docs/pipeline/data_pipeline.png` (from repository root). Reopen the PNG and check all text is readable before inserting it.

Caption for README and slide 9: “The project pipeline begins with Olist order data, applies data quality checks and relational design, and loads the verified records into Oracle. PL/SQL manages role-controlled order workflows and anomaly checks, while triggers and audit records protect and document actions. The Streamlit dashboard presents each role’s work and produces traceable case, delivery, and close-out results.”
