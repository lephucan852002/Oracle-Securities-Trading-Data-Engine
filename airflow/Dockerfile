FROM apache/airflow:2.5.1

# Cài đặt PostgreSQL client đơn giản
USER root
RUN apt-get update && apt-get install -y libpq-dev && apt-get clean
USER airflow

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt