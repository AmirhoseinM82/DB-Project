CREATE TABLE Customer
(
  CID INT NOT NULL,
  Name VARCHAR(255) NOT NULL,
  Age INT,
  Email VARCHAR(255) NOT NULL,
  Phone INT NOT NULL,
  Gender VARCHAR(255) NOT NULL CHECK (Gender IN ('Male', 'Female')),
  Income VARCHAR(255) NOT NULL,
  Segment VARCHAR(255) NOT NULL CHECK (Segment IN ('Small-Business-Premium', 'Corporate-New', 'Corporate-Regular', 'Home-Office-Regular', 'Consumer-Regular')),
  PRIMARY KEY (CID),
  UNIQUE (Email),
  UNIQUE (Phone)
);

CREATE TABLE Orders
(
  Odate DATE NOT NULL,
  Opriority VARCHAR(255) NOT NULL CHECK (Opriority IN ('Low', 'High', 'Critical', 'Medium')),
  TotalCost NUMERIC(10 ,2) NOT NULL,
  OID INT NOT NULL,
  CID INT NOT NULL,
  PRIMARY KEY (OID),
  FOREIGN KEY (CID) REFERENCES Customer(CID)
);

CREATE TABLE Product
(
  Pname VARCHAR(255) NOT NULL,
  Pcategory VARCHAR(255) NOT NULL CHECK (Pcategory IN ('OfficeSupplies', 'Technology', 'Furniture')),
  Psubcategory VARCHAR(255) NOT NULL,
  UnitPrice NUMERIC(10, 2) NOT NULL,
  UnitCost NUMERIC(10, 2) NOT NULL,
  Discount NUMERIC(3, 2) NOT NULL CHECK (Discount >= 0 AND Discount <= 1),
  Totalprice NUMERIC(10, 2) GENERATED ALWAYS AS (UnitPrice * (1 - Discount)) STORED,
  Benefit NUMERIC(10, 2) GENERATED ALWAYS AS (((UnitPrice * (1 - Discount)) - UnitCost) / NULLIF((UnitPrice * (1 - Discount)), 0)) STORED,
  PRIMARY KEY (Pname),
  CHECK (
    (Pcategory = 'OfficeSupplies' AND Psubcategory IN ('StorageAndOrganization', 'ScisoresAndRulersAndTrimmers', 'PensAndArtSupplies', 'RubberBands', 'Paper', 'BindersAndBindeaAccessories', 'Appliances', 'Envelopes', 'Labels')) OR
    (Pcategory = 'Technology' AND Psubcategory IN ('ComputerPeripheral', 'TelephonesAndCommunication', 'OfficeMachines')) OR
    (Pcategory = 'Furniture' AND Psubcategory IN ('Tables', 'OfficeFurnishings', 'Bookcases', 'ChairsAndChairmats'))
  )
);

CREATE TABLE OrderProduct
(
  Rating INT NOT NULL CHECK (Rating BETWEEN 1 AND 5),
  Feedback VARCHAR(255) NOT NULL CHECK (Feedback IN ('Bad', 'Good', 'Excellent', 'Average')),
  Oquantity INT NOT NULL,
  Ostatus VARCHAR(255) NOT NULL CHECK (Ostatus IN ('Shipped', 'PendingPayment', 'Processing', 'Delivered')),
  PaymentMethod VARCHAR(255) NOT NULL CHECK (PaymentMethod IN ('CreditCard', 'Wallet', 'Cash', 'DebitCard')),
  ShipCost NUMERIC(10, 2) NOT NULL,
  ShipMethod VARCHAR(255) NOT NULL CHECK (ShipMethod IN ('Standard', 'Express', 'SameDay')),
  ProductContainer VARCHAR(255) NOT NULL CHECK (ProductContainer IN ('LargeBox', 'SmallPack', 'BigPack', 'MediumBox', 'BigBubbleWrap', 'SmallBox')),
  ShipDate DATE NOT NULL,
  ShipMod VARCHAR(255) NOT NULL CHECK (ShipMod IN ('AirFreight', 'DeliveryTruck', 'AirMail')),
  OID INT NOT NULL,
  Pname VARCHAR(255) NOT NULL,
  PRIMARY KEY (OID, Pname),
  FOREIGN KEY (OID) REFERENCES Orders(OID),
  FOREIGN KEY (Pname) REFERENCES Product(Pname)
);

CREATE TABLE Address
(
  region VARCHAR(255) NOT NULL CHECK (Region IN ('Central', 'West', 'South', 'East', 'North')),
  ZipCode INT NOT NULL,
  ShipAddr VARCHAR(255) NOT NULL,
  City VARCHAR(255) NOT NULL,
  OID INT NOT NULL,
  Pname VARCHAR(255) NOT NULL,
  PRIMARY KEY (OID, Pname),
  FOREIGN KEY (OID, Pname) REFERENCES OrderProduct(OID, Pname)
);

CREATE OR REPLACE FUNCTION update_total_cost()
RETURNS TRIGGER AS $$
BEGIN
  -- Update the TotalCost in the Orders table
  UPDATE Orders
  SET TotalCost = (
    SELECT SUM(p.UnitPrice * op.Oquantity)
    FROM OrderProduct op
    JOIN Product p ON op.Pname = p.Pname
    WHERE op.OID = NEW.OID
  )
  WHERE OID = NEW.OID;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER UpdateTotalCost
AFTER INSERT OR UPDATE ON OrderProduct
FOR EACH ROW
EXECUTE FUNCTION update_total_cost();