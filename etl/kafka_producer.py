from kafka import KafkaProducer
import json, glob
from fastparquet import ParquetFile

producer = KafkaProducer(bootstrap_servers='kafka:9092', value_serializer=lambda v: json.dumps(v).encode('utf-8'))

for pf in glob.glob('/data/intraday/*.parquet'):
    pfobj = ParquetFile(pf)
    df = pfobj.to_pandas()
    for _, r in df.iterrows():
        msg = {
            'ts': r['ts'],
            'ticker': r['ticker'],
            'price': float(r['price']),
            'qty': int(r['qty']),
            'side': r['side']
        }
        producer.send('intraday_ticks', msg)
producer.flush()
