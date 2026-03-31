USE warehouse_db;

-- Function 1: Calculates reorder point threshold
-- Business Rule(s): BR 12
DELIMITER $$

CREATE FUNCTION fn_CalcReorderPoint(
    p_AvgDailyDemand DECIMAL(10,2),
    p_LeadTimeDays INT,
    p_SafetyStock INT
)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_rop INT;

    IF p_AvgDailyDemand IS NULL OR p_AvgDailyDemand < 0 THEN
        SET p_AvgDailyDemand = 0;
    END IF;

    IF p_LeadTimeDays IS NULL OR p_LeadTimeDays < 0 THEN
        SET p_LeadTimeDays = 0;
    END IF;

    IF p_SafetyStock IS NULL OR p_SafetyStock < 0 THEN
        SET p_SafetyStock = 0;
    END IF;

    SET v_rop = CEIL((p_AvgDailyDemand * p_LeadTimeDays) + p_SafetyStock);

    RETURN v_rop;
END$$

DELIMITER ;


-- Operational/analytics support functions (no direct BR mapping)

-- Function 2: Returns total spend for a customer, excluding cancelled orders
-- Primary user(s): Data Analyst, Finance Analyst, Developer
DELIMITER $$

CREATE FUNCTION fn_CustomerLifetimeValue(p_CustomerID INT)
RETURNS DECIMAL(12,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);

    SELECT COALESCE(SUM(o.TotalAmount), 0)
    INTO v_total
    FROM ORDERS o
    WHERE o.CustomerID = p_CustomerID
      AND o.Status <> 'Cancelled';

    RETURN v_total;
END$$

DELIMITER ;

-- Function 3: Returns gross margin percentage between retail price and cheapest supplier cost
-- Primary user(s): Data Analyst, Procurement Analyst, Developer
DELIMITER $$

CREATE FUNCTION fn_ProductGrossMargin(p_ProductID INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_retail DECIMAL(10,2);
    DECLARE v_cost DECIMAL(10,2);
    DECLARE v_margin DECIMAL(5,2);

    SELECT UnitPrice INTO v_retail
    FROM PRODUCT
    WHERE ProductID = p_ProductID;

    SELECT MIN(SupplyPrice) INTO v_cost
    FROM PRODUCT_SUPPLIER
    WHERE ProductID = p_ProductID;

    IF v_retail IS NULL OR v_cost IS NULL OR v_retail = 0 THEN
        SET v_margin = 0.00;
    ELSE
        SET v_margin = ROUND(((v_retail - v_cost) / v_retail) * 100, 2);
    END IF;

    RETURN v_margin;
END$$

DELIMITER ;
