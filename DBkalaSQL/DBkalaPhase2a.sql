ALTER TABLE Customer
ADD CONSTRAINT chk_phone_length
CHECK (Phone >= 1000000000 AND Phone <= 9999999999);

CREATE OR REPLACE FUNCTION validate_email_format()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.Email !~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
    RAISE EXCEPTION 'Invalid email format: %', NEW.Email;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_email_format
BEFORE INSERT OR UPDATE ON Customer
FOR EACH ROW
EXECUTE FUNCTION validate_email_format();




ALTER TABLE Orders
ALTER COLUMN Odate SET DEFAULT CURRENT_DATE;

CREATE OR REPLACE FUNCTION validate_order_dates()
RETURNS TRIGGER AS $$
DECLARE
  order_date DATE;
BEGIN
  SELECT Odate INTO order_date FROM Orders WHERE OID = NEW.OID;

  IF NEW.ShipDate < order_date THEN
    RAISE EXCEPTION 'ShipDate (%s) cannot be before OrderDate (%s)', NEW.ShipDate, order_date;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_ship_date
BEFORE INSERT OR UPDATE ON OrderProduct
FOR EACH ROW
EXECUTE FUNCTION validate_order_dates();




CREATE OR REPLACE FUNCTION validate_status_transition()
RETURNS TRIGGER AS $$
DECLARE
  valid_transitions JSONB;
BEGIN
  valid_transitions = '{
    "Processing": ["PendingPayment"],
    "PendingPayment": ["Shipped"],
    "Shipped": ["Delivered"],
    "Delivered": []
  }'::JSONB;

  IF NOT (NEW.Ostatus = OLD.Ostatus OR NEW.Ostatus = ANY (valid_transitions ->> OLD.Ostatus)) THEN
    RAISE EXCEPTION 'Invalid status transition: % -> %', OLD.Ostatus, NEW.Ostatus;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_status_transition
BEFORE UPDATE ON OrderProduct
FOR EACH ROW
WHEN (OLD.Ostatus IS DISTINCT FROM NEW.Ostatus)
EXECUTE FUNCTION validate_status_transition();




CREATE OR REPLACE FUNCTION validate_order_priority()
RETURNS TRIGGER AS $$
DECLARE
  customer_segment VARCHAR(255);
  customer_income VARCHAR(255);
BEGIN
  SELECT Segment, Income INTO customer_segment, customer_income
  FROM Customer
  WHERE CID = NEW.CID;

  IF customer_segment = 'Small-Business-Premium' AND customer_income = 'Low' AND NEW.Opriority = 'Critical' THEN
    RAISE EXCEPTION 'Customers with Small-Business-Premium and Low income cannot have Critical order priority.';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_order_priority
BEFORE INSERT OR UPDATE ON Orders
FOR EACH ROW
EXECUTE FUNCTION validate_order_priority();




CREATE OR REPLACE FUNCTION validate_shipping_method()
RETURNS TRIGGER AS $$
BEGIN
 
  IF NEW.ProductContainer = 'BigPack' AND NEW.ShipMod IN ('AirFreight', 'AirMail') THEN
    RAISE EXCEPTION 'BigPack cannot be shipped via AirFreight or AirMail.';
  END IF;

  IF NEW.ProductContainer IN ('LargeBox', 'MediumBox', 'SmallBox') AND NEW.ShipMod = 'DeliveryTruck' THEN
    RAISE EXCEPTION 'Boxes (LargeBox, MediumBox, SmallBox) cannot be shipped via DeliveryTruck.';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_shipping_method
BEFORE INSERT OR UPDATE ON OrderProduct
FOR EACH ROW
EXECUTE FUNCTION validate_shipping_method();




CREATE OR REPLACE FUNCTION validate_wallet_transaction()
RETURNS TRIGGER AS $$
DECLARE
  wallet_balance NUMERIC(10, 2);
  transaction_count INT;
BEGIN
  
  IF NEW.PaymentMethod = 'Wallet' THEN
    
    SELECT COUNT(*)
    INTO transaction_count
    FROM History
    WHERE CID = NEW.CID AND Date = (SELECT Odate FROM Orders WHERE OID = NEW.OID);

    -- بررسی وجود دو تراکنش متناظر
    IF transaction_count != 2 THEN
      RAISE EXCEPTION 'For wallet payments, exactly 2 transactions must be registered in History for CID % on the order date.', NEW.CID;
    END IF;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER check_wallet_transaction
AFTER INSERT OR UPDATE ON OrderProduct
FOR EACH ROW
EXECUTE FUNCTION validate_wallet_transaction();




CREATE OR REPLACE FUNCTION validate_wallet_debt()
RETURNS TRIGGER AS $$
DECLARE
  total_debt NUMERIC(10, 2);
BEGIN
  
  SELECT Balance
  INTO total_debt
  FROM Wallet
  WHERE CID = NEW.CID;

  IF total_debt < 0 AND ABS(total_debt) > (SELECT DeptCeiling FROM Wallet WHERE CID = NEW.CID) THEN
    RAISE EXCEPTION 'Wallet debt (%s) exceeds the allowed debt ceiling (%s) for CID %s.',
      ABS(total_debt), (SELECT DeptCeiling FROM Wallet WHERE CID = NEW.CID), NEW.CID;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER check_wallet_debt
AFTER INSERT OR UPDATE ON Wallet
FOR EACH ROW
EXECUTE FUNCTION validate_wallet_debt();




ALTER TABLE Branch
ALTER COLUMN Manager SET NOT NULL;


ALTER TABLE Branch
ADD CONSTRAINT unique_manager UNIQUE (Manager);


CREATE OR REPLACE FUNCTION validate_branch_manager()
RETURNS TRIGGER AS $$
BEGIN
  
  IF NEW.Manager IS NULL THEN
    RAISE EXCEPTION 'Each branch must have a manager.';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER check_branch_manager
BEFORE INSERT OR UPDATE ON Branch
FOR EACH ROW
EXECUTE FUNCTION validate_branch_manager();




ALTER TABLE OrderProduct
DROP CONSTRAINT FK_Branch_Name;

ALTER TABLE OrderProduct
ADD CONSTRAINT FK_Branch_Name
FOREIGN KEY (Name) REFERENCES Branch(Name) 
ON DELETE SET NULL;


ALTER TABLE Address
DROP CONSTRAINT FK_Address_Branch_Name;

ALTER TABLE Address
ADD CONSTRAINT FK_Address_Branch_Name
FOREIGN KEY (Name) REFERENCES Branch(Name) 
ON DELETE SET NULL;

CREATE OR REPLACE FUNCTION delete_customer_data()
RETURNS TRIGGER AS $$
DECLARE
  customer_orders_count INT;
BEGIN
  
  SELECT COUNT(*)
  INTO customer_orders_count
  FROM OrderProduct op
  JOIN Orders o ON op.OID = o.OID
  WHERE o.CID = (SELECT CID FROM Orders WHERE OID = OLD.OID)
    AND op.Name IS NOT NULL;

  
  IF customer_orders_count = 0 THEN
    DELETE FROM Customer WHERE CID = (SELECT CID FROM Orders WHERE OID = OLD.OID);
  END IF;

  RETURN OLD;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER cascade_delete_customer
AFTER DELETE ON Branch
FOR EACH ROW
EXECUTE FUNCTION delete_customer_data();