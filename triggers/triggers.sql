
USE warehouse_db;

-- Trigger 1: Recalculates order total when an order item is inserted
-- Business Rule(s): BR 21
DELIMITER $$

CREATE TRIGGER trg_UpdateOrderTotal
AFTER INSERT ON ORDER_ITEM
FOR EACH ROW
BEGIN
    UPDATE ORDERS o
    SET o.TotalAmount = (
        SELECT COALESCE(SUM(oi.Quantity * oi.UnitPrice), 0)
        FROM ORDER_ITEM oi
        WHERE oi.OrderID = NEW.OrderID
    )
    WHERE o.OrderID = NEW.OrderID;
END$$

DELIMITER ;


-- Trigger 2: Deducts inventory when shipment item is inserted from the shipment origin warehouse
-- Business Rule(s): BR 27
DELIMITER $$

CREATE TRIGGER trg_DeductInventoryOnShipment
AFTER INSERT ON SHIPMENT_ITEM
FOR EACH ROW
BEGIN
    DECLARE v_WarehouseID INT;
    DECLARE v_CurrentQty INT;

    SELECT s.WarehouseID
    INTO v_WarehouseID
    FROM SHIPMENT s
    WHERE s.ShipmentID = NEW.ShipmentID;

    IF v_WarehouseID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Shipment warehouse not found for shipment item.';
    END IF;

    SELECT i.Quantity
    INTO v_CurrentQty
    FROM INVENTORY i
    WHERE i.ProductID = NEW.ProductID
      AND i.WarehouseID = v_WarehouseID
    LIMIT 1;

    IF v_CurrentQty IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No inventory record for product in shipment warehouse.';
    END IF;

    IF v_CurrentQty < NEW.Quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient inventory for shipment.';
    END IF;

    UPDATE INVENTORY i
    SET i.Quantity = i.Quantity - NEW.Quantity
    WHERE i.ProductID = NEW.ProductID
      AND i.WarehouseID = v_WarehouseID;
END$$

DELIMITER ;


-- Trigger 3: Updates order status from 'Pending' to 'Processing' when a completed payment is recorded
-- Business Rule(s): BR 17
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


-- Trigger 4: Enforces valid order status lifecycle transitions
-- Business Rule(s): BR 17
DELIMITER $$

CREATE TRIGGER trg_ValidateOrderStatusTransition
BEFORE UPDATE ON ORDERS
FOR EACH ROW
BEGIN
    IF NEW.Status <> OLD.Status THEN
        IF NOT (
            (OLD.Status = 'Pending' AND NEW.Status IN ('Processing', 'Cancelled'))
            OR (OLD.Status = 'Processing' AND NEW.Status IN ('Shipped', 'Cancelled'))
            OR (OLD.Status = 'Shipped' AND NEW.Status IN ('Delivered', 'Cancelled'))
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Invalid order status transition.';
        END IF;
    END IF;
END$$

DELIMITER ;


-- Trigger 5: Records actual arrival time only when shipment status is updated to 'Delivered'
-- Business Rule(s): BR 24
DELIMITER $$

CREATE TRIGGER trg_SetActualArrivalTime
BEFORE UPDATE ON SHIPMENT
FOR EACH ROW
BEGIN
    IF NEW.Status = 'Delivered' THEN
        IF OLD.Status <> 'Delivered' OR NEW.ActualArrivalTime IS NULL THEN
            SET NEW.ActualArrivalTime = NOW();
        END IF;
    ELSE
        SET NEW.ActualArrivalTime = NULL;
    END IF;
END$$

DELIMITER ;


-- Trigger 6: Automatically creates a shipment item when shipment is set to 'Preparing'
-- Business Rule(s): BR 26
DELIMITER $$

CREATE TRIGGER trg_AddShipmentItemOnPreparing
AFTER INSERT ON SHIPMENT
FOR EACH ROW
BEGIN
    DECLARE v_ProductID INT;
    DECLARE v_Quantity INT;

    IF NEW.Status = 'Preparing' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM SHIPMENT_ITEM si
            WHERE si.ShipmentID = NEW.ShipmentID
        ) THEN
            SELECT oi.ProductID, oi.Quantity
            INTO v_ProductID, v_Quantity
            FROM ORDER_ITEM oi
            WHERE oi.OrderID = NEW.OrderID
            ORDER BY oi.OrderItemID
            LIMIT 1;

            IF v_ProductID IS NULL OR v_Quantity IS NULL OR v_Quantity <= 0 THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Cannot create shipment item: no valid order item found.';
            END IF;

            INSERT INTO SHIPMENT_ITEM (ShipmentID, ProductID, Quantity)
            VALUES (NEW.ShipmentID, v_ProductID, v_Quantity);
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_AddShipmentItemOnPreparingUpdate
AFTER UPDATE ON SHIPMENT
FOR EACH ROW
BEGIN
    DECLARE v_ProductID INT;
    DECLARE v_Quantity INT;

    IF NEW.Status = 'Preparing' AND OLD.Status <> 'Preparing' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM SHIPMENT_ITEM si
            WHERE si.ShipmentID = NEW.ShipmentID
        ) THEN
            SELECT oi.ProductID, oi.Quantity
            INTO v_ProductID, v_Quantity
            FROM ORDER_ITEM oi
            WHERE oi.OrderID = NEW.OrderID
            ORDER BY oi.OrderItemID
            LIMIT 1;

            IF v_ProductID IS NULL OR v_Quantity IS NULL OR v_Quantity <= 0 THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Cannot create shipment item: no valid order item found.';
            END IF;

            INSERT INTO SHIPMENT_ITEM (ShipmentID, ProductID, Quantity)
            VALUES (NEW.ShipmentID, v_ProductID, v_Quantity);
        END IF;
    END IF;
END$$

DELIMITER ;
