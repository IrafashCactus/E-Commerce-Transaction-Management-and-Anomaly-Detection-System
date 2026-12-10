import streamlit as st

from queries import AUDIT_LOG, load_table


st.set_page_config(page_title="Audit Log", page_icon="📋", layout="wide")
st.title("📋 Audit Log")
st.caption("Most recent database activity recorded by the application.")

try:
    audit = load_table(AUDIT_LOG)
except Exception as error:
    st.error("Unable to load audit records.")
    st.exception(error)
    st.stop()

st.dataframe(audit, use_container_width=True, hide_index=True)
