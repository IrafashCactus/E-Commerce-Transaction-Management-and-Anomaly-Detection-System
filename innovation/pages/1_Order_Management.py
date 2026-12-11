# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import streamlit as st

from queries import ORDERS, load_table


st.set_page_config(page_title="Order Management", page_icon="📦", layout="wide")
st.title("📦 Order Management")
st.caption("Most recent historical orders and their delivery milestones.")

try:
    orders = load_table(ORDERS)
except Exception as error:
    st.error("Unable to load order records.")
    st.exception(error)
    st.stop()

st.metric("Orders displayed", f"{len(orders):,}")
st.dataframe(orders, width="stretch", hide_index=True)
