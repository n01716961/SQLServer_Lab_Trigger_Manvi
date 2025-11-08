USE AdventureWorks2019;
GO

/* ===============================================================
   TASK 8 – TRANSACTION HANDLING AND OPTIMIZATION
   Added BEGIN TRAN / COMMIT / ROLLBACK and TRY…CATCH logic
   to all DML triggers for atomic execution and error safety.
   Also added SET NOCOUNT ON and disabled recursive triggers.
=============================================================== */

/* ---------------------------------------------------------------
   GLOBAL SETTING – Prevent Recursive or Nested Trigger Execution
--------------------------------------------------------------- */
ALTER DATABASE AdventureWorks2019 SET RECURSIVE_TRIGGERS OFF;
GO
EXEC sp_configure 'nested triggers', 0;
RECONFIGURE;
GO

SELECT name, parent_class_desc, is_disabled, create_date
FROM sys.triggers
WHERE name LIKE 'trg_%';



/* ===============================================================
   TRIGGER 2 – Sales.SalesOrderDetail Discount Validation
=============================================================== */
IF OBJECT_ID('Sales.trg_SalesOrderDetail_DiscountCheck', 'TR') IS NOT NULL
    DROP TRIGGER Sales.trg_SalesOrderDetail_DiscountCheck;
GO

CREATE TRIGGER Sales.trg_SalesOrderDetail_DiscountCheck
ON Sales.SalesOrderDetail
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN Sales.SalesPerson sp ON i.SalesPersonID = sp.BusinessEntityID
            JOIN HumanResources.Employee e ON sp.BusinessEntityID = e.BusinessEntityID
            WHERE i.UnitPriceDiscount > 0.30 AND e.JobTitle <> 'Sales Manager'
        )
        BEGIN
            INSERT INTO Automation.DiscountViolationLog
                (SalesOrderID, ProductID, DiscountPercent, AttemptedBy, ViolationDate)
            SELECT i.SalesOrderID, i.ProductID, i.UnitPriceDiscount, SUSER_SNAME(), GETDATE()
            FROM inserted i;

            THROW 50050, '❌ Discount violation — transaction rolled back.', 1;
        END

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        PRINT '⚠ Trigger Error in DiscountCheck: ' + ERROR_MESSAGE();
    END CATCH
END;
GO


/* ===============================================================
   TRIGGER 3 – Purchasing.PurchaseOrderHeader Validation
=============================================================== */
IF OBJECT_ID('Purchasing.trg_PurchaseOrderHeader_Validation', 'TR') IS NOT NULL
    DROP TRIGGER Purchasing.trg_PurchaseOrderHeader_Validation;
GO

CREATE TRIGGER Purchasing.trg_PurchaseOrderHeader_Validation
ON Purchasing.PurchaseOrderHeader
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (
            SELECT 1 FROM inserted
            WHERE OrderDate > GETDATE() OR Freight <= 0 OR TaxAmt <= 0
        )
        BEGIN
            INSERT INTO Automation.OrderErrorLog
                (OrderID, ErrorMessage, LoggedDate)
            SELECT PurchaseOrderID,
                   'Invalid Purchase Order data — Freight/Tax/Date rule violated.',
                   GETDATE()
            FROM inserted;

            THROW 50060, '❌ Purchase order validation failed — rollback.', 1;
        END

        INSERT INTO Purchasing.PurchaseOrderHeader
        SELECT * FROM inserted;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        PRINT '⚠ Trigger Error in PurchaseOrderHeader_Validation: ' + ERROR_MESSAGE();
    END CATCH
END;
GO


/* ===============================================================
   TRIGGER 4 – Production.Product Price Audit and Review
=============================================================== */
IF OBJECT_ID('Production.trg_Product_PriceAudit', 'TR') IS NOT NULL
    DROP TRIGGER Production.trg_Product_PriceAudit;
GO

CREATE TRIGGER Production.trg_Product_PriceAudit
ON Production.Product
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF UPDATE(ListPrice)
        BEGIN
            INSERT INTO Automation.ProductPriceAudit
                (ProductID, OldPrice, NewPrice, ModifiedDate, ModifiedBy)
            SELECT d.ProductID, d.ListPrice, i.ListPrice, GETDATE(), SUSER_SNAME()
            FROM deleted d
            JOIN inserted i ON d.ProductID = i.ProductID;

            INSERT INTO Automation.PriceReviewQueue
                (ProductID, OldPrice, NewPrice, ReviewReason, CreatedDate)
            SELECT d.ProductID, d.ListPrice, i.ListPrice,
                   'Price decrease > 20% requires manager review.', GETDATE()
            FROM deleted d
            JOIN inserted i ON d.ProductID = i.ProductID
            WHERE (d.ListPrice - i.ListPrice) / d.ListPrice > 0.20;
        END

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        PRINT '⚠ Trigger Error in Product_PriceAudit: ' + ERROR_MESSAGE();
    END CATCH
END;
GO


/* ===============================================================
   TRIGGER 5 – Sales.SalesOrderDetail Inventory Synchronization
=============================================================== */
IF OBJECT_ID('Sales.trg_SalesOrderDetail_InventorySync', 'TR') IS NOT NULL
    DROP TRIGGER Sales.trg_SalesOrderDetail_InventorySync;
GO

CREATE TRIGGER Sales.trg_SalesOrderDetail_InventorySync
ON Sales.SalesOrderDetail
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN Production.ProductInventory pi ON i.ProductID = pi.ProductID
            WHERE i.OrderQty > pi.Quantity
        )
        BEGIN
            THROW 50070, '❌ Order quantity exceeds available inventory.', 1;
        END

        UPDATE pi
        SET pi.Quantity = pi.Quantity - i.OrderQty
        FROM Production.ProductInventory pi
        JOIN inserted i ON pi.ProductID = i.ProductID;

        INSERT INTO Automation.InventoryAlertLog
            (ProductID, ProductName, LocationID, Quantity, ReorderPoint, AlertMessage)
        SELECT p.ProductID, p.Name, pi.LocationID, pi.Quantity, p.ReorderPoint,
               CONCAT('⚠ Low stock alert — Qty ', pi.Quantity,
                      ' below reorder point ', p.ReorderPoint)
        FROM Production.ProductInventory pi
        JOIN Production.Product p ON
