CREATE TABLE Branch
(
  Name VARCHAR(255) NOT NULL,
  AmountOfSale INT NOT NULL,
  Address VARCHAR(255) NOT NULL,
  Manager VARCHAR(255) NOT NULL,
  PhoneNumber INT NOT NULL,
  PRIMARY KEY (Name)
);


ALTER TABLE OrderProduct
ADD COLUMN Name VARCHAR(255) NOT NULL,
ADD CONSTRAINT FK_Branch_Name FOREIGN KEY (Name) REFERENCES Branch(Name);


ALTER TABLE OrderProduct
DROP CONSTRAINT orderproduct_pkey CASCADE;

ALTER TABLE OrderProduct
ADD PRIMARY KEY (OID, Pname, Name);

ALTER TABLE OrderProduct
ADD CONSTRAINT orderproduct_oid_pname_unique UNIQUE (OID, Pname);

ALTER TABLE Address
ADD CONSTRAINT address_oid_pname_fkey FOREIGN KEY (OID, Pname) REFERENCES OrderProduct(OID, Pname);


ALTER TABLE Address
ADD COLUMN Name VARCHAR(255) NOT NULL,
ADD CONSTRAINT FK_Address_Branch_Name FOREIGN KEY (Name) REFERENCES Branch(Name);


ALTER TABLE Address
DROP CONSTRAINT address_pkey ;

ALTER TABLE Address
ADD PRIMARY KEY (OID, Pname, Name);

ALTER TABLE Address
ADD CONSTRAINT address_oid_pname_unique UNIQUE (OID, Pname);

CREATE OR REPLACE FUNCTION update_amount_of_sale()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE Branch
  SET AmountOfSale = (
    SELECT SUM(Oquantity)
    FROM OrderProduct
    WHERE Name = NEW.Name
  )
  WHERE Name = NEW.Name;
 
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_amount_of_sale
AFTER INSERT OR UPDATE ON OrderProduct
FOR EACH ROW
EXECUTE FUNCTION update_amount_of_sale();