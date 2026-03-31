CREATE OR REPLACE VIEW View_CustomerOrderSummary AS
SELECT 
    c.CustomerID,
    c.BusinessName,
    COUNT(o.OrderID) AS TotalOrders,
    COALESCE(SUM(o.TotalAmount), 0.00) AS LifetimeSpent
FROM CUSTOMER c
LEFT JOIN ORDERS o ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.BusinessName;


-- Use the view to select all customers by amount spent. 
-- SELECT * FROM View_CustomerOrderSummary ORDER BY LifetimeSpent DESC;
-- 
