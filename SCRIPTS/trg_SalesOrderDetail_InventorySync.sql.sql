USE AdventureWorks2019;
GO

IF OBJECT_ID('Sales.trg_SalesOrderDetail_InventorySync', 'TR') IS NOT NULL
    DROP TRIGGER Sales.trg_SalesOrderDetail_InventorySync;
GO

/*==============================================================
 TRIGGER: trg_SalesOrderDetail_InventorySync
 PURPOSE: Deduct sold quantity, log low-stock alerts,
          rollback if sold qty > available inventory
==============================================================*/
CREATE TRIGGER Sales.trg_SalesOrderDetail_InventorySync
ON Sales.SalesOrderDetail
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRAN;

        /* 1️⃣ Check if any product is oversold */
        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN Production.ProductInventory pi ON i.ProductID = pi.ProductID
            WHERE i.OrderQty > pi.Quantity
        )
        BEGIN
            THROW 50010, '❌ Order quantity exceeds available inventory — transaction rolled back.', 1;
        END

        /* 2️⃣ Deduct the OrderQty from inventory */
        UPDATE pi
        SET pi.Quantity = pi.Quantity - i.OrderQty
        FROM Production.ProductInventory pi
        JOIN inserted i ON pi.ProductID = i.ProductID;

        /* 3️⃣ Log low-stock alerts */
        INSERT INTO Automation.InventoryAlertLog (ProductID, ProductName, Quantity, ReorderPoint, AlertMessage)
        SELECT p.ProductID, p.Name, pi.Quantity, p.ReorderPoint,
               CONCAT('⚠ Low stock alert — Qty ', pi.Quantity, ' below reorder point ', p.ReorderPoint)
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

--TEST TRIGGER
--Pick a Product and Inventory Location

SELECT TOP 5 pi.ProductID, p.Name, pi.LocationID, pi.Quantity, p.ReorderPoint
FROM Production.ProductInventory pi
JOIN Production.Product p ON pi.ProductID = p.ProductID
ORDER BY pi.Quantity DESC;


----Valid Insert — Stock available
INSERT INTO Sales.SalesOrderDetail
(SalesOrderID, ProductID, SpecialOfferID, OrderQty, UnitPrice, UnitPriceDiscount, rowguid, ModifiedDate)
VALUES
(43659, 707, 1, 1, 100.00, 0, NEWID(), GETDATE());
PRINT '✅ Valid order inserted.';



--CHECKOUTPUT
SELECT * FROM Automation.InventoryAlertLog ORDER BY AlertDate DESC;
