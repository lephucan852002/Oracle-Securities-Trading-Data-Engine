from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.python import PythonOperator
from datetime import datetime, timedelta
import sys
import os

# Thêm path để import modules từ thư mục etl
sys.path.append('/app')

default_args = {
    'owner': 'airflow',
    'depends_on_past': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5)
}

dag = DAG(
    'stocks_etl',
    default_args=default_args,
    description='ETL pipeline for stocks data',
    schedule_interval='@daily',
    start_date=datetime(2023, 1, 1),
    catchup=False
)

# Task 1: Fetch historical data
fetch_task = BashOperator(
    task_id='fetch_historical_data',
    bash_command='cd /app && python fetch_historical.py --start {{ ds }} --end {{ ds }}',
    dag=dag
)

# Task 2: Generate intraday data
gen_intraday_task = BashOperator(
    task_id='generate_intraday_data',
    bash_command='cd /app && python gen_intraday_synthetic.py',
    dag=dag
)

# Task 3: Load data to Oracle
load_task = BashOperator(
    task_id='load_to_oracle',
    bash_command='cd /app && python load_parquet_to_oracle.py',
    dag=dag
)

# Task 4: Send data to Kafka
kafka_task = BashOperator(
    task_id='send_to_kafka',
    bash_command='cd /app && python kafka_producer.py',
    dag=dag
)

# Task 5: Calculate PnL
calc_task = BashOperator(
    task_id='calculate_pnl',
    bash_command='cd /app && python -c "import oracledb; conn=oracledb.connect(\"APP/app_pwd@oracle-db/XEPDB1\"); cur=conn.cursor(); cur.callproc(\"calc_pnl_daily\"); conn.commit(); conn.close()"',
    dag=dag
)

# Set dependencies
fetch_task >> gen_intraday_task >> load_task >> kafka_task >> calc_task