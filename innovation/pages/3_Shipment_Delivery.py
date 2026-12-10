import streamlit as st

from queries import SHIPMENT_DELIVERY, load_table


st.set_page_config(
    page_title="Shipment and Delivery",
    page_icon="🚚",
    layout="wide",
)
st.title("🚚 Shipment and Delivery")
st.caption("Recent carrier and customer delivery milestones.")

try:
    delivery = load_table(SHIPMENT_DELIVERY)
except Exception as error:
    st.error("Unable to load shipment and delivery records.")
    st.exception(error)
    st.stop()

st.dataframe(delivery, use_container_width=True, hide_index=True)
