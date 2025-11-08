
USE AdventureWorks2019;
GO

IF OBJECT_ID('Production.trg_Product_PriceAudit', 'TR') IS NOT NULL
    DROP TRIGGER Production.trg_Product_PriceAudit;
GO

/*===============================================================
 TRIGGER: trg_Product_PriceAudit
 PURPOSE: Audit price changes and flag > 20 % decreases
===============================================================*/
CREATE TRIGGER Production.trg_Product_PriceAudit
ON Production.Product
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Only run when ListPrice was updated
    IF NOT UPDATE(ListPrice)
        RETURN;

    DECLARE @UserName NVARCHAR(100) = SUSER_SNAME();

    /* 1️⃣ Log all price changes to ProductPriceAudit */
    INSERT INTO Automation.ProductPriceAudit
        (ProductID, OldPrice, NewPrice, ChangedBy, ChangeDate)
    SELECT
        d.ProductID,
        d.ListPrice AS OldPrice,
        i.ListPrice AS NewPrice,
        @UserName,
        GETDATE()
    FROM deleted d
    INNER JOIN inserted i ON d.ProductID = i.ProductID
    WHERE d.ListPrice <> i.ListPrice;

    /* 2️⃣ Flag price drops > 20 % into PriceReviewQueue */
    INSERT INTO Automation.PriceReviewQueue
        (ProductID, OldPrice, NewPrice, DropPercent, FlaggedBy, FlagDate)
    SELECT
        d.ProductID,
        d.ListPrice,
        i.ListPrice,
        ((d.ListPrice - i.ListPrice) / d.ListPrice) * 100 AS DropPercent,
        @UserName,
        GETDATE()
    FROM deleted d
    INNER JOIN inserted i ON d.ProductID = i.ProductID
    WHERE d.ListPrice > 0
      AND i.ListPrice < d.ListPrice
      AND ((d.ListPrice - i.ListPrice) / d.ListPrice) > 0.20;
END;
GO

PRINT '✅ Trigger trg_Product_PriceAudit created successfully.';
GO
---CREATE A TRIGGER
 USE AdventureWorks2019;
GO

IF OBJECT_ID('Production.trg_Product_PriceAudit', 'TR') IS NOT NULL
    DROP TRIGGER Production.trg_Product_PriceAudit;
GO

/*===============================================================
 TRIGGER: trg_Product_PriceAudit
 PURPOSE: Audit price changes and flag > 20 % decreases
===============================================================*/
CREATE TRIGGER Production.trg_Product_PriceAudit
ON Production.Product
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Only run when ListPrice was updated
    IF NOT UPDATE(ListPrice)
        RETURN;

    DECLARE @UserName NVARCHAR(100) = SUSER_SNAME();

    /* 1️⃣ Log all price changes to ProductPriceAudit */
    INSERT INTO Automation.ProductPriceAudit
        (ProductID, OldPrice, NewPrice, ChangedBy, ChangeDate)
    SELECT
        d.ProductID,
        d.ListPrice AS OldPrice,
        i.ListPrice AS NewPrice,
        @UserName,
        GETDATE()
    FROM deleted d
    INNER JOIN inserted i ON d.ProductID = i.ProductID
    WHERE d.ListPrice <> i.ListPrice;

    /* 2️⃣ Flag price drops > 20 % into PriceReviewQueue */
    INSERT INTO Automation.PriceReviewQueue
        (ProductID, OldPrice, NewPrice, DropPercent, FlaggedBy, FlagDate)
    SELECT
        d.ProductID,
        d.ListPrice,
        i.ListPrice,
        ((d.ListPrice - i.ListPrice) / d.ListPrice) * 100 AS DropPercent,
        @UserName,
        GETDATE()
    FROM deleted d
    INNER JOIN inserted i ON d.ProductID = i.ProductID
    WHERE d.ListPrice > 0
      AND i.ListPrice < d.ListPrice
      AND ((d.ListPrice - i.ListPrice) / d.ListPrice) > 0.20;
END;
GO

PRINT '✅ Trigger trg_Product_PriceAudit created successfully.';
GO


--TEST
SELECT TOP 1 ProductID, Name, ListPrice
FROM Production.Product
WHERE ListPrice > 0;


--Update with small change (< 20 %) – should only log audit
UPDATE Production.Product
SET ListPrice = ListPrice * 0.95  -- 5 % drop
WHERE ProductID = 707;



---Update with large drop (> 20 %) – should log audit + flag review
UPDATE Production.Product
SET ListPrice = ListPrice * 0.70  -- 30 % drop
WHERE ProductID = 707;

--CHECK OUTPUT
--AUDIT TABLE
SELECT * FROM Automation.ProductPriceAudit
ORDER BY ChangeDate DESC;


--CHECK OUPUT 
--Price Review Queue
SELECT * FROM Automation.PriceReviewQueue
ORDER BY FlagDate DESC;

