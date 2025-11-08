# SQL Server Development – Advanced Database Programming: Triggers, Events, and Business Rule Enforcement


**Name:** Manvi  
**Student ID:** N01716961  
**Course:** SQL Server Development  
**Professor:** Vitalii Bohudskyi  
**College:** Humber College  
**Date:** November 2025  

---

##  **Lab Overview**
This lab focuses on designing and implementing **T-SQL triggers** in the AdventureWorks2019 database to enforce business rules, automate auditing, and maintain data integrity.  
Each trigger was developed using SQL Server Management Studio (SSMS) and tested through simulated operations to verify behavior, transaction safety, and logging accuracy.

---

##  **Project Structure**

SQLServer_Lab_Triggers_YuvrajSingh/
┣ 📂 scripts
┃ ┣ LabSetup_AutomationSchema.sql
┃ ┣ trg_SalesOrderDetail_DiscountCheck.sql
┃ ┣ trg_PurchaseOrderHeader_Validation.sql
┃ ┣ trg_Product_PriceAudit.sql
┃ ┣ trg_SalesOrderDetail_InventorySync.sql
┃ ┣ trg_Employee_TerminationAudit.sql
┃ ┣ trg_DatabaseSecurityMonitor.sql
┃ ┗ Task8_OptimizedTriggers.sql
┣ 📂 screenshots
┃ ┣ Task2_DiscountCheck.png
┃ ┣ Task3_PurchaseValidation.png
┃ ┣ Task4_PriceAudit.png
┃ ┣ Task5_InventorySync.png
┃ ┣ Task6_TerminationAudit.png
┃ ┣ Task7_SecurityMonitor.png
┃ ┗ SummaryVerification.png
┣ 📂 report
┃ ┗ TriggerLab_Report_YuvrajSingh.pdf
┗ README.md





---

##  **Learning Objectives**
- Create and implement **DML and DDL triggers** to automate data validation and enforce business rules.  
- Develop **audit mechanisms** for tracking all data modifications.  
- Apply **transaction handling** with `BEGIN TRAN`, `COMMIT`, `ROLLBACK`, and `TRY…CATCH` blocks.  
- Ensure **non-recursive trigger execution** to prevent cascading issues.  
- Monitor schema-level changes using **DDL triggers**.  

---

##  **Trigger Summary**

| Task | Trigger Name | Description | Deliverable |
|------|---------------|--------------|--------------|
| 1 | _Setup_ | Created `Automation` schema and 5 logging tables | `LabSetup_AutomationSchema.sql` |
| 2 | `trg_SalesOrderDetail_DiscountCheck` | Enforces discount ≤ 30% (unless Sales Manager) | `trg_SalesOrderDetail_DiscountCheck.sql` |
| 3 | `trg_PurchaseOrderHeader_Validation` | Validates Freight, TaxAmt, and OrderDate | `trg_PurchaseOrderHeader_Validation.sql` |
| 4 | `trg_Product_PriceAudit` | Logs product price updates and >20% price drops | `trg_Product_PriceAudit.sql` |
| 5 | `trg_SalesOrderDetail_InventorySync` | Syncs sales quantity with inventory | `trg_SalesOrderDetail_InventorySync.sql` |
| 6 | `trg_Employee_TerminationAudit` | Logs employee deletions, prevents active deletions | `trg_Employee_TerminationAudit.sql` |
| 7 | `trg_DatabaseSecurityMonitor` | Logs all ALTER/DROP/PROCEDURE events | `trg_DatabaseSecurityMonitor.sql` |
| 8 | _Optimization_ | Adds `SET NOCOUNT ON` and transaction handling | `Task8_OptimizedTriggers.sql` |

---

##  **Testing and Verification**
- Each trigger was executed using sample `INSERT`, `UPDATE`, or `DELETE` test cases.
- Logging tables within the `Automation` schema recorded the triggered events correctly.
- Screenshots of outputs are included in `/screenshots/`.
- A summary verification query confirmed all triggers and log tables were functional.

---

##  **Performance and Optimization**
- Added `SET NOCOUNT ON` to all triggers to improve performance.
- Used `TRY…CATCH` with `ROLLBACK` to maintain data consistency.
- Prevented recursive trigger execution by using conditional checks.
- Indexed audit tables for faster retrieval.

---

##  **Deliverables**
-  All SQL scripts (`.sql`)
-  Screenshot evidence of successful execution
-  PDF report (`TriggerLab_Report_YuvrajSingh.pdf`)
- README.md (this file)

---

**GitHub Repository**
All files and folders are uploaded to the following public repository:

🔗 [GitHub Repository Link](https://github.com/n01716961/SQLServer_Lab_Trigger_Manvi)

---

## 🧾 **Acknowledgment**
This project was completed individually by Yuvraj Singh as part of the Humber College **SQL Server Development** course under the guidance of **Professor Dwayne Sybbliss**.

---

## 🏁 **End of Report**
