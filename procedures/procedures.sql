USE warehouse_db;

-- Procedure 1: Creates a new single-line order from CustomerID, ProductID, Quantity
-- Business Rule(s): BR 16 (stored procedure for order creation), BR 18, BR 20
DELIMITER $$

CREATE PROCEDURE sp_PlaceOrder(
    IN p_CustomerID INT,
    IN p_ProductID INT,
    IN p_Quantity INT
)
BEGIN
    DECLARE v_OrderID INT;
    DECLARE v_Total DECIMAL(12,2);
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_customer_exists INT DEFAULT 0;
    DECLARE v_product_exists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'sp_PlaceOrder failed - transaction rolled back.';
    END;

    IF p_Quantity IS NULL OR p_Quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantity must be greater than zero.';
    END IF;

    IF p_Quantity < 50 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order must contain at least 50 total units.';
    END IF;

    SELECT COUNT(*) INTO v_customer_exists
    FROM CUSTOMER
    WHERE CustomerID = p_CustomerID;

    IF v_customer_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid CustomerID.';
    END IF;

    SELECT COUNT(*) INTO v_product_exists
    FROM PRODUCT
    WHERE ProductID = p_ProductID;

    IF v_product_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid ProductID.';
    END IF;

    SELECT UnitPrice INTO v_price
    FROM PRODUCT
    WHERE ProductID = p_ProductID;

    START TRANSACTION;

    INSERT INTO ORDERS (CustomerID, OrderDate, Status, TotalAmount)
    VALUES (p_CustomerID, NOW(), 'Pending', 0);
    SET v_OrderID = LAST_INSERT_ID();

    INSERT INTO ORDER_ITEM (OrderID, ProductID, Quantity, UnitPrice)
    VALUES (v_OrderID, p_ProductID, p_Quantity, v_price);

    SET v_Total = p_Quantity * v_price;

    UPDATE ORDERS SET TotalAmount = v_Total WHERE OrderID = v_OrderID;

    COMMIT;

    SELECT v_OrderID AS NewOrderID, v_Total AS OrderTotal;
END$$

DELIMITER ;


-- Procedure 2: Returns a monthly revenue report by category with the top-selling product per category
-- Business Rule(s): ❌ No direct business rule mapping
DELIMITER $$

CREATE PROCEDURE sp_MonthlyRevenueReport(
    IN p_Year  INT,
    IN p_Month INT
)
BEGIN
    SELECT
        cat.Name                                      AS Category,
        SUM(oi.Quantity)                               AS TotalUnitsSold,
        SUM(oi.Quantity * oi.UnitPrice)                AS TotalRevenue,
        (SELECT p2.Name
         FROM ORDER_ITEM oi2
         JOIN ORDERS  o2  ON o2.OrderID   = oi2.OrderID
         JOIN PRODUCT p2  ON p2.ProductID = oi2.ProductID
         WHERE p2.CategoryID = cat.CategoryID
           AND YEAR(o2.OrderDate)  = p_Year
           AND MONTH(o2.OrderDate) = p_Month
           AND o2.Status <> 'Cancelled'
         GROUP BY p2.ProductID, p2.Name
         ORDER BY SUM(oi2.Quantity) DESC
         LIMIT 1)                                      AS TopProduct
    FROM ORDER_ITEM oi
    JOIN ORDERS   o   ON o.OrderID    = oi.OrderID
    JOIN PRODUCT  p   ON p.ProductID  = oi.ProductID
    JOIN CATEGORY cat ON cat.CategoryID = p.CategoryID
    WHERE YEAR(o.OrderDate)  = p_Year
      AND MONTH(o.OrderDate) = p_Month
      AND o.Status <> 'Cancelled'
    GROUP BY cat.CategoryID, cat.Name
    ORDER BY TotalRevenue DESC;
END$$

DELIMITER ;


