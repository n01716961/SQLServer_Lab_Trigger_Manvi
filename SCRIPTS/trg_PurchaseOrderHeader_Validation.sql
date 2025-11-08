USE AdventureWorks2019;
GO

IF OBJECT_ID('Automation.OrderErrorLog', 'U') IS NOT NULL
    DROP TABLE Automation.OrderErrorLog;
GO

CREATE TABLE Automation.OrderErrorLog (
    LogID       INT IDENTITY(1,1) PRIMARY KEY,
    OrderID     INT NULL,
    ErrorMsg    NVARCHAR(255),
    CreatedDate DATETIME DEFAULT GETDATE()
);
GO
PRINT '✅ Table Automation.OrderErrorLog created successfully.';


---Create the Trigger Script


USE AdventureWorks2019;
GO

IF OBJECT_ID('Purchasing.trg_PurchaseOrderHeader_Validation', 'TR') IS NOT NULL
    DROP TRIGGER Purchasing.trg_PurchaseOrderHeader_Validation;
GO

/*============================================================
 TRIGGER: trg_PurchaseOrderHeader_Validation
 PURPOSE: Validate OrderDate, Freight, TaxAmt before insert
============================================================*/
CREATE TRIGGER Purchasing.trg_PurchaseOrderHeader_Validation
ON Purchasing.PurchaseOrderHeader
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @InvalidCount INT;

    -- 1️⃣  Log invalid rows to Automation.OrderErrorLog
    INSERT INTO Automation.OrderErrorLog (OrderID, ErrorMsg)
    SELECT NULL,
           CASE 
               WHEN i.OrderDate > CAST(GETDATE() AS DATE)
                    THEN 'OrderDate cannot be in the future.'
               WHEN i.Freight <= 0
                    THEN 'Freight must be greater than zero.'
               WHEN i.TaxAmt <= 0
                    THEN 'TaxAmt must be greater than zero.'
               ELSE 'Unknown validation error.'
           END
    FROM inserted i
    WHERE i.OrderDate > CAST(GETDATE() AS DATE)
       OR i.Freight <= 0
       OR i.TaxAmt <= 0;

    -- 2️⃣  Count invalid rows
    SELECT @InvalidCount = COUNT(*)
    FROM inserted
    WHERE OrderDate > CAST(GETDATE() AS DATE)
       OR Freight <= 0
       OR TaxAmt <= 0;

    -- 3️⃣  If no invalid rows, insert valid rows
    IF @InvalidCount = 0
    BEGIN
        INSERT INTO Purchasing.PurchaseOrderHeader
            (RevisionNumber, Status, EmployeeID, VendorID, ShipMethodID,
             OrderDate, ShipDate, SubTotal, TaxAmt, Freight, ModifiedDate)
        SELECT i.RevisionNumber, i.Status, i.EmployeeID, i.VendorID, i.ShipMethodID,
               i.OrderDate, i.ShipDate, i.SubTotal, i.TaxAmt, i.Freight, GETDATE()
        FROM inserted i;
        PRINT '✅ Valid purchase order inserted successfully.';
    END
    ELSE
    BEGIN
        PRINT '❌ Purchase order validation failed — order not inserted. Logged in Automation.OrderErrorLog.';
    END
END;
GO

PRINT '✅ Trigger trg_PurchaseOrderHeader_Validation created successfully.';
GO


INSERT INTO Purchasing.PurchaseOrderHeader
(RevisionNumber, Status, EmployeeID, VendorID, ShipMethodID,
 OrderDate, ShipDate, SubTotal, TaxAmt, Freight, ModifiedDate)
VALUES
(1, 2, 261, 1500, 5, GETDATE(), GETDATE(), 5000, 150, 100, GETDATE());


SELECT LogID, ErrorMsg, CreatedDate
FROM Automation.OrderErrorLog
ORDER BY CreatedDate DESC;
