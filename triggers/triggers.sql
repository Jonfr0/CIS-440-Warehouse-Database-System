
USE warehouse_db;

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



