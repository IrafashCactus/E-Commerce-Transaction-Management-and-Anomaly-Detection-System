FROM python:3.10-slim

WORKDIR /app

# Copy requirements and install them
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Verify streamlit is installed (this will fail the build if it isn't)
RUN python -c "import streamlit"

# Copy the app
COPY . .

# Expose Streamlit port
EXPOSE 8501

# Run the app using python -m
CMD ["python", "-m", "streamlit", "run", "app.py", "--server.port=8501", "--server.address=0.0.0.0"]