USE warehouse_db;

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


