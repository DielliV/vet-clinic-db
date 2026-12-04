/* =====================================================================
   03_logic.sql  -  Views, procedures, report queries for VetClinic
   Contents:
     A. 2 views
     B. CRUD procedures for Owners
     C. 1 business procedure (transaction + TRY...CATCH)
     D. 5 report queries
     E. EXEC demo calls (one is expected to fail)
   ===================================================================== */

USE VetClinic;
GO

/* =========================== A. VIEWS =========================== */

/* View 1: every visit with pet, owner and vet names */
CREATE OR ALTER VIEW dbo.vw_VisitDetails
AS
SELECT  v.VisitId,
        v.VisitDate,
        v.Status,
        v.Reason,
        p.Name                          AS PetName,
        s.Name                          AS Species,
        o.FirstName + N' ' + o.LastName AS OwnerName,
        vt.FirstName + N' ' + vt.LastName AS VetName
FROM dbo.Visits  v
JOIN dbo.Pets    p  ON p.PetId     = v.PetId
JOIN dbo.Species s  ON s.SpeciesId = p.SpeciesId
JOIN dbo.Owners  o  ON o.OwnerId   = p.OwnerId
JOIN dbo.Vets    vt ON vt.VetId    = v.VetId;
GO

/* View 2: invoices with the owner who has to pay */
CREATE OR ALTER VIEW dbo.vw_InvoiceSummary
AS
SELECT  i.InvoiceId,
        i.IssuedDate,
        i.TotalAmount,
        i.IsPaid,
        o.OwnerId,
        o.FirstName + N' ' + o.LastName AS OwnerName,
        o.Email,
        p.Name                          AS PetName
FROM dbo.Invoices i
JOIN dbo.Visits   v ON v.VisitId = i.VisitId
JOIN dbo.Pets     p ON p.PetId   = v.PetId
JOIN dbo.Owners   o ON o.OwnerId = p.OwnerId;
GO

/* ====================== B. CRUD FOR OWNERS ====================== */

/* CREATE */
CREATE OR ALTER PROCEDURE dbo.usp_Owner_Create
    @FirstName NVARCHAR(50),
    @LastName  NVARCHAR(50),
    @Email     NVARCHAR(100),
    @Phone     NVARCHAR(20),
    @OwnerId   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Owners WHERE Email = @Email)
        THROW 50001, 'An owner with this email already exists.', 1;

    INSERT INTO dbo.Owners (FirstName, LastName, Email, Phone)
    VALUES (@FirstName, @LastName, @Email, @Phone);

    SET @OwnerId = SCOPE_IDENTITY();
END
GO

/* READ */
CREATE OR ALTER PROCEDURE dbo.usp_Owner_GetById
    @OwnerId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Owners WHERE OwnerId = @OwnerId)
        THROW 50002, 'Owner not found.', 1;

    SELECT OwnerId, FirstName, LastName, Email, Phone, CreatedAt
    FROM dbo.Owners
    WHERE OwnerId = @OwnerId;
END
GO

/* UPDATE */
CREATE OR ALTER PROCEDURE dbo.usp_Owner_Update
    @OwnerId   INT,
    @FirstName NVARCHAR(50),
    @LastName  NVARCHAR(50),
    @Email     NVARCHAR(100),
    @Phone     NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Owners WHERE OwnerId = @OwnerId)
        THROW 50002, 'Owner not found.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Owners WHERE Email = @Email AND OwnerId <> @OwnerId)
        THROW 50001, 'Another owner already uses this email.', 1;

    UPDATE dbo.Owners
    SET FirstName = @FirstName,
        LastName  = @LastName,
        Email     = @Email,
        Phone     = @Phone
    WHERE OwnerId = @OwnerId;
END
GO

/* DELETE */
CREATE OR ALTER PROCEDURE dbo.usp_Owner_Delete
    @OwnerId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Owners WHERE OwnerId = @OwnerId)
        THROW 50002, 'Owner not found.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Pets WHERE OwnerId = @OwnerId)
        THROW 50003, 'Cannot delete an owner who still has pets.', 1;

    DELETE FROM dbo.Owners WHERE OwnerId = @OwnerId;
END
GO

/* ================== C. BUSINESS PROCEDURE ======================= */
/* Creates an invoice for a visit. Business rules:
     - the visit must exist and be Completed (cancelled/scheduled visits cannot be invoiced)
     - a visit can have only one invoice
     - the total = SUM(Quantity * UnitPrice) of the visit's treatments
   Everything runs in one transaction; on any error it is rolled back. */
CREATE OR ALTER PROCEDURE dbo.usp_CreateInvoiceForVisit
    @VisitId   INT,
    @InvoiceId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @Status NVARCHAR(20);
        DECLARE @Total  DECIMAL(10,2);

        SELECT @Status = Status
        FROM dbo.Visits WITH (UPDLOCK, HOLDLOCK)
        WHERE VisitId = @VisitId;

        IF @Status IS NULL
            THROW 50010, 'Visit does not exist.', 1;

        IF @Status <> 'Completed'
            THROW 50011, 'Only completed visits can be invoiced.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Invoices WHERE VisitId = @VisitId)
            THROW 50012, 'This visit already has an invoice.', 1;

        SELECT @Total = SUM(Quantity * UnitPrice)
        FROM dbo.VisitTreatments
        WHERE VisitId = @VisitId;

        IF @Total IS NULL
            THROW 50013, 'This visit has no treatments to invoice.', 1;

        INSERT INTO dbo.Invoices (VisitId, TotalAmount)
        VALUES (@VisitId, @Total);

        SET @InvoiceId = SCOPE_IDENTITY();

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;   -- re-raise the original error to the caller
    END CATCH
END
GO

/* ====================== D. REPORT QUERIES ======================= */

/* R1. Question: How many pets does each owner have (including owners with none)?
       Uses: LEFT JOIN + GROUP BY */
SELECT  o.OwnerId,
        o.FirstName + N' ' + o.LastName AS OwnerName,
        COUNT(p.PetId)                  AS PetCount
FROM dbo.Owners o
LEFT JOIN dbo.Pets p ON p.OwnerId = o.OwnerId
GROUP BY o.OwnerId, o.FirstName, o.LastName
ORDER BY PetCount DESC, OwnerName;
GO

/* R2. Question: Which vets earned more than 100 from completed visits, and how much?
       Uses: JOIN + GROUP BY + HAVING */
SELECT  vt.VetId,
        vt.FirstName + N' ' + vt.LastName AS VetName,
        COUNT(DISTINCT v.VisitId)         AS CompletedVisits,
        SUM(t.Quantity * t.UnitPrice)     AS Revenue
FROM dbo.Vets vt
JOIN dbo.Visits v          ON v.VetId   = vt.VetId
JOIN dbo.VisitTreatments t ON t.VisitId = v.VisitId
WHERE v.Status = 'Completed'
GROUP BY vt.VetId, vt.FirstName, vt.LastName
HAVING SUM(t.Quantity * t.UnitPrice) > 100
ORDER BY Revenue DESC;
GO

/* R3. Question: Which invoices are unpaid and for how many days?
       Uses: view (JOIN inside) + DATEDIFF */
SELECT  InvoiceId,
        OwnerName,
        Email,
        PetName,
        TotalAmount,
        IssuedDate,
        DATEDIFF(DAY, IssuedDate, CAST(GETDATE() AS DATE)) AS DaysOutstanding
FROM dbo.vw_InvoiceSummary
WHERE IsPaid = 0
ORDER BY DaysOutstanding DESC;
GO

/* R4. Question: Which treatments are used most, and what is their rank?
       Uses: JOIN + GROUP BY + window function (RANK) */
SELECT  t.Name                                    AS Treatment,
        c.Name                                    AS Category,
        SUM(vt.Quantity)                          AS TimesUsed,
        RANK() OVER (ORDER BY SUM(vt.Quantity) DESC) AS UsageRank
FROM dbo.VisitTreatments vt
JOIN dbo.Treatments t          ON t.TreatmentId = vt.TreatmentId
JOIN dbo.TreatmentCategories c ON c.CategoryId  = t.CategoryId
GROUP BY t.Name, c.Name
ORDER BY UsageRank, Treatment;
GO

/* R5. Question: Which owners spent more than the average owner?
       Uses: CTE + subquery */
WITH OwnerSpending AS (
    SELECT  o.OwnerId,
            o.FirstName + N' ' + o.LastName AS OwnerName,
            SUM(vt.Quantity * vt.UnitPrice) AS TotalSpent
    FROM dbo.Owners o
    JOIN dbo.Pets p            ON p.OwnerId = o.OwnerId
    JOIN dbo.Visits v          ON v.PetId   = p.PetId
    JOIN dbo.VisitTreatments vt ON vt.VisitId = v.VisitId
    WHERE v.Status = 'Completed'
    GROUP BY o.OwnerId, o.FirstName, o.LastName
)
SELECT OwnerId, OwnerName, TotalSpent
FROM OwnerSpending
WHERE TotalSpent > (SELECT AVG(TotalSpent) FROM OwnerSpending)
ORDER BY TotalSpent DESC;
GO

/* ======================== E. EXEC DEMOS ========================= */

PRINT '--- 1. Create a new owner (expected: success) ---';
DECLARE @NewOwnerId INT;
EXEC dbo.usp_Owner_Create
     @FirstName = N'Elira', @LastName = N'Zogaj',
     @Email = N'elira.zogaj@example.com', @Phone = N'+383 44 100 011',
     @OwnerId = @NewOwnerId OUTPUT;
EXEC dbo.usp_Owner_GetById @OwnerId = @NewOwnerId;
GO

PRINT '--- 2. Invoice visit 9 (expected: success, total 125.00) ---';
DECLARE @InvId INT;
EXEC dbo.usp_CreateInvoiceForVisit @VisitId = 9, @InvoiceId = @InvId OUTPUT;
SELECT * FROM dbo.Invoices WHERE InvoiceId = @InvId;
GO

PRINT '--- 3. Invoice visit 10 (EXPECTED TO FAIL: visit is Cancelled) ---';
BEGIN TRY
    DECLARE @BadInvId INT;
    EXEC dbo.usp_CreateInvoiceForVisit @VisitId = 10, @InvoiceId = @BadInvId OUTPUT;
END TRY
BEGIN CATCH
    PRINT 'Error caught: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT '--- 4. Duplicate email (EXPECTED TO FAIL) ---';
BEGIN TRY
    DECLARE @DupId INT;
    EXEC dbo.usp_Owner_Create
         @FirstName = N'Test', @LastName = N'Duplicate',
         @Email = N'arben.krasniqi@example.com', @Phone = N'+383 44 000 000',
         @OwnerId = @DupId OUTPUT;
END TRY
BEGIN CATCH
    PRINT 'Error caught: ' + ERROR_MESSAGE();
END CATCH
GO
