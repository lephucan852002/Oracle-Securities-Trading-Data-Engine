from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import oracledb
import os
from prometheus_client import make_asgi_app, Counter, Histogram
import time

app = FastAPI(title='Oracle Securities API')

# Thêm metrics Prometheus
metrics_app = make_asgi_app()
app.mount("/metrics", metrics_app)

# Định nghĩa metrics
REQUEST_COUNT = Counter('http_requests_total', 'Total HTTP Requests', ['method', 'endpoint', 'status'])
REQUEST_LATENCY = Histogram('http_request_duration_seconds', 'HTTP request latency', ['method', 'endpoint'])
ORDERS_CREATED = Counter('orders_total', 'Total orders created', ['status'])

def get_conn():
    conn_str = os.getenv('ORACLE_CONNECTION_STRING', 'APP/app_pwd@oracle-db/XEPDB1')
    return oracledb.connect(conn_str)

class OrderIn(BaseModel):
    account_id: int
    ticker: str
    side: str
    price: float
    qty: int

@app.middleware("http")
async def monitor_requests(request, call_next):
    start_time = time.time()
    response = await call_next(request)
    latency = time.time() - start_time
    
    REQUEST_COUNT.labels(
        method=request.method,
        endpoint=request.url.path,
        status=response.status_code
    ).inc()
    
    REQUEST_LATENCY.labels(
        method=request.method,
        endpoint=request.url.path
    ).observe(latency)
    
    return response

@app.post('/order')
def submit_order(o: OrderIn):
    conn = get_conn()
    cur = conn.cursor()
    try:
        out = cur.callfunc('order_api.place_order', int, [o.account_id, o.ticker, o.side, o.price, o.qty])
        conn.commit()
        
        # Update metrics
        ORDERS_CREATED.labels(status='NEW').inc()
        
        return {'order_id': out}
    except Exception as e:
        conn.rollback()
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        cur.close()
        conn.close()

@app.get('/positions/{account_id}')
def get_positions(account_id: int):
    conn = get_conn()
    cur = conn.cursor()
    try:
        cur.execute('SELECT ticker, qty, avg_price FROM positions WHERE account_id = :1', [account_id])
        rows = [dict(zip(['ticker','qty','avg_price'], r)) for r in cur]
        return rows
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        cur.close()
        conn.close()

@app.get('/health')
def health_check():
    return {'status': 'healthy'}

@app.get('/prices/{ticker}')
def get_prices(ticker: str, limit: int = 10):
    conn = get_conn()
    cur = conn.cursor()
    try:
        cur.execute('''
            SELECT trading_date, open_price, high_price, low_price, close_price, volume 
            FROM daily_prices 
            WHERE ticker = :1 
            ORDER BY trading_date DESC 
            FETCH FIRST :2 ROWS ONLY
        ''', [ticker, limit])
        
        rows = [dict(zip([
            'trading_date', 'open_price', 'high_price', 'low_price', 
            'close_price', 'volume'
        ], r)) for r in cur]
        
        return rows
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        cur.close()
        conn.close()