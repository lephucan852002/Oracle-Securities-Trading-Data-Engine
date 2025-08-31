import yfinance as yf
import pandas as pd
import argparse, os

parser = argparse.ArgumentParser()
parser.add_argument("--tickers", default="/data/seeds/symbols_sp500.txt")
parser.add_argument('--start', default='2015-01-01')
parser.add_argument('--end', default=None)
parser.add_argument('--batch', type=int, default=50)
args = parser.parse_args()

with open(args.tickers) as f:
    tickers = [l.strip() for l in f if l.strip()]

outdir = '/data/historical'
os.makedirs(outdir, exist_ok=True)

for i in range(0, len(tickers), args.batch):
    batch = tickers[i:i+args.batch]
    print('Fetching batch', i, '->', i+len(batch))
    data = yf.download(batch, start=args.start, end=args.end, group_by='ticker', auto_adjust=False, threads=True)
    for t in batch:
        try:
            if t in data:
                dft = data[t].reset_index()
            else:
                dft = data.reset_index()
            if dft.empty:
                continue
            dft['Ticker'] = t
            path = os.path.join(outdir, f"{t}.parquet")
            dft.to_parquet(path)
            print('Saved', path)
        except Exception as e:
            print('Error', t, e)
