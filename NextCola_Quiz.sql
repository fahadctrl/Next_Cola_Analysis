SELECT TOP 5 
    c.CustomerID, 
    c.Name AS CustomerName, 
    SUM(so.TotalAmount) AS TotalSpent
FROM customer c
JOIN salesorder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name
ORDER BY TotalSpent DESC;


SELECT 
    s.SupplierID, 
    s.Name AS SupplierName, 
    COUNT(DISTINCT pod.ProductID) AS ProductCount
FROM supplier s
JOIN purchaseorder po ON s.SupplierID = po.SupplierID
JOIN purchaseorderdetail pod ON po.OrderID = pod.OrderID
GROUP BY s.SupplierID, s.Name
HAVING COUNT(DISTINCT pod.ProductID) > 10;


SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    SUM(sod.Quantity) AS TotalOrderQuantity
FROM product p
JOIN salesorderdetail sod ON p.ProductID = sod.ProductID
LEFT JOIN returndetail rd ON p.ProductID = rd.ProductID
WHERE rd.ProductID IS NULL
GROUP BY p.ProductID, p.Name;


SELECT 
    c.CategoryID, 
    c.Name AS CategoryName, 
    p.Name AS ProductName, 
    p.Price
FROM category c
JOIN product p ON c.CategoryID = p.CategoryID
WHERE p.Price = (
    SELECT MAX(Price) 
    FROM product p2 
    WHERE p2.CategoryID = c.CategoryID
);


SELECT 
    so.OrderID, 
    c.Name AS CustomerName, 
    p.Name AS ProductName, 
    cat.Name AS CategoryName, 
    s.Name AS SupplierName, 
    sod.Quantity
FROM salesorder so
JOIN customer c ON so.CustomerID = c.CustomerID
JOIN salesorderdetail sod ON so.OrderID = sod.OrderID
JOIN product p ON sod.ProductID = p.ProductID
JOIN category cat ON p.CategoryID = cat.CategoryID
OUTER APPLY (
    SELECT TOP 1 sup.Name 
    FROM purchaseorderdetail pod
    JOIN purchaseorder po ON pod.OrderID = po.OrderID
    JOIN supplier sup ON po.SupplierID = sup.SupplierID
    WHERE pod.ProductID = p.ProductID
) s;



SELECT 
    sh.ShipmentID, 
    w.WarehouseID AS WarehouseName, -- Note: Change to w.ContactInfo if that holds name
    e.Name AS ManagerName, 
    p.Name AS ProductName, 
    sd.Quantity AS QuantityShipped, 
    sh.TrackingNumber
FROM shipment sh
JOIN warehouse w ON sh.WarehouseID = w.WarehouseID
JOIN employee e ON w.ManagerID = e.EmployeeID
JOIN shipmentdetail sd ON sh.ShipmentID = sd.ShipmentID
JOIN product p ON sd.ProductID = p.ProductID;


SELECT CustomerID, CustomerName, OrderID, TotalAmount
FROM (
    SELECT 
        c.CustomerID, 
        c.Name AS CustomerName, 
        so.OrderID, 
        so.TotalAmount,
        RANK() OVER (PARTITION BY c.CustomerID ORDER BY so.TotalAmount DESC) as OrderRank
    FROM customer c
    JOIN salesorder so ON c.CustomerID = so.CustomerID
) AS RankedOrders
WHERE OrderRank <= 3;


SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    so.OrderID, 
    so.OrderDate, 
    sod.Quantity,
    LAG(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS PrevQuantity,
    LEAD(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS NextQuantity
FROM product p
JOIN salesorderdetail sod ON p.ProductID = sod.ProductID
JOIN salesorder so ON sod.OrderID = so.OrderID;



CREATE OR ALTER VIEW vw_CustomerOrderSummary AS
SELECT 
    c.CustomerID, 
    c.Name AS CustomerName, 
    COUNT(so.OrderID) AS TotalOrders, 
    SUM(ISNULL(so.TotalAmount, 0)) AS TotalAmountSpent, 
    MAX(so.OrderDate) AS LastOrderDate
FROM customer c
LEFT JOIN salesorder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name;

SELECT * FROM vw_CustomerOrderSummary;

CREATE OR ALTER PROCEDURE sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SELECT 
        @SupplierID AS SupplierID,
        SUM(sod.TotalAmount) AS TotalSalesAmount
    FROM salesorderdetail sod
    WHERE sod.ProductID IN (
        SELECT DISTINCT pod.ProductID 
        FROM purchaseorderdetail pod
        JOIN purchaseorder po ON pod.OrderID = po.OrderID
        WHERE po.SupplierID = @SupplierID
    );
END;