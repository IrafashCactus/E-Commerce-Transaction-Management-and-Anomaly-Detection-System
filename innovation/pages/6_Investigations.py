# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import streamlit as st

from queries import INVESTIGATIONS, load_table


st.set_page_config(page_title="Investigations", page_icon="🧭", layout="wide")
st.title("🧭 Investigations")
st.caption(
    "Read-only view of open findings. Status changes must be performed by "
    "the authorized upstream process."
)

try:
    findings = load_table(INVESTIGATIONS)
except Exception as error:
    st.error("Unable to load open investigations.")
    st.exception(error)
    st.stop()

if findings.empty:
    st.info("No open investigations are available.")
else:
    st.metric("Open findings", f"{len(findings):,}")
    st.dataframe(findings, width="stretch", hide_index=True)
