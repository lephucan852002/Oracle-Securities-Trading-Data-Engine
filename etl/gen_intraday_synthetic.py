import argparse, os, random
from datetime import datetime, timedelta
import pandas as pd

parser = argparse.ArgumentParser()
parser.add_argument('--symbols', type=int, default=500)
parser.add_argument('--days', type=int, default=7)
parser.add_argument('--ticks_per_day_per_symbol', type=int, default=1000)
parser.add_argument('--outdir', default='/data/intraday')
args = parser.parse_args()

os.makedirs(args.outdir, exist_ok=True)

symbols = [f"SYM{idx:05d}" for idx in range(args.symbols)]
start_date = datetime.utcnow().date() - timedelta(days=args.days)

for d in range(args.days):
    day = start_date + timedelta(days=d)
    for sym in symbols:
        rows = []
        ts = datetime.combine(day, datetime.min.time())
        price = 100.0 + random.uniform(-5,5)
        for i in range(args.ticks_per_day_per_symbol):
            ts = ts + timedelta(milliseconds=random.randint(100,1000))
            price = max(0.01, price + random.uniform(-0.5,0.5))
            qty = random.randint(1,1000)
            side = random.choice(['B','S'])
            rows.append((ts.isoformat(), sym, round(price,4), qty, side))
        df = pd.DataFrame(rows, columns=['ts','ticker','price','qty','side'])
        path = os.path.join(args.outdir, f"{sym}_{day}.parquet")
        df.to_parquet(path)
