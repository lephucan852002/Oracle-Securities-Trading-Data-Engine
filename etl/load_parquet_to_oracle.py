import oracledb, glob, pandas as pd, os

# Get connection string from environment
conn_str = os.getenv('ORACLE_CONNECTION_STRING', 'APP/app_pwd@oracle-db/XEPDB1')
conn = oracledb.connect(conn_str)
cur = conn.cursor()

for pf in glob.glob('/data/historical/*.parquet'):
    df = pd.read_parquet(pf)
    # normalize column names
    if 'Date' in df.columns:
        df['trading_date'] = pd.to_datetime(df['Date']).dt.date
    else:
        continue
        
    binds = []
    for _, r in df.iterrows():
        binds.append((
            r['Ticker'], 
            r['trading_date'].strftime('%Y-%m-%d'), 
            float(r['Open']), 
            float(r['High']), 
            float(r['Low']), 
            float(r['Close']), 
            float(r.get('Adj Close', r['Close'])), 
            int(r.get('Volume', 0))
        ))
    
    sql = """
    INSERT INTO daily_prices(ticker, trading_date, open_price, high_price, low_price, close_price, adj_close, volume) 
    VALUES (:1, TO_DATE(:2,'YYYY-MM-DD'), :3, :4, :5, :6, :7, :8)
    """
    cur.executemany(sql, binds)
    conn.commit()
    print(f"Loaded {len(binds)} records from {pf}")

cur.close()
conn.close()