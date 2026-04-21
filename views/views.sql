USE warehouse_db;

-- View 1: Inventory status by product and warehouse
-- Business Rule(s): BR 9, BR 10, BR 11, BR 12
CREATE OR REPLACE VIEW vw_InventoryStatus AS
SELECT
    i.InventoryID,
    i.WarehouseID,
    w.WarehouseName,
    i.ProductID,
    p.Name AS ProductName,
    p.Code AS ProductCode,
    i.Quantity AS CurrentQuantity,
    i.ROPLevel AS ReorderPoint,
    CASE
        WHEN i.Quantity <= i.ROPLevel THEN 'Reorder Required'
        ELSE 'Stock OK'
    END AS InventoryStatus,
    GREATEST(i.ROPLevel - i.Quantity, 0) AS UnitsToReorder
FROM INVENTORY i
JOIN PRODUCT p ON p.ProductID = i.ProductID
JOIN WAREHOUSE w ON w.WarehouseID = i.WarehouseID;


-- View 2: Customer order summary
-- One row per customer with order counts, lifetime spend, and last order date.
-- Business Rule(s): BR 15, BR 16, BR 21
CREATE OR REPLACE VIEW vw_OrderSummary AS
SELECT
    c.CustomerID,
    c.BusinessName,
    c.Email,
    c.Phone,
    COUNT(o.OrderID) AS TotalOrders,
    COALESCE(SUM(o.TotalAmount), 0) AS LifetimeSpent,
    MAX(o.OrderDate) AS LastOrderDate
FROM CUSTOMER c
LEFT JOIN ORDERS o ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.BusinessName, c.Email, c.Phone;


-- View 3: Revenue by category
-- Aggregates revenue and units sold by product category; omits cancelled orders.
-- Business Rule(s): BR 17, BR 18, BR 21
CREATE OR REPLACE VIEW vw_RevenueByCategory AS
SELECT
    cat.CategoryID,
    cat.Name AS CategoryName,
    SUM(oi.Quantity * oi.UnitPrice) AS TotalRevenue,
    SUM(oi.Quantity) AS TotalUnitsSold
FROM ORDER_ITEM oi
JOIN ORDERS o ON o.OrderID = oi.OrderID AND o.Status <> 'Cancelled'
JOIN PRODUCT p ON p.ProductID = oi.ProductID
JOIN CATEGORY cat ON cat.CategoryID = p.CategoryID
GROUP BY cat.CategoryID, cat.Name;


-- View 4: Inventory alerts and replenishment hints
-- Lists low-stock rows with category and cheapest supplier pricing for reordering.
-- Business Rule(s): BR 11, BR 12
CREATE OR REPLACE VIEW vw_InventoryAlerts AS
SELECT
    w.WarehouseName,
    w.City AS WarehouseCity,
    p.Name AS ProductName,
    p.Code AS ProductCode,
    cat.Name AS Category,
    i.Quantity AS CurrentStock,
    i.ROPLevel AS ReorderPoint,
    (i.ROPLevel - i.Quantity) AS UnitsShort,
    (
        SELECT s.SupplierName
        FROM PRODUCT_SUPPLIER ps
        JOIN SUPPLIER s ON s.SupplierID = ps.SupplierID
        WHERE ps.ProductID = p.ProductID
        ORDER BY ps.SupplyPrice ASC
        LIMIT 1
    ) AS CheapestSupplier,
    (
        SELECT MIN(ps.SupplyPrice)
        FROM PRODUCT_SUPPLIER ps
        WHERE ps.ProductID = p.ProductID
    ) AS BestSupplyPrice
FROM INVENTORY i
JOIN PRODUCT p ON p.ProductID = i.ProductID
JOIN WAREHOUSE w ON w.WarehouseID = i.WarehouseID
JOIN CATEGORY cat ON cat.CategoryID = p.CategoryID
WHERE i.Quantity <= i.ROPLevel;


-- View 5: Top customers ranked by lifetime value with active order count
-- Business Rule(s): BR 15, BR 17
CREATE OR REPLACE VIEW vw_TopCustomersByLifetimeValue AS
SELECT
    c.CustomerID,
    c.BusinessName,
    fn_CustomerLifetimeValue(c.CustomerID) AS LifetimeValue,
    (
        SELECT COUNT(*)
        FROM ORDERS o
        WHERE o.CustomerID = c.CustomerID
          AND o.Status <> 'Cancelled'
    ) AS ActiveOrders
FROM CUSTOMER c
ORDER BY LifetimeValue DESC
LIMIT 5;


-- View 6: Average delivery days per warehouse
-- Business Rule(s): BR 23, BR 24
CREATE OR REPLACE VIEW vw_AvgDeliveryDaysByWarehouse AS
SELECT
    w.WarehouseName,
    COUNT(s.ShipmentID) AS TotalShipments,
    SUM(CASE WHEN s.Status = 'Delivered' THEN 1 ELSE 0 END) AS DeliveredCount,
    ROUND(
        AVG(
            CASE
                WHEN s.ActualArrivalTime IS NOT NULL
                THEN TIMESTAMPDIFF(HOUR, s.DepartureTime, s.ActualArrivalTime) / 24.0
            END
        ),
        1
    ) AS AvgDeliveryDays
FROM SHIPMENT s
JOIN WAREHOUSE w ON w.WarehouseID = s.WarehouseID
GROUP BY w.WarehouseID, w.WarehouseName;


-- View 7: Payment method breakdown showing success, failure, and refund counts
-- Business Rule(s): BR 30, BR 31, BR 32
CREATE OR REPLACE VIEW vw_PaymentMethodBreakdown AS
SELECT
    p.Method,
    COUNT(*) AS TotalAttempts,
    SUM(CASE WHEN p.Status = 'Completed' THEN 1 ELSE 0 END) AS Successful,
    SUM(CASE WHEN p.Status = 'Failed' THEN 1 ELSE 0 END) AS Failed,
    SUM(CASE WHEN p.Status = 'Refunded' THEN 1 ELSE 0 END) AS Refunded,
    ROUND(SUM(CASE WHEN p.Status = 'Completed' THEN p.Amount ELSE 0 END), 2) AS CompletedRevenue
FROM PAYMENT p
GROUP BY p.Method;