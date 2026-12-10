import streamlit as st

from db_connection import get_db_connection
from queries import INVESTIGATIONS, load_table


st.set_page_config(page_title="Investigations", page_icon="🧭", layout="wide")
st.title("🧭 Investigations")
st.caption("Review open findings and update their investigation status.")

try:
    findings = load_table(INVESTIGATIONS)
except Exception as error:
    st.error("Unable to load open investigations.")
    st.exception(error)
    st.stop()

if findings.empty:
    st.info("No open investigations are available.")
    st.stop()

st.dataframe(findings, use_container_width=True, hide_index=True)

st.subheader("Update investigation")
flag_id = st.selectbox(
    "Finding",
    findings["FLAG_ID"].tolist(),
    format_func=lambda value: (
        f"{value} — "
        f"{findings.loc[findings['FLAG_ID'] == value, 'RULE_CODE'].iloc[0]}"
    ),
)
status = st.selectbox(
    "Status",
    ["investigating", "resolved", "closed", "new"],
)
details = st.text_area(
    "Investigation note",
    placeholder="Optional note to append to the finding.",
)

if st.button("Update status", type="primary"):
    connection = None
    cursor = None
    try:
        connection = get_db_connection()
        cursor = connection.cursor()
        cursor.callproc(
            "ANOMALY_PKG.UPDATE_ANOMALY_STATUS",
            [int(flag_id), status, details or None],
        )
        connection.commit()
        st.success("Investigation status updated.")
        st.rerun()
    except Exception as error:
        if connection is not None:
            connection.rollback()
        st.error("Unable to update the investigation.")
        st.exception(error)
    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None:
            connection.close()
