USE AdventureWorks2019;
GO

/* ---------------------------------------------------------
   Ensure the Automation schema exists
--------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Automation')
    EXEC('CREATE SCHEMA Automation');
GO

/* ---------------------------------------------------------
   Drop old objects for re-run safety
--------------------------------------------------------- */
IF OBJECT_ID('Automation.InventoryAlertLog', 'U') IS NOT NULL
    DROP TABLE Automation.InventoryAlertLog;
IF OBJECT_ID('Sales.trg_SalesOrderDetail_InventorySync', 'TR') IS NOT NULL
    DROP TRIGGER Sales.trg_SalesOrderDetail_InventorySync;
GO

/* ---------------------------------------------------------
   Create Inventory Alert Log table
--------------------------------------------------------- */
CREATE TABLE Automation.InventoryAlertLog (
    AlertID        INT IDENTITY(1,1) PRIMARY KEY,
    ProductID      INT NOT NULL,
    ProductName    NVARCHAR(100),
    LocationID     SMALLINT,
    Quantity       INT,
    ReorderPoint   INT,
    AlertMessage   NVARCHAR(255),
    AlertDate      DATETIME DEFAULT GETDATE()
);
GO

PRINT '✅ Automation.InventoryAlertLog table created successfully.';






USE AdventureWorks2019;
GO

CREATE TRIGGER Sales.trg_SalesOrderDetail_InventorySync
ON Sales.SalesOrderDetail
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRAN;

        /* 1️⃣ Check if order qty > available inventory */
        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN Production.ProductInventory pi ON i.ProductID = pi.ProductID
            WHERE i.OrderQty > pi.Quantity
        )
        BEGIN
            THROW 50020, '❌ Order quantity exceeds available inventory — transaction rolled back.', 1;
        END

        /* 2️⃣ Deduct ordered qty from inventory */
        UPDATE pi
        SET pi.Quantity = pi.Quantity - i.OrderQty
        FROM Production.ProductInventory pi
        JOIN inserted i ON pi.ProductID = i.ProductID;

        /* 3️⃣ Log low-stock alerts */
        INSERT INTO Automation.InventoryAlertLog
              (ProductID, ProductName, LocationID, Quantity, ReorderPoint, AlertMessage)
        SELECT
            p.ProductID,
            p.Name,
            pi.LocationID,
            pi.Quantity,
            p.ReorderPoint,
            CONCAT('⚠ Low stock alert — Qty ', pi.Quantity,
                   ' below reorder point ', p.ReorderPoint)
        FROM Production.ProductInventory pi
        JOIN Production.Product p ON pi.ProductID = p.ProductID
        WHERE pi.Quantity < p.ReorderPoint;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        ROLLBACK TRAN;
        THROW;
    END CATCH
END;
GO

PRINT '✅ Trigger trg_SalesOrderDetail_InventorySync created successfully.';
GO

---test the trigger
SELECT TOP 5 pi.ProductID, p.Name, pi.Quantity, p.ReorderPoint, pi.LocationID
FROM Production.ProductInventory pi
JOIN Production.Product p ON pi.ProductID = p.ProductID
WHERE pi.Quantity > 0
ORDER BY pi.Quantity ASC;



----
SELECT TOP 5 BusinessEntityID, JobTitle
FROM HumanResources.Employee;
