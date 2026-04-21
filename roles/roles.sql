USE warehouse_db;

-- Roles & Permissions: three access tiers for the database
CREATE ROLE IF NOT EXISTS 'warehouse_readonly';
CREATE ROLE IF NOT EXISTS 'warehouse_operator';
CREATE ROLE IF NOT EXISTS 'warehouse_admin';

GRANT SELECT ON warehouse_db.* TO 'warehouse_readonly';

-- Operators (warehouse_operator) also have SELECT access across the database so
-- they can look up customer, product and order information.
GRANT SELECT ON warehouse_db.* TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.ORDERS       TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.ORDER_ITEM    TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.PAYMENT       TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.SHIPMENT      TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.SHIPMENT_ITEM TO 'warehouse_operator';
GRANT INSERT, UPDATE ON warehouse_db.INVENTORY     TO 'warehouse_operator';
GRANT EXECUTE ON PROCEDURE warehouse_db.sp_PlaceOrder           TO 'warehouse_operator';
GRANT EXECUTE ON PROCEDURE warehouse_db.sp_MonthlyRevenueReport TO 'warehouse_operator';
GRANT EXECUTE ON FUNCTION warehouse_db.fn_CalcReorderPoint       TO 'warehouse_readonly';
GRANT EXECUTE ON FUNCTION warehouse_db.fn_CalcReorderPoint       TO 'warehouse_operator';
GRANT EXECUTE ON FUNCTION warehouse_db.fn_CustomerLifetimeValue  TO 'warehouse_readonly';
GRANT EXECUTE ON FUNCTION warehouse_db.fn_CustomerLifetimeValue  TO 'warehouse_operator';
GRANT EXECUTE ON FUNCTION warehouse_db.fn_ProductGrossMargin      TO 'warehouse_readonly';
GRANT EXECUTE ON FUNCTION warehouse_db.fn_ProductGrossMargin      TO 'warehouse_operator';

GRANT ALL PRIVILEGES ON warehouse_db.* TO 'warehouse_admin';



