CREATE OR REPLACE PACKAGE order_api AS
  FUNCTION place_order(p_account_id NUMBER, p_ticker VARCHAR2, p_side CHAR, p_price NUMBER, p_qty NUMBER)
  RETURN NUMBER;
END order_api;
/

CREATE OR REPLACE PACKAGE BODY order_api AS
  FUNCTION place_order(p_account_id NUMBER, p_ticker VARCHAR2, p_side CHAR, p_price NUMBER, p_qty NUMBER)
  RETURN NUMBER IS
    v_order_id NUMBER;
  BEGIN
    INSERT INTO orders(account_id, ticker, side, price, qty)
    VALUES(p_account_id, p_ticker, p_side, p_price, p_qty)
    RETURNING order_id INTO v_order_id;
    COMMIT;
    RETURN v_order_id;
  EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
  END;
END order_api;
/

CREATE OR REPLACE PACKAGE trade_api AS
  PROCEDURE record_trade(p_buy NUMBER, p_sell NUMBER, p_ticker VARCHAR2, p_price NUMBER, p_qty NUMBER);
END trade_api;
/

CREATE OR REPLACE PACKAGE BODY trade_api AS
  PROCEDURE record_trade(p_buy NUMBER, p_sell NUMBER, p_ticker VARCHAR2, p_price NUMBER, p_qty NUMBER) IS
    v_buyer NUMBER; v_seller NUMBER;
  BEGIN
    INSERT INTO trades(buy_order, sell_order, ticker, price, qty) VALUES(p_buy, p_sell, p_ticker, p_price, p_qty);
    UPDATE orders SET filled_qty = NVL(filled_qty,0) + p_qty,
                     status = CASE WHEN NVL(filled_qty,0) + p_qty >= qty THEN 'FILLED' ELSE 'PARTIAL' END,
                     ts_updated = SYSTIMESTAMP
    WHERE order_id IN (p_buy, p_sell);

    SELECT account_id INTO v_buyer FROM orders WHERE order_id = p_buy;
    SELECT account_id INTO v_seller FROM orders WHERE order_id = p_sell;

    MERGE INTO positions tgt
    USING (SELECT v_buyer buyer FROM dual) src
    ON (tgt.account_id = src.buyer AND tgt.ticker = p_ticker)
    WHEN MATCHED THEN UPDATE SET
      qty = tgt.qty + p_qty,
      avg_price = (NVL(tgt.avg_price,0)*tgt.qty + p_price*p_qty) / (tgt.qty + p_qty)
    WHEN NOT MATCHED THEN INSERT(account_id, ticker, qty, avg_price) VALUES (v_buyer, p_ticker, p_qty, p_price);

    MERGE INTO positions tgt2
    USING (SELECT v_seller seller FROM dual) src2
    ON (tgt2.account_id = src2.seller AND tgt2.ticker = p_ticker)
    WHEN MATCHED THEN UPDATE SET qty = tgt2.qty - p_qty
    WHEN NOT MATCHED THEN INSERT(account_id, ticker, qty) VALUES (v_seller, p_ticker, -p_qty);

    COMMIT;
  EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
  END record_trade;
END trade_api;
/

CREATE OR REPLACE PROCEDURE calc_pnl_daily(p_date DATE) AS
BEGIN
  MERGE INTO pnl_daily d
  USING (
    SELECT p.account_id, p.ticker,
           0 AS realized_pnl,
           (p.qty * (md.close_price - NVL(p.avg_price, md.close_price))) AS unrealized_pnl
    FROM positions p
    JOIN daily_prices md ON md.ticker = p.ticker AND md.trading_date = p_date
  ) s
  ON (d.as_of_date = p_date AND d.account_id = s.account_id AND d.ticker = s.ticker)
  WHEN MATCHED THEN UPDATE SET d.unrealized_pnl = s.unrealized_pnl
  WHEN NOT MATCHED THEN INSERT(as_of_date, account_id, ticker, realized_pnl, unrealized_pnl)
    VALUES(p_date, s.account_id, s.ticker, s.realized_pnl, s.unrealized_pnl);
  COMMIT;
END calc_pnl_daily;
/

CREATE OR REPLACE PACKAGE alert_pkg AS
  PROCEDURE check_daily_drop(pct_threshold NUMBER);
END alert_pkg;
/

CREATE OR REPLACE PACKAGE BODY alert_pkg AS
  PROCEDURE check_daily_drop(pct_threshold NUMBER) IS
  BEGIN
    FOR r IN (SELECT ticker, trading_date, open_price, close_price, ROUND((open_price - close_price)/open_price*100,2) pct_drop FROM daily_prices
              WHERE trading_date = TRUNC(SYSDATE)-1)
    LOOP
      IF r.pct_drop >= pct_threshold THEN
        INSERT INTO alerts(ticker, alert_type, detail) VALUES(r.ticker, 'DAILY_DROP', 'Drop %: '||r.pct_drop||' on '||r.trading_date);
      END IF;
    END LOOP;
    COMMIT;
  END check_daily_drop;
END alert_pkg;
/
