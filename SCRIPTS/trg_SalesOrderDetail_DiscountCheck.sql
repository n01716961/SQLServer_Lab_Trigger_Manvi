   USE AdventureWorks2019;
GO

-- Drop the trigger if it already exists
IF OBJECT_ID('Sales.trg_SalesOrderDetail_DiscountCheck', 'TR') IS NOT NULL
    DROP TRIGGER Sales.trg_SalesOrderDetail_DiscountCheck;
GO

/*=================================================================
   TRIGGER: trg_SalesOrderDetail_DiscountCheck
   PURPOSE: Prevent discounts over 30% unless Sales Manager
=================================================================*/
CREATE TRIGGER Sales.trg_SalesOrderDetail_DiscountCheck
ON Sales.SalesOrderDetail
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRAN;

        -- Check for discount violations
        IF EXISTS (
            SELECT 1
            FROM inserted i
            INNER JOIN Sales.SalesOrderHeader h
                ON i.SalesOrderID = h.SalesOrderID
            INNER JOIN Sales.SalesPerson sp
                ON h.SalesPersonID = sp.BusinessEntityID
            INNER JOIN HumanResources.Employee e
                ON sp.BusinessEntityID = e.BusinessEntityID
            WHERE i.UnitPriceDiscount > 0.30
              AND e.JobTitle NOT LIKE '%Sales Manager%'
        )
        BEGIN
            -- Log violation
            INSERT INTO Automation.DiscountViolationLog
                (SalesOrderID, SalesPersonID, DiscountPct, ViolationMsg)
            SELECT h.SalesOrderID, h.SalesPersonID, i.UnitPriceDiscount,
                   'Discount exceeds 30% for non-Sales Manager'
            FROM inserted i
            INNER JOIN Sales.SalesOrderHeader h
                ON i.SalesOrderID = h.SalesOrderID
            INNER JOIN Sales.SalesPerson sp
                ON h.SalesPersonID = sp.BusinessEntityID
            INNER JOIN HumanResources.Employee e
                ON sp.BusinessEntityID = e.BusinessEntityID
            WHERE i.UnitPriceDiscount > 0.30
              AND e.JobTitle NOT LIKE '%Sales Manager%';

            -- Rollback and raise error
            THROW 50001, 'Discount limit violation — transaction rolled back.', 1;
        END

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        ROLLBACK TRAN;
        THROW;
    END CATCH
END;
GO

PRINT '✅ Trigger trg_SalesOrderDetail_DiscountCheck created successfully.';
GO


----TEST
SELECT TOP 5 h.SalesOrderID, h.SalesPersonID, e.JobTitle
FROM Sales.SalesOrderHeader h
JOIN Sales.SalesPerson sp ON h.SalesPersonID = sp.BusinessEntityID
JOIN HumanResources.Employee e ON sp.BusinessEntityID = e.BusinessEntityID
WHERE e.JobTitle NOT LIKE '%Manager%';


