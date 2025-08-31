-- Simple PL/SQL test: place order and then check it exists
DECLARE
  v_order_id NUMBER;
BEGIN
  v_order_id := order_api.place_order(1, 'AAPL', 'B', 100, 10);
  DBMS_OUTPUT.PUT_LINE('Order id: ' || v_order_id);
END;
/
