import pandas as pd

# Load the orders CSV
df = pd.read_csv("data/raw/olist_orders_dataset.csv")

# Convert the date columns to Oracle's default format (DD-MON-YY HH24:MI:SS)
date_columns = [
    "order_purchase_timestamp", 
    "order_approved_at", 
    "order_delivered_carrier_date", 
    "order_delivered_customer_date", 
    "order_estimated_delivery_date"
]

for col in date_columns:
    # Convert to datetime, then to string in Oracle default format
    df[col] = pd.to_datetime(df[col], errors='coerce').dt.strftime('%d-%b-%y %H:%M:%S')

# Save the cleaned file
df.to_csv("data/raw/olist_orders_dataset_clean.csv", index=False)
print("Orders cleaned. Saved as olist_orders_dataset_clean.csv")