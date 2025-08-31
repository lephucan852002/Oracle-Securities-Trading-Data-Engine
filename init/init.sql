-- Tạo user và cấp quyền
ALTER SESSION SET CONTAINER = XEPDB1;
CREATE USER APP IDENTIFIED BY app_pwd QUOTA UNLIMITED ON USERS;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER TO APP;

-- Kết nối với user APP
CONNECT APP/app_pwd@localhost/XEPDB1

-- Tạo bảng daily_prices
CREATE TABLE daily_prices (
    ticker VARCHAR2(20),
    trading_date DATE,
    open_price NUMBER,
    high_price NUMBER,
    low_price NUMBER,
    close_price NUMBER,
    adj_close NUMBER,
    volume NUMBER,
    CONSTRAINT daily_prices_pk PRIMARY KEY (ticker, trading_date)
);

-- Tạo bảng accounts
CREATE TABLE accounts (
    account_id NUMBER PRIMARY KEY,
    cust_name VARCHAR2(100)
);

-- Tạo bảng positions
CREATE TABLE positions (
    account_id NUMBER,
    ticker VARCHAR2(20),
    qty NUMBER,
    avg_price NUMBER,
    CONSTRAINT positions_pk PRIMARY KEY (account_id, ticker),
    CONSTRAINT fk_account FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

-- Tạo bảng orders
CREATE TABLE orders (
    order_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id NUMBER,
    ticker VARCHAR2(20),
    side VARCHAR2(4),
    price NUMBER,
    qty NUMBER,
    status VARCHAR2(20) DEFAULT 'NEW',
    order_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_orders_account FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

-- Tạo bảng trades
CREATE TABLE trades (
    trade_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    buy_order_id NUMBER,
    sell_order_id NUMBER,
    ticker VARCHAR2(20),
    price NUMBER,
    qty NUMBER,
    trade_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tạo package order_api
CREATE OR REPLACE PACKAGE order_api AS
    FUNCTION place_order(
        p_account_id IN NUMBER,
        p_ticker IN VARCHAR2,
        p_side IN VARCHAR2,
        p_price IN NUMBER,
        p_qty IN NUMBER
    ) RETURN NUMBER;
    
    PROCEDURE update_order_status(
        p_order_id IN NUMBER,
        p_status IN VARCHAR2
    );
END order_api;
/

CREATE OR REPLACE PACKAGE BODY order_api AS
    FUNCTION place_order(
        p_account_id IN NUMBER,
        p_ticker IN VARCHAR2,
        p_side IN VARCHAR2,
        p_price IN NUMBER,
        p_qty IN NUMBER
    ) RETURN NUMBER
    IS
        v_order_id NUMBER;
    BEGIN
        INSERT INTO orders (account_id, ticker, side, price, qty)
        VALUES (p_account_id, p_ticker, p_side, p_price, p_qty)
        RETURNING order_id INTO v_order_id;
        
        RETURN v_order_id;
    END place_order;
    
    PROCEDURE update_order_status(
        p_order_id IN NUMBER,
        p_status IN VARCHAR2
    ) IS
    BEGIN
        UPDATE orders SET status = p_status WHERE order_id = p_order_id;
        COMMIT;
    END update_order_status;
END order_api;
/

-- Tạo package trade_api
CREATE OR REPLACE PACKAGE trade_api AS
    PROCEDURE record_trade(
        p_buy_order_id IN NUMBER,
        p_sell_order_id IN NUMBER,
        p_ticker IN VARCHAR2,
        p_price IN NUMBER,
        p_qty IN NUMBER
    );
    
    PROCEDURE update_positions(
        p_account_id IN NUMBER,
        p_ticker IN VARCHAR2,
        p_qty IN NUMBER,
        p_price IN NUMBER
    );
END trade_api;
/

CREATE OR REPLACE PACKAGE BODY trade_api AS
    PROCEDURE record_trade(
        p_buy_order_id IN NUMBER,
        p_sell_order_id IN NUMBER,
        p_ticker IN VARCHAR2,
        p_price IN NUMBER,
        p_qty IN NUMBER
    )
    IS
    BEGIN
        -- Ghi nhận giao dịch
        INSERT INTO trades (buy_order_id, sell_order_id, ticker, price, qty)
        VALUES (p_buy_order_id, p_sell_order_id, p_ticker, p_price, p_qty);
        
        -- Cập nhật trạng thái orders
        order_api.update_order_status(p_buy_order_id, 'FILLED');
        order_api.update_order_status(p_sell_order_id, 'FILLED');
        
        COMMIT;
    END record_trade;
    
    PROCEDURE update_positions(
        p_account_id IN NUMBER,
        p_ticker IN VARCHAR2,
        p_qty IN NUMBER,
        p_price IN NUMBER
    ) IS
        v_current_qty NUMBER;
        v_current_avg_price NUMBER;
    BEGIN
        -- Kiểm tra xem position đã tồn tại chưa
        SELECT qty, avg_price INTO v_current_qty, v_current_avg_price
        FROM positions
        WHERE account_id = p_account_id AND ticker = p_ticker;
        
        -- Cập nhật position
        IF v_current_qty + p_qty = 0 THEN
            -- Xóa position nếu số lượng bằng 0
            DELETE FROM positions WHERE account_id = p_account_id AND ticker = p_ticker;
        ELSE
            -- Tính giá trung bình mới
            v_current_avg_price := (v_current_qty * v_current_avg_price + p_qty * p_price) / (v_current_qty + p_qty);
            
            UPDATE positions 
            SET qty = v_current_qty + p_qty,
                avg_price = v_current_avg_price
            WHERE account_id = p_account_id AND ticker = p_ticker;
            
            IF SQL%NOTFOUND THEN
                INSERT INTO positions (account_id, ticker, qty, avg_price)
                VALUES (p_account_id, p_ticker, p_qty, p_price);
            END IF;
        END IF;
        
        COMMIT;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            -- Tạo position mới
            INSERT INTO positions (account_id, ticker, qty, avg_price)
            VALUES (p_account_id, p_ticker, p_qty, p_price);
            COMMIT;
    END update_positions;
END trade_api;
/

-- Tạo procedure tính PnL hàng ngày
CREATE OR REPLACE PROCEDURE calc_pnl_daily(p_date IN DATE) IS
BEGIN
    -- Ở đây có thể thêm logic tính PnL phức tạp
    DBMS_OUTPUT.PUT_LINE('Calculating PnL for date: ' || TO_CHAR(p_date, 'YYYY-MM-DD'));
END calc_pnl_daily;
/

-- Chèn dữ liệu mẫu vào accounts
INSERT INTO accounts (account_id, cust_name) VALUES (1, 'Test Account 1');
INSERT INTO accounts (account_id, cust_name) VALUES (2, 'Test Account 2');
INSERT INTO accounts (account_id, cust_name) VALUES (3, 'Test Account 3');

COMMIT;

-- Tạo index để tối ưu hiệu năng
CREATE INDEX idx_daily_prices_ticker ON daily_prices(ticker);
CREATE INDEX idx_daily_prices_date ON daily_prices(trading_date);
CREATE INDEX idx_orders_status ON orders(status);

COMMIT;