USE warehouse_db;

-- Indexes: speed up joins and filters on frequently queried columns
CREATE INDEX idx_orders_customer ON ORDERS (CustomerID);
CREATE INDEX idx_orders_status ON ORDERS (Status);
CREATE INDEX idx_orders_date ON ORDERS (OrderDate);
CREATE INDEX idx_order_item_order ON ORDER_ITEM (OrderID);
CREATE INDEX idx_order_item_product ON ORDER_ITEM (ProductID);
CREATE INDEX idx_inventory_product ON INVENTORY (ProductID);
CREATE INDEX idx_inventory_warehouse ON INVENTORY (WarehouseID);
CREATE INDEX idx_payment_order ON PAYMENT (OrderID);
CREATE INDEX idx_payment_status ON PAYMENT (Status);
CREATE INDEX idx_shipment_order ON SHIPMENT (OrderID);
CREATE INDEX idx_shipment_status ON SHIPMENT (Status);
CREATE INDEX idx_product_category ON PRODUCT (CategoryID);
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
