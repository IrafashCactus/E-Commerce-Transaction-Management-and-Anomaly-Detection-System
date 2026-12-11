# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System


import importlib

import streamlit as st

from queries import load_dashboard_data

st_autorefresh = importlib.import_module("streamlit_autorefresh").st_autorefresh


# ============================================================
# PAGE CONFIGURATION
# ============================================================

st.set_page_config(
    page_title="E-Commerce Anomaly Management",
    page_icon="🛒",
    layout="wide",
)

st.title("🛒 E-Commerce Transaction Management")
st.caption(
    "Read-only live monitoring of Oracle e-commerce transaction anomalies"
)

refresh_seconds = 30
st_autorefresh(interval=refresh_seconds * 1000, key="live-dashboard-refresh")
st.sidebar.header("Live Monitoring")
st.sidebar.caption(
    "The dashboard refreshes every 30 seconds and uses a read-only database "
    "session. It never inserts, updates, deletes, or runs detection."
)


# ============================================================
# LOAD DASHBOARD
# ============================================================

try:
    with st.spinner("Loading data from Oracle Database..."):
        dashboard = load_dashboard_data()

except Exception as error:
    st.error("Unable to load dashboard data from Oracle Database.")
    st.exception(error)
    st.stop()


# ============================================================
# RULE DEFINITIONS
# ============================================================

RULE_LABELS = {
    "ANOM_PAY_MISMATCH": "Payment Mismatch",
    "ANOM_LATE_SHIPMENT": "Late Shipment",
    "ANOM_LATE_DELIVERY": "Late Delivery",
    "ANOM_MISSING_DELIVERY": "Missing Delivery",
    "ANOM_DUPLICATE_REVIEW": "Duplicate Review",
    "ANOM_MISSING_CATEGORY": "Missing Category",
    "ANOM_FREIGHT_OUTLIER": "Freight Outlier",
    "ANOM_SELLER_RISK": "Seller Risk",
}

RULE_ORDER = list(RULE_LABELS.keys())


# ============================================================
# MAIN KPI SECTION
# ============================================================

st.subheader("📊 System Overview")

overview = dashboard["overview"].iloc[0]
audit_total = int(dashboard["audit_total"].iloc[0]["TOTAL_ENTRIES"])
live_status = dashboard["live_status"].iloc[0]

col1, col2, col3, col4 = st.columns(4)

col1.metric(
    "Total Anomaly Flags",
    f"{int(overview['TOTAL_FLAGS']):,}"
)

col2.metric(
    "Affected Orders",
    f"{int(overview['AFFECTED_ORDERS']):,}"
)

col3.metric(
    "Affected Sellers",
    f"{int(overview['AFFECTED_SELLERS']):,}"
)

col4.metric(
    "Audit Entries",
    f"{audit_total:,}"
)

st.caption(
    "Last anomaly: "
    f"{live_status['LAST_ANOMALY_AT'] or 'No findings'} | "
    "Last audit: "
    f"{live_status['LAST_AUDIT_AT'] or 'No audit entries'} | "
    f"Observed: {live_status['OBSERVED_AT']}"
)

st.divider()


# ============================================================
# ANOMALY RULES
# ============================================================

st.subheader("🔍 Detection Rule Performance")

rules = dashboard["rules"].copy()

rule_totals = (
    rules.groupby("RULE_CODE")["TOTAL_FLAGS"]
    .sum()
    .reindex(RULE_ORDER, fill_value=0)
    .rename_axis("RULE_CODE")
    .reset_index()
)

rule_totals["RULE"] = rule_totals["RULE_CODE"].map(RULE_LABELS)

rule_totals = rule_totals[
    ["RULE", "RULE_CODE", "TOTAL_FLAGS"]
]

st.dataframe(
    rule_totals,
    width="stretch",
    hide_index=True,
)

chart_data = rule_totals.set_index("RULE")["TOTAL_FLAGS"]

st.bar_chart(chart_data, horizontal=True)


# ============================================================
# SEVERITY AND INVESTIGATION STATUS
# ============================================================

st.divider()
st.subheader("🚦 Severity and Investigation Status")

left, right = st.columns(2)

with left:
    st.markdown("**Severity Distribution**")

    severity = dashboard["severity"]

    if not severity.empty:
        st.bar_chart(
            severity.set_index("SEVERITY")["TOTAL_FLAGS"]
        )
        st.dataframe(
            severity,
            width="stretch",
            hide_index=True,
        )
    else:
        st.info("No severity records found.")

with right:
    st.markdown("**Investigation Status**")

    statuses = dashboard["statuses"]

    if not statuses.empty:
        st.bar_chart(
            statuses.set_index("STATUS")["TOTAL_FLAGS"]
        )
        st.dataframe(
            statuses,
            width="stretch",
            hide_index=True,
        )
    else:
        st.info("No investigation records found.")


# ============================================================
# RECENT ANOMALIES
# ============================================================

st.divider()
st.subheader("🚨 Recent Anomaly Findings")

recent_flags = dashboard["recent_flags"].copy()

if not recent_flags.empty:
    recent_flags["RULE_NAME"] = (
        recent_flags["RULE_CODE"].map(RULE_LABELS)
        .fillna(recent_flags["RULE_CODE"])
    )

    st.dataframe(
        recent_flags[
            [
                "FLAG_ID",
                "ORDER_ID",
                "SELLER_ID",
                "RULE_NAME",
                "SEVERITY",
                "STATUS",
                "DETECTED_AT",
                "DETAILS",
            ]
        ],
        width="stretch",
        hide_index=True,
        column_config={
            "DETAILS": st.column_config.TextColumn(
                "Evidence / Explanation",
                width="large",
            ),
            "ORDER_ID": st.column_config.TextColumn(
                "Order ID",
                width="medium",
            ),
            "SELLER_ID": st.column_config.TextColumn(
                "Seller ID",
                width="medium",
            ),
        },
    )

else:
    st.info("No anomaly findings are currently available.")


# ============================================================
# AUDIT TRAIL
# ============================================================

st.divider()
st.subheader("📋 Audit Trail")

audit_left, audit_right = st.columns(2)

with audit_left:
    st.markdown("**Audit Activity Summary**")

    audit_summary = dashboard["audit_summary"]

    if not audit_summary.empty:
        st.dataframe(
            audit_summary,
            width="stretch",
            hide_index=True,
        )
    else:
        st.info("No audit activity found.")

with audit_right:
    st.markdown("**Latest Audit Records**")

    recent_audit = dashboard["recent_audit"]

    if not recent_audit.empty:
        st.dataframe(
            recent_audit,
            width="stretch",
            hide_index=True,
        )
    else:
        st.info("No recent audit records found.")


# ============================================================
# FOOTER
# ============================================================

st.divider()

st.caption(
    "Data source: Oracle transaction and anomaly tables. "
    "The dashboard is read-only; upstream systems are responsible for "
    "transaction ingestion and anomaly generation. "
    "Database: Oracle AI Database 26ai Free."
)
