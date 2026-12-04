/* =====================================================================
   01_schema.sql  -  Veterinary Clinic database
   ===================================================================== */

USE master;
GO

IF DB_ID(N'VetClinic') IS NOT NULL
BEGIN
    ALTER DATABASE VetClinic SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE VetClinic;
END
GO

CREATE DATABASE VetClinic;
GO

USE VetClinic;
GO

/* ---------- 1. Owners ---------- */
CREATE TABLE dbo.Owners (
    OwnerId     INT IDENTITY(1,1) NOT NULL,
    FirstName   NVARCHAR(50)      NOT NULL,
    LastName    NVARCHAR(50)      NOT NULL,
    Email       NVARCHAR(100)     NOT NULL,
    Phone       NVARCHAR(20)      NOT NULL,
    CreatedAt   DATETIME2(0)      NOT NULL CONSTRAINT DF_Owners_CreatedAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Owners       PRIMARY KEY (OwnerId),
    CONSTRAINT UQ_Owners_Email UNIQUE (Email)
);
GO

/* ---------- 2. Species (lookup) ---------- */
CREATE TABLE dbo.Species (
    SpeciesId   INT IDENTITY(1,1) NOT NULL,
    Name        NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_Species      PRIMARY KEY (SpeciesId),
    CONSTRAINT UQ_Species_Name UNIQUE (Name)
);
GO

/* ---------- 3. Pets ---------- */
CREATE TABLE dbo.Pets (
    PetId       INT IDENTITY(1,1) NOT NULL,
    OwnerId     INT               NOT NULL,
    SpeciesId   INT               NOT NULL,
    Name        NVARCHAR(50)      NOT NULL,
    Breed       NVARCHAR(50)      NULL,
    BirthDate   DATE              NULL,
    Sex         CHAR(1)           NOT NULL,
    IsActive    BIT               NOT NULL CONSTRAINT DF_Pets_IsActive DEFAULT 1,
    CONSTRAINT PK_Pets          PRIMARY KEY (PetId),
    CONSTRAINT FK_Pets_Owners   FOREIGN KEY (OwnerId)   REFERENCES dbo.Owners(OwnerId),
    CONSTRAINT FK_Pets_Species  FOREIGN KEY (SpeciesId) REFERENCES dbo.Species(SpeciesId),
    CONSTRAINT CK_Pets_Sex      CHECK (Sex IN ('M', 'F'))
);
GO

/* ---------- 4. Vets ---------- */
CREATE TABLE dbo.Vets (
    VetId           INT IDENTITY(1,1) NOT NULL,
    FirstName       NVARCHAR(50)      NOT NULL,
    LastName        NVARCHAR(50)      NOT NULL,
    Email           NVARCHAR(100)     NOT NULL,
    Specialization  NVARCHAR(100)     NULL,
    IsActive        BIT               NOT NULL CONSTRAINT DF_Vets_IsActive DEFAULT 1,
    CONSTRAINT PK_Vets       PRIMARY KEY (VetId),
    CONSTRAINT UQ_Vets_Email UNIQUE (Email)
);
GO

/* ---------- 5. Visits ---------- */
CREATE TABLE dbo.Visits (
    VisitId     INT IDENTITY(1,1) NOT NULL,
    PetId       INT               NOT NULL,
    VetId       INT               NOT NULL,
    VisitDate   DATETIME2(0)      NOT NULL,
    Reason      NVARCHAR(200)     NOT NULL,
    Status      NVARCHAR(20)      NOT NULL CONSTRAINT DF_Visits_Status DEFAULT 'Scheduled',
    CONSTRAINT PK_Visits        PRIMARY KEY (VisitId),
    CONSTRAINT FK_Visits_Pets   FOREIGN KEY (PetId) REFERENCES dbo.Pets(PetId),
    CONSTRAINT FK_Visits_Vets   FOREIGN KEY (VetId) REFERENCES dbo.Vets(VetId),
    CONSTRAINT CK_Visits_Status CHECK (Status IN ('Scheduled', 'Completed', 'Cancelled'))
);
GO

/* Business rule: a vet cannot have two non-cancelled visits at the same time */
CREATE UNIQUE INDEX UX_Visits_Vet_Date
    ON dbo.Visits (VetId, VisitDate)
    WHERE Status <> 'Cancelled';
GO

/* ---------- 6. TreatmentCategories (lookup) ---------- */
CREATE TABLE dbo.TreatmentCategories (
    CategoryId  INT IDENTITY(1,1) NOT NULL,
    Name        NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_TreatmentCategories      PRIMARY KEY (CategoryId),
    CONSTRAINT UQ_TreatmentCategories_Name UNIQUE (Name)
);
GO

/* ---------- 7. Treatments ---------- */
CREATE TABLE dbo.Treatments (
    TreatmentId INT IDENTITY(1,1) NOT NULL,
    CategoryId  INT               NOT NULL,
    Name        NVARCHAR(100)     NOT NULL,
    Price       DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_Treatments            PRIMARY KEY (TreatmentId),
    CONSTRAINT FK_Treatments_Categories FOREIGN KEY (CategoryId) REFERENCES dbo.TreatmentCategories(CategoryId),
    CONSTRAINT UQ_Treatments_Name       UNIQUE (Name),
    CONSTRAINT CK_Treatments_Price      CHECK (Price >= 0)
);
GO

/* ---------- 8. VisitTreatments (junction: Visits <-> Treatments) ---------- */
CREATE TABLE dbo.VisitTreatments (
    VisitId     INT           NOT NULL,
    TreatmentId INT           NOT NULL,
    Quantity    INT           NOT NULL CONSTRAINT DF_VisitTreatments_Quantity DEFAULT 1,
    UnitPrice   DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_VisitTreatments            PRIMARY KEY (VisitId, TreatmentId),
    CONSTRAINT FK_VisitTreatments_Visits     FOREIGN KEY (VisitId)     REFERENCES dbo.Visits(VisitId),
    CONSTRAINT FK_VisitTreatments_Treatments FOREIGN KEY (TreatmentId) REFERENCES dbo.Treatments(TreatmentId),
    CONSTRAINT CK_VisitTreatments_Quantity   CHECK (Quantity > 0),
    CONSTRAINT CK_VisitTreatments_UnitPrice  CHECK (UnitPrice >= 0)
);
GO

/* ---------- 9. Invoices ---------- */
CREATE TABLE dbo.Invoices (
    InvoiceId    INT IDENTITY(1,1) NOT NULL,
    VisitId      INT               NOT NULL,
    IssuedDate   DATE              NOT NULL CONSTRAINT DF_Invoices_IssuedDate DEFAULT CAST(SYSDATETIME() AS DATE),
    TotalAmount  DECIMAL(10,2)     NOT NULL,
    IsPaid       BIT               NOT NULL CONSTRAINT DF_Invoices_IsPaid DEFAULT 0,
    CONSTRAINT PK_Invoices        PRIMARY KEY (InvoiceId),
    CONSTRAINT FK_Invoices_Visits FOREIGN KEY (VisitId) REFERENCES dbo.Visits(VisitId),
    CONSTRAINT UQ_Invoices_Visit  UNIQUE (VisitId),
    CONSTRAINT CK_Invoices_Total  CHECK (TotalAmount >= 0)
);
GO

PRINT 'VetClinic schema created successfully.';
GO
