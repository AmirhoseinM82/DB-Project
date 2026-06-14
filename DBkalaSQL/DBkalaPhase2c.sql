CREATE OR REPLACE VIEW UnshippedOrders AS
SELECT
    Pname AS ProductName,
    SUM(Oquantity) AS TotalQuantity,
    Ostatus AS OrderStatus
FROM
    OrderProduct
WHERE
    Ostatus IN ('Processing', 'PendingPayment')
GROUP BY
    Pname, Ostatus;


CREATE OR REPLACE VIEW DailySalesAndProfit AS
SELECT
    o.Odate AS SaleDate,
    SUM(op.Oquantity * p.Totalprice) AS TotalSales,
    SUM(op.Oquantity * (p.Totalprice - p.UnitCost)) AS TotalProfit
FROM
    Orders o
JOIN
    OrderProduct op ON o.OID = op.OID
JOIN
    Product p ON op.Pname = p.Pname
WHERE
    o.Odate < CURRENT_DATE
GROUP BY
    o.Odate
ORDER BY
    o.Odate;



CREATE OR REPLACE VIEW BranchCustomerDetails AS
SELECT
    b.Name AS BranchName,
    c.CID AS CustomerID,
    c.Name AS CustomerName,
    c.Age AS CustomerAge,
    c.Email AS CustomerEmail,
    c.Phone AS CustomerPhone,
    c.Gender AS CustomerGender,
    c.Income AS CustomerIncome,
    c.Segment AS CustomerSegment
FROM
    Branch b
JOIN
    OrderProduct op ON b.Name = op.Name
JOIN
    Orders o ON op.OID = o.OID
JOIN
    Customer c ON o.CID = c.CID
GROUP BY
    b.Name, c.CID, c.Name, c.Age, c.Email, c.Phone, c.Gender, c.Income, c.Segment
ORDER BY
    b.Name, c.CID;