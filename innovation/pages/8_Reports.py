# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import streamlit as st

from queries import REPORT, load_table


st.set_page_config(page_title="Reports", page_icon="📄", layout="wide")
st.title("📄 Anomaly Report")
st.caption("Download the complete finding report for offline review.")

try:
    report = load_table(REPORT)
except Exception as error:
    st.error("Unable to load the report.")
    st.exception(error)
    st.stop()

if report.empty:
    st.info("No findings are available for export.")
    st.stop()

st.metric("Report rows", f"{len(report):,}")
st.dataframe(report, width="stretch", hide_index=True)
st.download_button(
    "Download CSV",
    data=report.to_csv(index=False).encode("utf-8"),
    file_name="ecommerce_anomaly_report.csv",
    mime="text/csv",
)
