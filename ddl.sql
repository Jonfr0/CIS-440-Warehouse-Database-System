DROP DATABASE IF EXISTS warehouse_db;

CREATE DATABASE warehouse_db;
USE warehouse_db;

-- CATEGORY table
CREATE TABLE CATEGORY (
    CategoryID INT NOT NULL AUTO_INCREMENT,
    Name       VARCHAR(100) NOT NULL,
    PRIMARY KEY (CategoryID)
);

-- WAREHOUSE table
CREATE TABLE WAREHOUSE (
    WarehouseID   INT NOT NULL AUTO_INCREMENT,
    WarehouseName VARCHAR(255) NOT NULL,
    StreetAddress VARCHAR(100),
    City          VARCHAR(100),
    State         VARCHAR(2),
    ZipCode       VARCHAR(12),
    PRIMARY KEY (WarehouseID)
);

-- SUPPLIER table
CREATE TABLE SUPPLIER (
    SupplierID    INT NOT NULL AUTO_INCREMENT,
    SupplierName  VARCHAR(100) NOT NULL,
    ContactName   VARCHAR(100),
    ContactEmail  VARCHAR(150),
    ContactPhone  VARCHAR(16),
    PRIMARY KEY (SupplierID)
);

-- CUSTOMER_ADDRESS table
CREATE TABLE CUSTOMER_ADDRESS (
    CustomerAddressID INT NOT NULL AUTO_INCREMENT,
    AddressType       VARCHAR(20),
    StreetAddress     VARCHAR(100),
    City              VARCHAR(100),
    State             VARCHAR(2),
    ZipCode           VARCHAR(12),
    PRIMARY KEY (CustomerAddressID)
);

-- CUSTOMER table
CREATE TABLE CUSTOMER (
    CustomerID        INT NOT NULL AUTO_INCREMENT,
    BusinessName      VARCHAR(255) NOT NULL,
    ContactFirstName  VARCHAR(100),
    ContactLastName   VARCHAR(100),
    Email             VARCHAR(255),
    Phone             VARCHAR(20),
    CustomerAddressID INT,
    PRIMARY KEY (CustomerID),
    CONSTRAINT fk_customer_address
        FOREIGN KEY (CustomerAddressID) REFERENCES CUSTOMER_ADDRESS (CustomerAddressID)
);


-- PRODUCT table
CREATE TABLE PRODUCT (
    ProductID   INT NOT NULL AUTO_INCREMENT,
    Name        VARCHAR(100)  NOT NULL,
    Code        VARCHAR(50),
    Description VARCHAR(500),
    CategoryID  INT,
    UnitPrice   DECIMAL(10,2),
    PRIMARY KEY (ProductID),
    CONSTRAINT fk_product_category
        FOREIGN KEY (CategoryID) REFERENCES CATEGORY (CategoryID)
);

-- INVENTORY table
CREATE TABLE INVENTORY (
    InventoryID  INT NOT NULL AUTO_INCREMENT,
    ProductID    INT NOT NULL,
    WarehouseID  INT NOT NULL,
    Quantity     INT,
    ROPLevel     INT,
    PRIMARY KEY (InventoryID),
    CONSTRAINT fk_inventory_product
        FOREIGN KEY (ProductID)   REFERENCES PRODUCT   (ProductID),
    CONSTRAINT fk_inventory_warehouse
        FOREIGN KEY (WarehouseID) REFERENCES WAREHOUSE (WarehouseID)
);

-- ORDERS table
CREATE TABLE ORDERS (
    OrderID     INT NOT NULL AUTO_INCREMENT,
    CustomerID  INT NOT NULL,
    OrderDate   DATETIME,
    Status      VARCHAR(50),
    TotalAmount DECIMAL(10,2),
    PRIMARY KEY (OrderID),
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (CustomerID) REFERENCES CUSTOMER (CustomerID)
);

-- ORDER_ITEM table
CREATE TABLE ORDER_ITEM (
    OrderItemID INT NOT NULL AUTO_INCREMENT,
    OrderID     INT NOT NULL,
    ProductID   INT NOT NULL,
    Quantity    INT,
    UnitPrice   DECIMAL(10,2),
    PRIMARY KEY (OrderItemID),
    CONSTRAINT fk_orderitem_order
        FOREIGN KEY (OrderID) REFERENCES ORDERS (OrderID),
    CONSTRAINT fk_orderitem_product
        FOREIGN KEY (ProductID) REFERENCES PRODUCT (ProductID)
);

-- PAYMENT table
CREATE TABLE PAYMENT (
    PaymentID   INT NOT NULL AUTO_INCREMENT,
    OrderID     INT NOT NULL,
    PaymentDate DATETIME,
    Amount      DECIMAL(10,2),
    Method      VARCHAR(50),
    Status      VARCHAR(50),
    PRIMARY KEY (PaymentID),
    CONSTRAINT fk_payment_order
        FOREIGN KEY (OrderID) REFERENCES ORDERS (OrderID)
);

-- PRODUCT_SUPPLIER table
CREATE TABLE PRODUCT_SUPPLIER (
    ProductID    INT NOT NULL,
    SupplierID   INT NOT NULL,
    SupplyPrice  DECIMAL(10,2),
    LeadTimeDays INT,
    PRIMARY KEY (ProductID, SupplierID),
    CONSTRAINT fk_ps_product
        FOREIGN KEY (ProductID) REFERENCES PRODUCT (ProductID),
    CONSTRAINT fk_ps_supplier
        FOREIGN KEY (SupplierID) REFERENCES SUPPLIER (SupplierID)
);

-- SHIPMENT table
CREATE TABLE SHIPMENT (
    ShipmentID            INT NOT NULL AUTO_INCREMENT,
    OrderID               INT NOT NULL,
    WarehouseID           INT NOT NULL,
    TrackingNumber        VARCHAR(100),
    DepartureTime         DATETIME,
    EstimatedArrivalTime  DATETIME,
    ActualArrivalTime     DATETIME,
    Status                VARCHAR(50),
    PRIMARY KEY (ShipmentID),
    CONSTRAINT fk_shipment_order
        FOREIGN KEY (OrderID) REFERENCES ORDERS (OrderID),
    CONSTRAINT fk_shipment_warehouse
        FOREIGN KEY (WarehouseID) REFERENCES WAREHOUSE (WarehouseID)
);

-- SHIPMENT_ITEM bridge table
CREATE TABLE SHIPMENT_ITEM (
    ShipmentItemID INT NOT NULL AUTO_INCREMENT,
    ShipmentID     INT NOT NULL,
    ProductID      INT NOT NULL,
    Quantity       INT,
    PRIMARY KEY (ShipmentItemID),
    CONSTRAINT fk_shipmentitem_shipment
        FOREIGN KEY (ShipmentID) REFERENCES SHIPMENT (ShipmentID),
    CONSTRAINT fk_shipmentitem_product
        FOREIGN KEY (ProductID)  REFERENCES PRODUCT (ProductID)
);
