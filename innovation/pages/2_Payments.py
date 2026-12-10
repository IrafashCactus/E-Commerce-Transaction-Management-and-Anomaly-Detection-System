import streamlit as st

from queries import PAYMENTS, load_table


st.set_page_config(page_title="Payments", page_icon="💳", layout="wide")
st.title("💳 Payment Reconciliation")
st.caption("Orders with the largest differences between payments and item totals.")

try:
    payments = load_table(PAYMENTS)
except Exception as error:
    st.error("Unable to load payment records.")
    st.exception(error)
    st.stop()

if payments.empty:
    st.info("No orders with both payment and item records were found.")
else:
    st.dataframe(payments, use_container_width=True, hide_index=True)
