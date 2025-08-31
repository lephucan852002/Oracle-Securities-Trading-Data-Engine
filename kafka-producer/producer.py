from kafka import KafkaProducer
import json
import time
import random
from config import KAFKA_BROKER, KAFKA_TOPIC, SYMBOLS

producer = KafkaProducer(
    bootstrap_servers=KAFKA_BROKER,
    value_serializer=lambda v: json.dumps(v).encode("utf-8")
)

print("🚀 Kafka Producer started. Sending stock data...")

while True:
    symbol = random.choice(SYMBOLS)
    price = round(random.uniform(100, 500), 2)
    data = {"symbol": symbol, "price": price, "timestamp": time.time()}
    
    producer.send(KAFKA_TOPIC, data)
    print(f"Sent: {data}")
    
    time.sleep(2)  # gửi mỗi 2 giây
