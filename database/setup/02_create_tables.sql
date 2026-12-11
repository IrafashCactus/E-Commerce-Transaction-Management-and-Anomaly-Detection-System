-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- 1. Create Product Categories (Parent table for Products)
CREATE TABLE product_categories (
    category_id VARCHAR2(50) PRIMARY KEY,
    category_name_en VARCHAR2(50) NOT NULL
);

-- 2. Create Geolocation (Independent table)
CREATE TABLE geolocation (
    zip_prefix VARCHAR2(5) PRIMARY KEY,
    lat NUMBER(10,6),
    lng NUMBER(10,6),
    city VARCHAR2(50),
    state CHAR(2)
);

-- 3. Create Customers (Links to Geolocation)
CREATE TABLE customers (
    customer_id VARCHAR2(32) PRIMARY KEY,
    customer_unique_id VARCHAR2(32) NOT NULL,
    zip_prefix VARCHAR2(5),
    city VARCHAR2(50),
    state CHAR(2),
    CONSTRAINT fk_cust_geo FOREIGN KEY (zip_prefix) REFERENCES geolocation(zip_prefix)
);

-- 4. Create Sellers (Links to Geolocation)
CREATE TABLE sellers (
    seller_id VARCHAR2(32) PRIMARY KEY,
    zip_prefix VARCHAR2(5),
    city VARCHAR2(50),
    state CHAR(2),
    CONSTRAINT fk_sell_geo FOREIGN KEY (zip_prefix) REFERENCES geolocation(zip_prefix)
);

-- 5. Create Products (Links to Product Categories)
CREATE TABLE products (
    product_id VARCHAR2(32) PRIMARY KEY,
    category_id VARCHAR2(50),
    name_length NUMBER,
    description_length NUMBER,
    photos_qty NUMBER,
    weight_g NUMBER,
    length_cm NUMBER,
    height_cm NUMBER,
    width_cm NUMBER,
    CONSTRAINT fk_prod_cat FOREIGN KEY (category_id) REFERENCES product_categories(category_id)
);

-- 6. Create Orders (Links to Customers)
CREATE TABLE orders (
    order_id VARCHAR2(32) PRIMARY KEY,
    customer_id VARCHAR2(32) NOT NULL,
    order_status VARCHAR2(20) NOT NULL,
    purchase_ts TIMESTAMP NOT NULL,
    approved_at TIMESTAMP,
    delivered_carrier_date TIMESTAMP,
    delivered_customer_date TIMESTAMP,
    estimated_delivery_date TIMESTAMP,
    CONSTRAINT fk_order_cust FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 7. Create Order Items (Links to Orders, Products, and Sellers)
CREATE TABLE order_items (
    order_id VARCHAR2(32),
    order_item_id NUMBER,
    product_id VARCHAR2(32) NOT NULL,
    seller_id VARCHAR2(32) NOT NULL,
    shipping_limit_date TIMESTAMP NOT NULL,
    price NUMBER(10,2) NOT NULL,
    freight_value NUMBER(10,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_item_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_item_prod FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_item_sell FOREIGN KEY (seller_id) REFERENCES sellers(seller_id)
);

-- 8. Create Payments (Links to Orders)
CREATE TABLE payments (
    order_id VARCHAR2(32),
    payment_sequential NUMBER,
    payment_type VARCHAR2(20) NOT NULL,
    payment_installments NUMBER NOT NULL,
    payment_value NUMBER(10,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_pay_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- 9. Create Reviews (Links to Orders)
CREATE TABLE reviews (
    review_id VARCHAR2(32) PRIMARY KEY,
    order_id VARCHAR2(32) NOT NULL,
    review_score NUMBER(1) NOT NULL,
    comment_title VARCHAR2(255),
    comment_message VARCHAR2(4000),
    creation_date DATE NOT NULL,
    answer_timestamp TIMESTAMP,
    CONSTRAINT fk_rev_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- 10. Create Anomaly Flags (Design Extension - Links to Orders and Sellers)
CREATE TABLE anomaly_flags (
    flag_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id VARCHAR2(32), 
    seller_id VARCHAR2(32), 
    rule_code VARCHAR2(30) NOT NULL,
    severity VARCHAR2(10) NOT NULL,
    status VARCHAR2(20) DEFAULT 'new' NOT NULL,
    detected_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    resolved_at TIMESTAMP,
    previous_order_status VARCHAR2(20),
    details VARCHAR2(500),
    CONSTRAINT fk_flag_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_flag_seller FOREIGN KEY (seller_id) REFERENCES sellers(seller_id)
);

-- 11. Create Audit Log (Design Extension - Independent table)
CREATE TABLE audit_log (
    audit_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name VARCHAR2(30) NOT NULL,
    action VARCHAR2(20) NOT NULL,
    ref_id VARCHAR2(32),
    user_id VARCHAR2(30),
    details VARCHAR2(500),
    action_ts TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);