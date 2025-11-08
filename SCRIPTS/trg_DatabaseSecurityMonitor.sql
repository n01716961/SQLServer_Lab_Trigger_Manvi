USE AdventureWorks2019;
GO

/* ===============================================================
   Trigger Name : trg_SalesOrderDetail_InventorySync
   Author       : MANVI
   Task         : trg_DatabaseSecurityMonitor.sql
   Description  : Added safe transaction and error handling.
=============================================================== */
SELECT name, parent_class_desc, is_disabled
FROM sys.triggers
WHERE name = 'trg_DatabaseSecurityMonitor';



--
ALTER TABLE Person.Person ADD TestColumn INT NULL;
GO
ALTER TABLE Person.Person DROP COLUMN TestColumn;
GO


---DROP TABLE
CREATE TABLE dbo.TempDDLTest (ID INT);
GO

DROP TABLE dbo.TempDDLTest;
GO

--ALTER PROCEDURE
ALTER PROCEDURE dbo.uspGetEmployeeManagers @BusinessEntityID INT
AS
BEGIN
    SELECT BusinessEntityID, JobTitle
    FROM HumanResources.Employee
    WHERE BusinessEntityID = @BusinessEntityID;
END;
GO


--View all logged security events
SELECT EventLogID, EventType, ObjectName, ObjectType, LoginUser, EventTime
FROM Automation.DatabaseEventLog
ORDER BY EventTime DESC;
GO





