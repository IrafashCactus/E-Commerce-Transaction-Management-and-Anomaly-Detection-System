# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

import pandas as pd

print("Loading raw geolocation data...")
df = pd.read_csv("data/raw/olist_geolocation_dataset.csv")

print(f"Original rows: {len(df)}")

# Group by zip code and take the mean (average) of lat/lng
print("Aggregating by zip code...")
df_clean = df.groupby("geolocation_zip_code_prefix").agg({
    "geolocation_lat": "mean",
    "geolocation_lng": "mean",
    "geolocation_city": "first",
    "geolocation_state": "first"
}).reset_index()

# Rename to match our Oracle table columns
df_clean.columns = ["zip_prefix", "lat", "lng", "city", "state"]

print(f"Cleaned rows: {len(df_clean)}")

# Save the cleaned file
df_clean.to_csv("data/raw/olist_geolocation_dataset_clean.csv", index=False)
print("Saved to data/raw/olist_geolocation_dataset_clean.csv")