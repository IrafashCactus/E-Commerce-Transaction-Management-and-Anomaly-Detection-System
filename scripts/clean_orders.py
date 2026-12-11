# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import pandas as pd

print("Loading raw orders data...")
# Load the CSV, keeping everything as strings
df = pd.read_csv("data/raw/olist_orders_dataset.csv", dtype=str)

# List of date columns to clean
date_cols = [
    'order_purchase_timestamp', 
    'order_approved_at', 
    'order_delivered_carrier_date', 
    'order_delivered_customer_date', 
    'order_estimated_delivery_date'
]

# Clean the dates
for col in date_cols:
    # 1. Convert to datetime, setting errors='coerce' will turn blank/bad dates into NaT (null)
    df[col] = pd.to_datetime(df[col], errors='coerce')
    # 2. Format nicely for Oracle, turning NaT into an empty string
    df[col] = df[col].dt.strftime('%Y-%m-%d %H:%M:%S').fillna('')

# Rename to match our staging table
df = df.rename(columns={
    'order_purchase_timestamp': 'purchase_ts',
    'order_approved_at': 'approved_at',
    'order_delivered_carrier_date': 'delivered_carrier_date',
    'order_delivered_customer_date': 'delivered_customer_date',
    'order_estimated_delivery_date': 'estimated_delivery_date'
})

# Save the clean file
df.to_csv("data/raw/olist_orders_dataset_clean.csv", index=False)
print("Saved cleaned file to data/raw/olist_orders_dataset_clean.csv")