# config.py

KAFKA_BROKER = "kafka:9092"       # địa chỉ Kafka trong docker-compose
KAFKA_TOPIC = "stock-data"        # tên topic để producer gửi dữ liệu

# Danh sách mã chứng khoán ví dụ
SYMBOLS = [
    "AAPL", "GOOGL", "MSFT", "AMZN", "TSLA",
    "ORCL", "NVDA", "META", "INTC", "IBM"
]
