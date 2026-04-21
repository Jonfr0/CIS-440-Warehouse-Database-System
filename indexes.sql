USE warehouse_db;

-- Indexes: speed up joins and filters on frequently queried columns (idempotent)
CREATE INDEX IF NOT EXISTS idx_orders_customer ON ORDERS (CustomerID);
CREATE INDEX IF NOT EXISTS idx_orders_status ON ORDERS (Status);
CREATE INDEX IF NOT EXISTS idx_orders_date ON ORDERS (OrderDate);
CREATE INDEX IF NOT EXISTS idx_order_item_order ON ORDER_ITEM (OrderID);
CREATE INDEX IF NOT EXISTS idx_order_item_product ON ORDER_ITEM (ProductID);
CREATE INDEX IF NOT EXISTS idx_inventory_product ON INVENTORY (ProductID);
CREATE INDEX IF NOT EXISTS idx_inventory_warehouse ON INVENTORY (WarehouseID);
CREATE INDEX IF NOT EXISTS idx_payment_order ON PAYMENT (OrderID);
CREATE INDEX IF NOT EXISTS idx_payment_status ON PAYMENT (Status);
CREATE INDEX IF NOT EXISTS idx_shipment_order ON SHIPMENT (OrderID);
CREATE INDEX IF NOT EXISTS idx_shipment_status ON SHIPMENT (Status);
CREATE INDEX IF NOT EXISTS idx_product_category ON PRODUCT (CategoryID);
