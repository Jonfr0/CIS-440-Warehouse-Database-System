USE warehouse_db;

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


