import pandas as pd
import oracledb

DB_USER = "irafasha"
DB_PASS = "admin" # 
DB_DSN = "localhost:1521/ecom_pdb"

print("Connecting to Oracle...")
connection = oracledb.connect(user=DB_USER, password=DB_PASS, dsn=DB_DSN)
cursor = connection.cursor()

print("Truncating REVIEWS table...")
cursor.execute("TRUNCATE TABLE reviews")

print("Reading CSV (handling multi-line text)...")
# The `engine='python'` and `on_bad_lines='skip'` handles the quotes and newlines
df = pd.read_csv("data/raw/olist_order_reviews_dataset.csv", engine='python', on_bad_lines='skip')

print(f"Loading {len(df)} rows...")

sql = """
INSERT INTO reviews (
    review_id, order_id, review_score, 
    comment_title, comment_message, 
    creation_date, answer_timestamp
) VALUES (
    :1, :2, :3, :4, :5, 
    TO_TIMESTAMP(:6, 'YYYY-MM-DD HH24:MI:SS'), 
    TO_TIMESTAMP(:7, 'YYYY-MM-DD HH24:MI:SS')
)
"""

count = 0
for index, row in df.iterrows():
    try:
        # Safely handle empty values
        creation_date = str(row['review_creation_date']) if pd.notnull(row['review_creation_date']) else None
        answer_timestamp = str(row['review_answer_timestamp']) if pd.notnull(row['review_answer_timestamp']) else None
        
        # Safely handle empty text/comments
        title = str(row['review_comment_title']) if pd.notnull(row['review_comment_title']) else None
        message = str(row['review_comment_message']) if pd.notnull(row['review_comment_message']) else None
        
        # Safely handle empty score (convert to int or NULL)
        score = int(row['review_score']) if pd.notnull(row['review_score']) else None

        cursor.execute(sql, [
            str(row['review_id']), 
            str(row['order_id']), 
            score,
            title, 
            message, 
            creation_date, 
            answer_timestamp
        ])
        count += 1
        if count % 10000 == 0:
            print(f"Inserted {count} rows...")
    except Exception as e:
        # If a row is truly broken, just skip it and keep going
        continue

connection.commit()
print(f"Successfully inserted {count} rows into REVIEWS!")

cursor.execute("SELECT COUNT(*) FROM reviews")
print(f"Total rows in REVIEWS: {cursor.fetchone()[0]}")

cursor.close()
connection.close()