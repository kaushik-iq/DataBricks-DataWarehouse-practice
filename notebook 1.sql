-- Databricks notebook source
CREATE DATABASE sales_new;



-- COMMAND ----------

use database sales_new;

-- COMMAND ----------

-- DBTITLE 1,Cell 3
CREATE TABLE IF NOT EXISTS sales_new.Orders (
    OrderID INT, OrderDate DATE, CustomerID INT, CustomerName STRING, CustomerEmail STRING,
    ProductID INT, ProductName STRING, ProductCategory STRING, RegionID INT, RegionName STRING,
    Country STRING, Quantity INT, UnitPrice DECIMAL(10,2), TotalAmount DECIMAL(10,2)
);

INSERT INTO sales_new.Orders (
    OrderID, OrderDate, CustomerID, CustomerName, CustomerEmail,
    ProductID, ProductName, ProductCategory, RegionID, RegionName,
    Country, Quantity, UnitPrice, TotalAmount
)
VALUES
(1, '2024-02-01', 101, 'Alice Johnson', 'alice@example.com', 201, 'Laptop', 'Electronics', 301, 'North America', 'USA', 2, 800.00, 1600.00),

(2, '2024-02-02', 102, 'Bob Smith', 'bob@example.com', 202, 'Smartphone', 'Electronics', 302, 'Europe', 'Germany', 1, 500.00, 500.00),

(3, '2024-02-03', 103, 'Charlie Brown', 'charlie@example.com', 203, 'Tablet', 'Electronics', 303, 'Asia', 'India', 3, 300.00, 900.00),

(4, '2024-02-04', 101, 'Alice Johnson', 'alice@example.com', 204, 'Headphones', 'Accessories', 301, 'North America', 'USA', 1, 150.00, 150.00),

(5, '2024-02-05', 104, 'David Lee', 'david@example.com', 205, 'Gaming Console', 'Electronics', 302, 'Europe', 'France', 1, 400.00, 400.00),

(6, '2024-02-06', 102, 'Bob Smith', 'bob@example.com', 206, 'Smartwatch', 'Electronics', 303, 'Asia', 'China', 2, 200.00, 400.00),

(7, '2024-02-07', 105, 'Eve Adams', 'eve@example.com', 201, 'Laptop', 'Electronics', 301, 'North America', 'Canada', 1, 800.00, 800.00),

(8, '2024-02-08', 106, 'Frank Miller', 'frank@example.com', 207, 'Monitor', 'Accessories', 302, 'Europe', 'Italy', 2, 250.00, 500.00),

(9, '2024-02-09', 107, 'Grace White', 'grace@example.com', 208, 'Keyboard', 'Accessories', 303, 'Asia', 'Japan', 3, 100.00, 300.00),

(10, '2024-02-10', 104, 'David Lee', 'david@example.com', 209, 'Mouse', 'Accessories', 301, 'North America', 'USA', 1, 50.00, 50.00);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### Inserting 5 New record
-- MAGIC

-- COMMAND ----------

SElECT * FROM sales_new.Orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC # Data WareHousing

-- COMMAND ----------

CREATE DATABASE orderDWH

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### Staging Layer

-- COMMAND ----------

CREATE OR REPLACE TABLE orderdwh.stg_sales
as 
SELECT * FROM sales_new.Orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### Transformation

-- COMMAND ----------

CREATE VIEW orderdwh.trans_sales
AS
SELECT * FROM orderdwh.stg_sales
WHERE Quantity is NOT NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### Core Layer
-- MAGIC

-- COMMAND ----------

CREATE OR REPLACE TABLE salesDWH.core_sales (
    OrderID INT,
    OrderDate DATE,
    CustomerID INT,
    CustomerName VARCHAR(100),
    CustomerEmail VARCHAR(100),
    ProductID INT,
    ProductName VARCHAR(100),
    ProductCategory VARCHAR(50),
    RegionID INT,
    RegionName VARCHAR(50),
    Country VARCHAR(50),
    Quantity INT,
    UnitPrice DECIMAL(10,2),
    TotalAmount DECIMAL(10,2)
);

-- COMMAND ----------

INSERT INTO salesDWH.core_sales
SELECT * FROM salesdwh.trans_sales;


-- COMMAND ----------

CREATE or REPLACE TABLE orderDWH.DimCustomers
(
    CustomerID INT,
    DimCustomersKey INT,
    CustomerName STRING,
    CustomerEmail STRING
);

-- COMMAND ----------

CREATE OR REPLACE VIEW orderDWH.view_DimCustomers
AS
SELECT
    T.*,
    row_number() OVER(ORDER BY T.CustomerID) AS DimCustomersKey
FROM
(
    SELECT
        DISTINCT(CustomerID) AS CustomerID,
        CustomerName,
        CustomerEmail
    FROM
        orderDWH.trans_sales
) AS T;

-- COMMAND ----------

INSERT INTO orderDWH.DimCustomers
(
    CustomerID,
    DimCustomersKey,
    CustomerName,
    CustomerEmail
)
SELECT
    CustomerID,
    DimCustomersKey,
    CustomerName,
    CustomerEmail
FROM orderDWH.view_DimCustomers;

-- COMMAND ----------

select * from orderdwh.DimCustomers

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### 2nd Dimention Table

-- COMMAND ----------

CREATE TABLE orderDWH.DimProducts
(
    ProductID INT,
    DimProductsKey INT,
    ProductName STRING,
    ProductCategory STRING
);

-- COMMAND ----------

CREATE OR REPLACE VIEW orderDWH.view_DimProducts
AS
SELECT
    T.*,
    ROW_NUMBER() OVER(ORDER BY T.ProductID) AS DimProductsKey
FROM
(
    SELECT DISTINCT
        ProductID,
        ProductName,
        ProductCategory
    FROM orderDWH.trans_sales
) AS T;

-- COMMAND ----------

INSERT INTO orderDWH.DimProducts
(
    ProductID,
    DimProductsKey,
    ProductName,
    ProductCategory
)
SELECT
    ProductID,
    DimProductsKey,
    ProductName,
    ProductCategory
FROM orderDWH.view_DimProducts;

-- COMMAND ----------

select * from orderdwh.DimProducts

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### 3d Dimention

-- COMMAND ----------

CREATE TABLE orderDWH.DimRegion
(
    RegionID INT,
    DimRegionKey INT,
    RegionName STRING,
    Country STRING
);

-- COMMAND ----------

CREATE OR REPLACE VIEW orderDWH.view_DimRegion
AS
SELECT
    T.*,
    ROW_NUMBER() OVER(ORDER BY T.RegionID, T.Country) AS DimRegionKey
FROM
(
    SELECT DISTINCT
        RegionID,
        RegionName,
        Country
    FROM orderDWH.trans_sales
) AS T;

-- COMMAND ----------

INSERT INTO orderDWH.DimRegion
(
    RegionID,
    DimRegionKey,
    RegionName,
    Country
)
SELECT
    RegionID,
    DimRegionKey,
    RegionName,
    Country
FROM orderDWH.view_DimRegion;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### 4th Dimention
-- MAGIC

-- COMMAND ----------

CREATE TABLE orderDWH.DimOrderDate
(
    OrderDate DATE,
    DimOrderDateKey INT
);

-- COMMAND ----------

CREATE OR REPLACE VIEW orderDWH.view_DimOrderDate
AS
SELECT
    T.*,
    ROW_NUMBER() OVER(ORDER BY T.OrderDate) AS DimOrderDateKey
FROM
(
    SELECT DISTINCT
        CAST(OrderDate AS DATE) AS OrderDate
    FROM orderDWH.trans_sales
) AS T;

-- COMMAND ----------

INSERT INTO orderDWH.DimOrderDate
(
    OrderDate,
    DimOrderDateKey
)
SELECT
    OrderDate,
    DimOrderDateKey
FROM orderDWH.view_DimOrderDate;

-- COMMAND ----------

SELECT *
FROM orderDWH.DimOrderDate
ORDER BY OrderDate;

-- COMMAND ----------

CREATE TABLE orderDWH.FactSales
(
 OrderID INT,
 Quantity DECIMAL,
 UnitPrice DECIMAL,
 TotalAmount DECIMAL,
 DimProductKey INT,
 DimCustomersKey INT,
 DimOrderDateKey INT,
 DimRegionKey INT
)


-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### Insert the data ALso Called as Key staging

-- COMMAND ----------

SELECT
    F.OrderID,
    F.Quantity,
    F.UnitPrice,
    F.TotalAmount,
    DC.DimCustomersKey,
    DP.DimProductsKey,
    DD.DimOrderDateKey,
    DR.DimRegionKey

FROM orderDWH.trans_sales F

LEFT JOIN orderDWH.DimCustomers DC
    ON F.CustomerID = DC.CustomerID

LEFT JOIN orderDWH.DimProducts DP
    ON F.ProductID = DP.ProductID

LEFT JOIN orderDWH.DimRegion DR
    ON F.RegionID = DR.RegionID
    AND F.Country = DR.Country

LEFT JOIN orderDWH.DimOrderDate DD
    ON F.OrderDate = DD.OrderDate;

-- COMMAND ----------

