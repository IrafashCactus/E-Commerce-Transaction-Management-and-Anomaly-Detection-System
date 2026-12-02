import streamlit as st
import pandas as pd
import oracledb
import os

# --- DATABASE CONFIGURATION ---
DB_USER = os.getenv("DB_USER", "irafasha")
DB_PASS = os.getenv("DB_PASS", "admin") # Fallback to admin if no env var
DB_DSN  = os.getenv("DB_DSN", "host.docker.internal:1521/ecom_pdb")

def get_db_connection():
    return oracledb.connect(user=DB_USER, password=DB_PASS, dsn=DB_DSN)

# --- PAGE CONFIG ---
st.set_page_config(page_title="E-Commerce Anomaly Dashboard", layout="wide")
st.title("🛒 E-Commerce Transaction & Anomaly Dashboard")
st.markdown("Connected live to Oracle PDB (`ecom_pdb`)")

# --- SIDEBAR ACTIONS ---
st.sidebar.header("Actions")
if st.sidebar.button("Run Anomaly Detection Now"):
    with st.spinner("Running anomaly_pkg.run_all_detections..."):
        try:
            conn = get_db_connection()
            cursor = conn.cursor()
            cursor.callproc("anomaly_pkg.run_all_detections")
            conn.commit()
            st.sidebar.success("Detection complete! Refreshing data...")
        except Exception as e:
            st.sidebar.error(f"Error: {e}")
        finally:
            if 'cursor' in locals(): cursor.close()
            if 'conn' in locals(): conn.close()

# --- FETCH DATA ---
try:
    conn = get_db_connection()
    
    # 1. Fetch KPIs
    df_kpi = pd.read_sql("SELECT rule_code, COUNT(*) as total FROM anomaly_flags GROUP BY rule_code", conn)
    df_audit = pd.read_sql("SELECT COUNT(*) as count FROM audit_log", conn)
    
    # 2. Fetch recent anomalies
    df_recent = pd.read_sql("""
        SELECT flag_id, order_id, rule_code, severity, status, detected_at 
        FROM anomaly_flags 
        ORDER BY detected_at DESC 
        FETCH FIRST 20 ROWS ONLY
    """, conn)
    
    conn.close()

    # --- DISPLAY KPIs ---
    st.subheader("📊 Anomaly Overview")
    col1, col2, col3, col4 = st.columns(4)
    
    total_flags = df_kpi['TOTAL'].sum() if not df_kpi.empty else 0
    col1.metric("Total Anomalies", total_flags)
    col2.metric("Audit Log Entries", df_audit['COUNT'].iloc[0] if not df_audit.empty else 0)
    
    if not df_kpi.empty:
        col3.metric("Late Deliveries", df_kpi[df_kpi['RULE_CODE'] == 'ANOM_LATE_DELIVERY']['TOTAL'].sum())
        col4.metric("Payment Mismatches", df_kpi[df_kpi['RULE_CODE'] == 'ANOM_PAY_MISMATCH']['TOTAL'].sum())
    else:
        col3.metric("Late Deliveries", 0)
        col4.metric("Payment Mismatches", 0)

    # --- DISPLAY RECENT ANOMALIES ---
    st.subheader("🚨 Recent Anomalies (Top 20)")
    if not df_recent.empty:
        st.dataframe(df_recent, use_container_width=True)
    else:
        st.info("No anomalies found. Run the detection engine from the sidebar.")

except Exception as e:
    st.error(f"Failed to connect to Oracle Database: {e}")