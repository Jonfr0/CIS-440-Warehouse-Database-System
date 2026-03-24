USE warehouse_db;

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
