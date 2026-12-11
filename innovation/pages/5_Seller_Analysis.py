# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import streamlit as st

from queries import SELLER_ANALYSIS, load_table


st.set_page_config(page_title="Seller Analysis", page_icon="🏪", layout="wide")
st.title("🏪 Seller Analysis")
st.caption("Seller late-shipment rates for eligible historical order/seller pairs.")

try:
    sellers = load_table(SELLER_ANALYSIS)
except Exception as error:
    st.error("Unable to load seller analysis.")
    st.exception(error)
    st.stop()

if sellers.empty:
    st.info("No eligible seller delivery records were found.")
else:
    st.bar_chart(sellers.set_index("SELLER_ID")["LATE_RATE"])
    st.dataframe(sellers, width="stretch", hide_index=True)
