USE warehouse_db;

-- Function 1: Returns total spend for a customer, excluding cancelled orders
DELIMITER $$

CREATE FUNCTION fn_CustomerLifetimeValue(p_CustomerID INT)
RETURNS DECIMAL(12,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);

    SELECT COALESCE(SUM(o.TotalAmount), 0)
    INTO   v_total
    FROM   ORDERS o
    WHERE  o.CustomerID = p_CustomerID
      AND  o.Status <> 'Cancelled';

    RETURN v_total;
END$$

DELIMITER ;


-- Function 2: Returns gross margin percentage between retail price and cheapest supplier cost
DELIMITER $$

CREATE FUNCTION fn_ProductGrossMargin(p_ProductID INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_retail   DECIMAL(10,2);
    DECLARE v_cost     DECIMAL(10,2);
    DECLARE v_margin   DECIMAL(5,2);

    SELECT UnitPrice INTO v_retail
    FROM   PRODUCT
    WHERE  ProductID = p_ProductID;

    SELECT MIN(SupplyPrice) INTO v_cost
    FROM   PRODUCT_SUPPLIER
    WHERE  ProductID = p_ProductID;

    IF v_retail IS NULL OR v_cost IS NULL OR v_retail = 0 THEN
        SET v_margin = 0.00;
    ELSE
        SET v_margin = ROUND(((v_retail - v_cost) / v_retail) * 100, 2);
    END IF;

    RETURN v_margin;
END$$

DELIMITER ;



