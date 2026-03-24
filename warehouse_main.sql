USE warehouse_db;

-- Indexes: speed up joins and filters on frequently queried columns
CREATE INDEX idx_orders_customer       ON ORDERS (CustomerID);
CREATE INDEX idx_orders_status         ON ORDERS (Status);
CREATE INDEX idx_orders_date           ON ORDERS (OrderDate);
CREATE INDEX idx_order_item_order      ON ORDER_ITEM (OrderID);
CREATE INDEX idx_order_item_product    ON ORDER_ITEM (ProductID);
CREATE INDEX idx_inventory_product     ON INVENTORY (ProductID);
CREATE INDEX idx_inventory_warehouse   ON INVENTORY (WarehouseID);
CREATE INDEX idx_payment_order         ON PAYMENT (OrderID);
CREATE INDEX idx_payment_status        ON PAYMENT (Status);
CREATE INDEX idx_shipment_order        ON SHIPMENT (OrderID);
CREATE INDEX idx_shipment_status       ON SHIPMENT (Status);
CREATE INDEX idx_product_category      ON PRODUCT (CategoryID);


-- View 1: Shows each customer's total orders, lifetime spend, and last order date
CREATE OR REPLACE VIEW View_CustomerOrderSummary AS
SELECT
    c.CustomerID,
    c.BusinessName,
    c.Email,
    c.Phone,
    COUNT(o.OrderID)                  AS TotalOrders,
    COALESCE(SUM(o.TotalAmount), 0)   AS LifetimeSpent,
    MAX(o.OrderDate)                  AS LastOrderDate
FROM CUSTOMER c
LEFT JOIN ORDERS o ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.BusinessName, c.Email, c.Phone;


-- View 2: Shows products at or below reorder point with cheapest supplier info
CREATE OR REPLACE VIEW View_InventoryAlerts AS
SELECT
    w.WarehouseName,
    w.City                                          AS WarehouseCity,
    p.Name                                          AS ProductName,
    p.Code                                          AS ProductCode,
    cat.Name                                        AS Category,
    i.Quantity                                      AS CurrentStock,
    i.ROPLevel                                      AS ReorderPoint,
    (i.ROPLevel - i.Quantity)                       AS UnitsShort,
    (SELECT s.SupplierName
     FROM PRODUCT_SUPPLIER ps
     JOIN SUPPLIER s ON s.SupplierID = ps.SupplierID
     WHERE ps.ProductID = p.ProductID
     ORDER BY ps.SupplyPrice ASC
     LIMIT 1)                                       AS CheapestSupplier,
    (SELECT MIN(ps.SupplyPrice)
     FROM PRODUCT_SUPPLIER ps
     WHERE ps.ProductID = p.ProductID)              AS BestSupplyPrice
FROM INVENTORY i
JOIN PRODUCT   p   ON p.ProductID   = i.ProductID
JOIN WAREHOUSE w   ON w.WarehouseID = i.WarehouseID
JOIN CATEGORY  cat ON cat.CategoryID = p.CategoryID
WHERE i.Quantity <= i.ROPLevel;


-- View 3: Shows monthly revenue broken down by product category
CREATE OR REPLACE VIEW View_RevenueByCategory AS
SELECT
    cat.Name                                        AS Category,
    DATE_FORMAT(o.OrderDate, '%Y-%m')               AS OrderMonth,
    COUNT(DISTINCT o.OrderID)                       AS OrderCount,
    SUM(oi.Quantity)                                AS UnitsSold,
    SUM(oi.Quantity * oi.UnitPrice)                 AS Revenue
FROM ORDER_ITEM oi
JOIN ORDERS   o   ON o.OrderID    = oi.OrderID
JOIN PRODUCT  p   ON p.ProductID  = oi.ProductID
JOIN CATEGORY cat ON cat.CategoryID = p.CategoryID
WHERE o.Status <> 'Cancelled'
GROUP BY cat.Name, DATE_FORMAT(o.OrderDate, '%Y-%m')
ORDER BY OrderMonth, Revenue DESC;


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


-- Procedure 1: Creates a new order from a JSON array of items, inserts line items, and calculates the total
DELIMITER $$

CREATE PROCEDURE sp_PlaceOrder(
    IN p_CustomerID INT,
    IN p_Items      JSON
)
BEGIN
    DECLARE v_OrderID     INT;
    DECLARE v_Total       DECIMAL(12,2) DEFAULT 0;
    DECLARE v_i           INT DEFAULT 0;
    DECLARE v_count       INT;
    DECLARE v_prodID      INT;
    DECLARE v_qty         INT;
    DECLARE v_price       DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'sp_PlaceOrder failed — transaction rolled back.';
    END;

    START TRANSACTION;

    INSERT INTO ORDERS (CustomerID, OrderDate, Status, TotalAmount)
    VALUES (p_CustomerID, NOW(), 'Pending', 0);
    SET v_OrderID = LAST_INSERT_ID();

    SET v_count = JSON_LENGTH(p_Items);

    WHILE v_i < v_count DO
        SET v_prodID = JSON_EXTRACT(p_Items, CONCAT('$[', v_i, '].productId'));
        SET v_qty    = JSON_EXTRACT(p_Items, CONCAT('$[', v_i, '].qty'));

        SELECT UnitPrice INTO v_price
        FROM   PRODUCT
        WHERE  ProductID = v_prodID;

        INSERT INTO ORDER_ITEM (OrderID, ProductID, Quantity, UnitPrice)
        VALUES (v_OrderID, v_prodID, v_qty, v_price);

        SET v_Total = v_Total + (v_qty * v_price);
        SET v_i = v_i + 1;
    END WHILE;

    UPDATE ORDERS SET TotalAmount = v_Total WHERE OrderID = v_OrderID;

    COMMIT;

    SELECT v_OrderID AS NewOrderID, v_Total AS OrderTotal;
END$$

DELIMITER ;


-- Procedure 2: Returns a monthly revenue report by category with the top-selling product per category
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


-- Trigger 1: Deducts inventory from the highest-stock warehouse when an order item is inserted
DELIMITER $$

CREATE TRIGGER trg_AfterOrderItemInsert
AFTER INSERT ON ORDER_ITEM
FOR EACH ROW
BEGIN
    DECLARE v_InvID INT;

    SELECT InventoryID INTO v_InvID
    FROM   INVENTORY
    WHERE  ProductID = NEW.ProductID
    ORDER BY Quantity DESC
    LIMIT 1;

    IF v_InvID IS NOT NULL THEN
        UPDATE INVENTORY
        SET    Quantity = Quantity - NEW.Quantity
        WHERE  InventoryID = v_InvID;
    END IF;
END$$

DELIMITER ;


-- Trigger 2: Updates order status from 'Pending' to 'Processing' when a completed payment is recorded
DELIMITER $$

CREATE TRIGGER trg_AfterPaymentInsert
AFTER INSERT ON PAYMENT
FOR EACH ROW
BEGIN
    IF NEW.Status = 'Completed' THEN
        UPDATE ORDERS
        SET    Status = 'Processing'
        WHERE  OrderID = NEW.OrderID
          AND  Status  = 'Pending';
    END IF;
END$$

DELIMITER ;


-- Roles & Permissions: three access tiers for the database
CREATE ROLE IF NOT EXISTS 'warehouse_readonly';
CREATE ROLE IF NOT EXISTS 'warehouse_operator';
CREATE ROLE IF NOT EXISTS 'warehouse_admin';

GRANT SELECT ON warehouse_db.* TO 'warehouse_readonly';

GRANT SELECT ON warehouse_db.* TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.ORDERS       TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.ORDER_ITEM    TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.PAYMENT       TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.SHIPMENT      TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.SHIPMENT_ITEM TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.INVENTORY     TO 'warehouse_operator';
GRANT EXECUTE ON PROCEDURE warehouse_db.sp_PlaceOrder           TO 'warehouse_operator';
GRANT EXECUTE ON PROCEDURE warehouse_db.sp_MonthlyRevenueReport TO 'warehouse_operator';

GRANT ALL PRIVILEGES ON warehouse_db.* TO 'warehouse_admin';


-- Report 1: Top 5 customers ranked by lifetime value with active order count
SELECT
    c.CustomerID,
    c.BusinessName,
    fn_CustomerLifetimeValue(c.CustomerID) AS LifetimeValue,
    (SELECT COUNT(*) FROM ORDERS o WHERE o.CustomerID = c.CustomerID AND o.Status <> 'Cancelled') AS ActiveOrders
FROM CUSTOMER c
ORDER BY LifetimeValue DESC
LIMIT 5;

-- Report 2: Products with gross margin below 20%
SELECT
    p.ProductID,
    p.Name,
    p.UnitPrice                          AS RetailPrice,
    MIN(ps.SupplyPrice)                  AS LowestCost,
    fn_ProductGrossMargin(p.ProductID)   AS MarginPct
FROM PRODUCT p
JOIN PRODUCT_SUPPLIER ps ON ps.ProductID = p.ProductID
GROUP BY p.ProductID, p.Name, p.UnitPrice
HAVING MarginPct < 20
ORDER BY MarginPct ASC;

-- Report 3: Average delivery days per warehouse
SELECT
    w.WarehouseName,
    COUNT(s.ShipmentID)                                          AS TotalShipments,
    SUM(CASE WHEN s.Status = 'Delivered' THEN 1 ELSE 0 END)     AS DeliveredCount,
    ROUND(AVG(
        CASE WHEN s.ActualArrivalTime IS NOT NULL
             THEN TIMESTAMPDIFF(HOUR, s.DepartureTime, s.ActualArrivalTime) / 24.0
        END
    ), 1)                                                        AS AvgDeliveryDays
FROM SHIPMENT s
JOIN WAREHOUSE w ON w.WarehouseID = s.WarehouseID
GROUP BY w.WarehouseID, w.WarehouseName
ORDER BY AvgDeliveryDays ASC;

-- Report 4: Payment method breakdown showing success, failure, and refund counts
SELECT
    p.Method,
    COUNT(*)                                                  AS TotalAttempts,
    SUM(CASE WHEN p.Status = 'Completed' THEN 1 ELSE 0 END)  AS Successful,
    SUM(CASE WHEN p.Status = 'Failed'    THEN 1 ELSE 0 END)  AS Failed,
    SUM(CASE WHEN p.Status = 'Refunded'  THEN 1 ELSE 0 END)  AS Refunded,
    ROUND(SUM(CASE WHEN p.Status = 'Completed' THEN p.Amount ELSE 0 END), 2) AS CompletedRevenue
FROM PAYMENT p
GROUP BY p.Method
ORDER BY CompletedRevenue DESC;
