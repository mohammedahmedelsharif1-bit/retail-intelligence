/*
Simple Retail SQL Queries (SQL Server / T-SQL)
Online Retail dataset
Assumption:
The Excel data has been imported into SQL Server as:
dbo.SalesRaw

Columns:
InvoiceNo, StockCode, Description, Quantity,
InvoiceDate, UnitPrice, CustomerID, Country
*/

IF DB_ID(N'RetailIntelligence') IS NULL
BEGIN
    CREATE DATABASE RetailIntelligence;
END;
GO

USE RetailIntelligence;
GO

IF OBJECT_ID(N'dbo.SalesRaw', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SalesRaw (
        InvoiceNo   NVARCHAR(50)   NULL,
        StockCode   NVARCHAR(50)   NULL,
        Description NVARCHAR(255)  NULL,
        Quantity    INT            NULL,
        InvoiceDate DATETIME2      NULL,
        UnitPrice   DECIMAL(18, 4) NULL,
        CustomerID  INT            NULL,
        Country     NVARCHAR(100)  NULL
    );
END;
GO

/* 1. See the data */
SELECT TOP 10 *
FROM dbo.SalesRaw;
GO

/* 2. Number of rows */
SELECT COUNT(*) AS TotalRows
FROM dbo.SalesRaw;
GO

/* 3. Basic missing values (NULL or blank text) */
SELECT
    SUM(CASE WHEN InvoiceNo IS NULL OR LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) = '' THEN 1 ELSE 0 END) AS MissingInvoiceNo,
    SUM(CASE WHEN StockCode IS NULL OR LTRIM(RTRIM(CAST(StockCode AS NVARCHAR(50)))) = '' THEN 1 ELSE 0 END) AS MissingStockCode,
    SUM(CASE WHEN Description IS NULL OR LTRIM(RTRIM(Description)) = '' THEN 1 ELSE 0 END) AS MissingDescription,
    SUM(CASE WHEN Quantity IS NULL THEN 1 ELSE 0 END) AS MissingQuantity,
    SUM(CASE WHEN InvoiceDate IS NULL THEN 1 ELSE 0 END) AS MissingInvoiceDate,
    SUM(CASE WHEN UnitPrice IS NULL THEN 1 ELSE 0 END) AS MissingUnitPrice,
    SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END) AS MissingCustomerID,
    SUM(CASE WHEN Country IS NULL OR LTRIM(RTRIM(Country)) = '' THEN 1 ELSE 0 END) AS MissingCountry
FROM dbo.SalesRaw;
GO

/* 4. Simple sales data */
SELECT
    COUNT(*) AS SalesRows,
    COUNT(DISTINCT LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50))))) AS Orders,
    COUNT(DISTINCT CustomerID) AS Customers,
    COUNT(DISTINCT LTRIM(RTRIM(CAST(StockCode AS NVARCHAR(50))))) AS Products,
    SUM(CAST(Quantity AS BIGINT)) AS TotalQuantity,
    CAST(ROUND(SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))), 2) AS DECIMAL(18, 2)) AS TotalRevenue
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity > 0
  AND UnitPrice > 0;
GO

/* 5. Average Order Value (AOV) */
SELECT
    CAST(
        ROUND(
            SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))) /
            NULLIF(COUNT(DISTINCT LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50))))), 0),
            2
        ) AS DECIMAL(18, 2)
    ) AS AOV
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity > 0
  AND UnitPrice > 0;
GO

/* 6. Top 10 products by quantity */
SELECT TOP 10
    LTRIM(RTRIM(CAST(StockCode AS NVARCHAR(50)))) AS StockCode,
    MAX(NULLIF(LTRIM(RTRIM(Description)), '')) AS Description,
    SUM(CAST(Quantity AS BIGINT)) AS TotalQuantity,
    CAST(ROUND(SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))), 2) AS DECIMAL(18, 2)) AS Revenue
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity > 0
  AND UnitPrice > 0
GROUP BY LTRIM(RTRIM(CAST(StockCode AS NVARCHAR(50))))
ORDER BY TotalQuantity DESC;
GO

/* 7. Top 10 customers by spending */
SELECT TOP 10
    CustomerID,
    COUNT(DISTINCT LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50))))) AS Orders,
    CAST(ROUND(SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))), 2) AS DECIMAL(18, 2)) AS Revenue
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity > 0
  AND UnitPrice > 0
  AND CustomerID IS NOT NULL
GROUP BY CustomerID
ORDER BY Revenue DESC;
GO

/* 8. Sales by country */
SELECT
    COALESCE(NULLIF(LTRIM(RTRIM(Country)), ''), 'Unknown') AS Country,
    CAST(ROUND(SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))), 2) AS DECIMAL(18, 2)) AS Revenue,
    COUNT(DISTINCT LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50))))) AS Orders
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity > 0
  AND UnitPrice > 0
GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Country)), ''), 'Unknown')
ORDER BY Revenue DESC;
GO

/* 9. Sales by month */
SELECT
    YEAR(InvoiceDate) AS SalesYear,
    MONTH(InvoiceDate) AS SalesMonth,
    CAST(ROUND(SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))), 2) AS DECIMAL(18, 2)) AS Revenue,
    COUNT(DISTINCT LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50))))) AS Orders
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity > 0
  AND UnitPrice > 0
GROUP BY
    YEAR(InvoiceDate),
    MONTH(InvoiceDate)
ORDER BY
    SalesYear,
    SalesMonth;
GO

/* 10. Returns / cancellations */
SELECT
    COUNT(DISTINCT LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50))))) AS ReturnOrders,
    SUM(CAST(Quantity AS BIGINT)) AS ReturnedQuantity,
    CAST(ROUND(SUM(CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4))), 2) AS DECIMAL(18, 2)) AS ReturnValue
FROM dbo.SalesRaw
WHERE InvoiceNo IS NOT NULL
  AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) LIKE 'C%'
  AND StockCode IS NOT NULL
  AND InvoiceDate IS NOT NULL
  AND Quantity < 0
  AND UnitPrice > 0;
GO

/* 11. Simple customer features for ML */
WITH CleanSales AS (
    SELECT
        CustomerID,
        LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) AS InvoiceNo,
        LTRIM(RTRIM(CAST(StockCode AS NVARCHAR(50)))) AS StockCode,
        CAST(InvoiceDate AS DATE) AS InvoiceDay,
        CAST(Quantity AS BIGINT) AS Quantity,
        CAST(Quantity AS DECIMAL(18, 4)) * CAST(UnitPrice AS DECIMAL(18, 4)) AS Revenue
    FROM dbo.SalesRaw
    WHERE InvoiceNo IS NOT NULL
      AND LTRIM(RTRIM(CAST(InvoiceNo AS NVARCHAR(50)))) NOT LIKE 'C%'
      AND StockCode IS NOT NULL
      AND InvoiceDate IS NOT NULL
      AND Quantity > 0
      AND UnitPrice > 0
      AND CustomerID IS NOT NULL
),
ReferenceDate AS (
    SELECT MAX(InvoiceDay) AS MaxDate
    FROM CleanSales
)
SELECT
    c.CustomerID,
    DATEDIFF(DAY, MAX(c.InvoiceDay), r.MaxDate) AS Recency,
    COUNT(DISTINCT c.InvoiceNo) AS Frequency,
    CAST(ROUND(SUM(c.Revenue), 2) AS DECIMAL(18, 2)) AS Monetary,
    SUM(c.Quantity) AS TotalQuantity,
    COUNT(DISTINCT c.StockCode) AS UniqueProducts,
    CAST(
        ROUND(
            SUM(c.Revenue) / NULLIF(COUNT(DISTINCT c.InvoiceNo), 0),
            2
        ) AS DECIMAL(18, 2)
    ) AS AOV
FROM CleanSales c
CROSS JOIN ReferenceDate r
GROUP BY c.CustomerID, r.MaxDate
ORDER BY c.CustomerID;
GO
