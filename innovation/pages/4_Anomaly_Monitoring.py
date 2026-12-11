# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import streamlit as st

from queries import ANOMALY_DETAILS, load_table


st.set_page_config(page_title="Anomaly Monitoring", page_icon="🔍", layout="wide")
st.title("🔍 Anomaly Monitoring")
st.caption("Detailed anomaly findings with rule, severity, status, and evidence.")

try:
    findings = load_table(ANOMALY_DETAILS)
except Exception as error:
    st.error("Unable to load anomaly findings.")
    st.exception(error)
    st.stop()

if findings.empty:
    st.info("No anomaly findings are available.")
else:
    st.dataframe(findings, width="stretch", hide_index=True)
