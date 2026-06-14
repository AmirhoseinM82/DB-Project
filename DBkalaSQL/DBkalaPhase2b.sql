SELECT
    P.Psubcategory AS Subcategory,
    SUM((P.Totalprice - P.UnitCost) * OP.Oquantity) / SUM(OP.Oquantity) AS WeightedAvgProfit
FROM
    Product P
JOIN
    OrderProduct OP ON P.Pname = OP.Pname
WHERE
    P.Pcategory = '--replace with name of category'
GROUP BY
    P.Psubcategory;

CREATE INDEX idx_product_pcategory ON Product (Pcategory);

CREATE INDEX idx_orderproduct_pname ON OrderProduct (Pname);



SELECT
    OP.Pname AS ProductName,
    ROUND(AVG(OP.Rating), 2) AS AverageRating
FROM
    OrderProduct OP
JOIN
    Orders O ON OP.OID = O.OID
WHERE
    O.Odate BETWEEN 'replace with start date' AND 'replace with end date'
GROUP BY
    OP.Pname
ORDER BY
    AverageRating DESC;

CREATE INDEX idx_orders_odate ON Orders (Odate);
CREATE INDEX idx_orderproduct_oid ON OrderProduct (OID);



WITH CurrentOrder AS (
    SELECT
        A.OID AS CurrentOID,
        A.ZipCode AS CurrentZipCode
    FROM
        Address A
    WHERE
        A.OID = 'replace with OID of the order'
),
UnshippedOrders AS (
    SELECT
        A.OID AS OtherOID,
        A.ZipCode AS OtherZipCode
    FROM
        Address A
    JOIN
        OrderProduct OP ON A.OID = OP.OID
    WHERE
        OP.Ostatus IN ('Processing', 'PendingPayment')
        AND A.OID != 'replace with OID of order'
)
SELECT
    CO.CurrentOID AS CurrentOrderID,
    UO.OtherOID AS NearbyOrderID,
    UO.OtherZipCode AS NearbyZipCode,
    ABS(CO.CurrentZipCode - UO.OtherZipCode) AS Distance
FROM
    CurrentOrder CO
CROSS JOIN
    UnshippedOrders UO
ORDER BY
    Distance ASC;

CREATE INDEX idx_orderproduct_ostatus ON OrderProduct (Ostatus);
CREATE INDEX idx_address_oid_zipcode ON Address (OID, ZipCode);



SELECT
    C.Name AS CustomerName,
    C.Phone AS CustomerPhone,
    COUNT(O.OID) AS TotalOrders,
    SUM(O.TotalCost) AS TotalSpent
FROM
    Customer C
JOIN
    Orders O ON C.CID = O.CID
WHERE
    O.Odate >= CURRENT_DATE - INTERVAL '1 month'
GROUP BY
    C.CID, C.Name, C.Phone
HAVING
    COUNT(O.OID) > 'replace with Number threshold'
    AND SUM(O.TotalCost) > 'replace with Amount threshold'
ORDER BY
    TotalSpent DESC;

CREATE INDEX idx_orders_cid ON Orders (CID);



SELECT
    DISTINCT P2.Pcategory, P2.Psubcategory
FROM
    OrderProduct OP1
JOIN
    Product P1 ON OP1.Pname = P1.Pname
JOIN
    OrderProduct OP2 ON OP1.OID = OP2.OID
JOIN
    Product P2 ON OP2.Pname = P2.Pname
WHERE
    P1.Pcategory = 'replace_with_category'
GROUP BY
    P2.Pcategory, P2.Psubcategory
HAVING
    COUNT(DISTINCT OP1.OID) >= 'replace_with_threshold';
CREATE INDEX idx_orderproduct_oid_pname ON OrderProduct (OID, Pname);



SELECT
    OP.OID AS OrderID,
    OP.ShipMethod AS ShippingMethod,
    O.Odate AS OrderDate,
    OP.Shipdate AS Shipdate,
    CASE
        WHEN OP.ShipMethod = 'SameDay' AND OP.Shipdate != O.Odate THEN 'Late'
        WHEN OP.ShipMethod = 'Scheduled' AND OP.Shipdate > O.Odate + INTERVAL '2 days' THEN 'Late'
        ELSE 'On Time'
    END AS Status
FROM
    OrderProduct OP
JOIN
    Orders O ON OP.OID = O.OID
WHERE
    (OP.ShipMethod = 'SameDay' AND OP.Shipdate != O.Odate)
    OR (OP.ShipMethod = 'Scheduled' AND OP.Shipdate > O.Odate + INTERVAL '2 days');

CREATE INDEX idx_orderproduct_shippingdate ON OrderProduct (Shipdate);



SELECT
    C.Name AS CustomerName,
    SUM(PT.Amount) AS TotalTaxPaid
FROM
    Customer C
JOIN
    Orders O ON C.CID = O.CID
JOIN
    OrderProduct OP ON O.OID = OP.OID
JOIN
    ProductTax PT ON OP.Pname = PT.Pname
WHERE
    C.CID = 'replace_with_customer_id'
GROUP BY
    C.Name;
CREATE INDEX idx_customer_cid ON Customer (CID);
CREATE INDEX idx_orderproduct_oid ON OrderProduct (OID);
CREATE INDEX idx_producttax_pname ON ProductTax (Pname);



SELECT
    C.Name AS CustomerName,
    C.Phone AS CustomerPhone,
    COUNT(O.OID) AS TotalOrders,
    SUM(O.TotalCost) AS TotalSpent,
    B.Name AS BranchName
FROM
    Customer C
JOIN
    Orders O ON C.CID = O.CID
JOIN
    OrderProduct OP ON O.OID = OP.OID
JOIN
    Branch B ON OP.Name = B.Name
GROUP BY
    C.CID, C.Name, C.Phone, B.Name
HAVING
    COUNT(O.OID) > 'replace_with_number_threshold'
    AND SUM(O.TotalCost) > 'replace_with_amount_threshold'
ORDER BY
    TotalSpent DESC;
CREATE INDEX idx_orders_cid ON Orders (CID);
CREATE INDEX idx_orderproduct_oid ON OrderProduct (OID);
CREATE INDEX idx_branch_name ON Branch (Name);



SELECT
    C.Gender,
    C.Income,
    EXTRACT(YEAR FROM H.Date) AS Year,
    SUM(H.Amount) AS TotalAmount
FROM
    History H
JOIN
    Wallet W ON H.CID = W.CID
JOIN
    Customer C ON W.CID = C.CID
GROUP BY
    C.Gender, C.Income, EXTRACT(YEAR FROM H.Date)
ORDER BY
    Year DESC;