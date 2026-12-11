## 3. Data Quality Check (Raw source counts)
*These counts were computed from the raw CSV files using `scripts/data_check.py`; they describe source quality, not the current Oracle table counts. Derived preparation files exist: `olist_orders_dataset_clean.csv` normalizes timestamps, and `olist_geolocation_dataset_clean.csv` aggregates points by ZIP prefix. The original source CSVs remain in `data/raw/`.*

### 3.1 Row Counts
| Table | Rows | Columns |
| :--- | :--- | :--- |
| customers | 99,441 | 5 |
| sellers | 3,095 | 4 |
| products | 32,951 | 9 |
| orders | 99,441 | 8 |
| order_items | 112,650 | 7 |
| payments | 103,886 | 5 |
| reviews | 99,224 | 7 |
| geolocation | 1,000,163 | 5 |
| categories | 71 | 2 |

### 3.2 Missing Values
*   **products:** 610 missing `product_category_name`, 610 missing name/description lengths, 2 missing dimensions.
*   **orders:** 160 missing `order_approved_at`, 1,783 missing `order_delivered_carrier_date`, 2,965 missing `order_delivered_customer_date`.
*   **reviews:** 87,656 missing `review_comment_title`, 58,247 missing `review_comment_message`.

### 3.3 Duplicates
*   **geolocation:** 261,831 duplicate rows (multiple points per zip code).

### 3.4 Critical Anomaly Counts (For Phase 1/2 Defense)
*   **Non-positive payments:** 9 orders (payment_value ≤ 0).
*   **Payment mismatches:** 380 orders (0.38% of 99,440 total orders). 
    *   Breakdown: Credit Card (340), Boleto (29), Voucher (11), Debit Card (10).
*   **Late deliveries:** 7,827 orders delivered after the estimated date.
*   **Missing delivery dates:** 8 orders marked 'delivered' with no delivery timestamp.

### 3.5 Order Statuses (For Exclusions)
*   delivered (96,478), shipped (1,107), canceled (625), unavailable (609), invoiced (314), processing (301), created (5), approved (2).

## 4. Dataset identity

- Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- Licence: CC BY-NC-SA 4.0 as listed on the Kaggle dataset page.
- Raw file size: approximately 137.66 MB.
- Records: 2016-2018.
- Data is used for academic analysis and demonstration only.

## 5. Cleaning and quality results

| Measure | Before cleaning | After cleaning |
|---|---:|---:|
| Orders | 99,441 | 99,441 |
| Order items | 112,650 | 112,650 |
| Payments | 103,886 | 103,886 |
| Reviews | 99,224 | 99,224 |
| Geolocation rows | 1,000,163 | 19,015 |

Issues:

- Missing product category and product dimensions.
- Missing order approval, carrier, and customer delivery timestamps.
- Missing review comments.
- Duplicate geolocation rows.
- Timestamp fields stored as text in raw CSV files.
- Numeric fields require explicit Oracle conversion.
- No existing source rows are modified by the workflow implementation.