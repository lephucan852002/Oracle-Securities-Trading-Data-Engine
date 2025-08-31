import subprocess
import os

# Danh sách các bước trong pipeline
steps = [
    "fetch_historical.py",
    "gen_intraday_synthetic.py",
    "kafka_producer.py",
    "load_parquet_to_oracle.py"
]

for step in steps:
    print(f"\n=== Running {step} ===")
    try:
        result = subprocess.run(["python", step], capture_output=True, text=True, check=True)
        print(result.stdout)
        if result.stderr:
            print("STDERR:", result.stderr)
    except subprocess.CalledProcessError as e:
        print(f"Error running {step}: {e}")
        print("STDOUT:", e.stdout)
        print("STDERR:", e.stderr)
        break
else:
    print("\n=== All steps completed successfully ===")

