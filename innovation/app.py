
import streamlit as st

from queries import load_dashboard_data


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
    "Oracle-powered anomaly analysis for historical e-commerce transactions"
)


# ============================================================
# DETECTION ENGINE ACTION
# ============================================================

st.sidebar.header("Detection Controls")

st.sidebar.caption(
    "Run the Oracle PL/SQL detection package against the "
    "available transaction dataset."
)

if st.sidebar.button(
    "▶ Run Anomaly Detection",
    use_container_width=True,
):
    connection = None
    cursor = None

    try:
        with st.spinner("Running all eight anomaly detection rules..."):
            from db_connection import get_db_connection

            connection = get_db_connection()
            cursor = connection.cursor()

            cursor.callproc("ANOMALY_PKG.RUN_ALL_DETECTIONS")

            connection.commit()

        st.sidebar.success("Detection completed and committed.")
        st.rerun()

    except Exception as error:
        rollback_succeeded = False

        if connection:
            try:
                connection.rollback()
                rollback_succeeded = True
            except Exception as rollback_error:
                st.sidebar.exception(rollback_error)

        if rollback_succeeded:
            st.sidebar.error("Detection failed. The transaction was rolled back.")
        else:
            st.sidebar.error(
                "Detection failed; the transaction rollback could not be confirmed."
            )
        st.sidebar.exception(error)

    finally:
        if cursor:
            cursor.close()

        if connection:
            connection.close()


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
    use_container_width=True,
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
            use_container_width=True,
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
            use_container_width=True,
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
        use_container_width=True,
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
            use_container_width=True,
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
            use_container_width=True,
            hide_index=True,
        )
    else:
        st.info("No recent audit records found.")


# ============================================================
# FOOTER
# ============================================================

st.divider()

st.caption(
    "Data source: Historical Olist e-commerce transaction dataset. "
    "Detection results represent analytical findings, not confirmed fraud. "
    "Database: Oracle AI Database 26ai Free."
)
