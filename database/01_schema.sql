-- ============================================================================
-- 01_schema.sql
-- Creates the VehicleDealerDB database, tables, constraints, indexes,
-- view, and trigger for the Vehicle Dealership Management System.
-- ============================================================================

-- Create the database if it does not already exist
IF DB_ID('VehicleDealerDB') IS NULL
BEGIN
    CREATE DATABASE VehicleDealerDB;
END
GO

USE VehicleDealerDB;
GO

-- ============================================================================
-- TABLE 1: Dealers
-- Stores car dealership locations and contact details.
-- ============================================================================
CREATE TABLE dbo.Dealers
(
    DealerId   INT            IDENTITY(1, 1) NOT NULL CONSTRAINT PK_Dealers PRIMARY KEY,
    DealerName NVARCHAR(100)  NOT NULL,
    City       NVARCHAR(100)  NOT NULL,
    Phone      NVARCHAR(30)   NOT NULL,
    Email      NVARCHAR(150)  NOT NULL,
    IsDeleted  BIT            NOT NULL CONSTRAINT DF_Dealers_IsDeleted DEFAULT (0),
    DeletedAt  DATETIME2      NULL,
    CreatedAt  DATETIME2      NOT NULL CONSTRAINT DF_Dealers_CreatedAt DEFAULT (GETDATE())
);
GO

-- ============================================================================
-- TABLE 2: Customers
-- Stores people who buy vehicles from the dealership.
-- ============================================================================
CREATE TABLE dbo.Customers
(
    CustomerId INT            IDENTITY(1, 1) NOT NULL CONSTRAINT PK_Customers PRIMARY KEY,
    FullName   NVARCHAR(100)  NOT NULL,
    Phone      NVARCHAR(30)   NOT NULL,
    Email      NVARCHAR(150)  NOT NULL,
    [Address]  NVARCHAR(250)  NOT NULL,
    IsDeleted  BIT            NOT NULL CONSTRAINT DF_Customers_IsDeleted DEFAULT (0),
    DeletedAt  DATETIME2      NULL,
    CreatedAt  DATETIME2      NOT NULL CONSTRAINT DF_Customers_CreatedAt DEFAULT (GETDATE())
);
GO

-- ============================================================================
-- TABLE 3: Vehicles
-- Stores every vehicle in inventory, linked to a Dealer and optionally a Customer.
-- ============================================================================
CREATE TABLE dbo.Vehicles
(
    VehicleId  INT            IDENTITY(1, 1) NOT NULL CONSTRAINT PK_Vehicles PRIMARY KEY,
    VIN        NVARCHAR(30)   NOT NULL,
    DealerId   INT            NOT NULL CONSTRAINT FK_Vehicles_Dealers FOREIGN KEY REFERENCES dbo.Dealers(DealerId),
    CustomerId INT            NULL     CONSTRAINT FK_Vehicles_Customers FOREIGN KEY REFERENCES dbo.Customers(CustomerId),
    Make       NVARCHAR(50)   NOT NULL,
    Model      NVARCHAR(50)   NOT NULL,
    [Year]     INT            NOT NULL CONSTRAINT CK_Vehicles_Year CHECK ([Year] >= 1990 AND [Year] <= YEAR(GETDATE()) + 1),
    Color      NVARCHAR(30)   NOT NULL,
    FuelType   NVARCHAR(20)   NOT NULL CONSTRAINT CK_Vehicles_FuelType CHECK (FuelType IN ('Petrol', 'Diesel', 'Hybrid', 'Electric')),
    Mileage    INT            NOT NULL CONSTRAINT CK_Vehicles_Mileage CHECK (Mileage >= 0),
    Price      DECIMAL(12, 2) NOT NULL CONSTRAINT CK_Vehicles_Price CHECK (Price > 0),
    [Status]   NVARCHAR(20)   NOT NULL CONSTRAINT DF_Vehicles_Status DEFAULT ('Available')
                                       CONSTRAINT CK_Vehicles_Status CHECK ([Status] IN ('Available', 'Sold')),
    IsDeleted  BIT            NOT NULL CONSTRAINT DF_Vehicles_IsDeleted DEFAULT (0),
    DeletedAt  DATETIME2      NULL,
    CreatedAt  DATETIME2      NOT NULL CONSTRAINT DF_Vehicles_CreatedAt DEFAULT (GETDATE()),
    UpdatedAt  DATETIME2      NOT NULL CONSTRAINT DF_Vehicles_UpdatedAt DEFAULT (GETDATE())
);
GO

-- ============================================================================
-- NONCLUSTERED AND FILTERED UNIQUE INDEXES
-- ============================================================================

-- Enforces unique email addresses only among active (non-deleted) dealers,
-- allowing a soft-deleted dealer's email to be reused by a new dealer.
CREATE UNIQUE NONCLUSTERED INDEX UQ_Dealers_Email_Active
ON dbo.Dealers (Email)
WHERE IsDeleted = 0;
GO

-- Enforces unique email addresses only among active (non-deleted) customers,
-- allowing a soft-deleted customer's email to be reused by a new customer.
CREATE UNIQUE NONCLUSTERED INDEX UQ_Customers_Email_Active
ON dbo.Customers (Email)
WHERE IsDeleted = 0;
GO

-- Enforces unique VINs only among active (non-deleted) vehicles,
-- allowing a soft-deleted vehicle's VIN to be re-entered if needed.
CREATE UNIQUE NONCLUSTERED INDEX UQ_Vehicles_VIN_Active
ON dbo.Vehicles (VIN)
WHERE IsDeleted = 0;
GO

-- Speeds up searching and sorting dealers by their name instead of scanning the whole table.
CREATE NONCLUSTERED INDEX IX_Dealers_DealerName
ON dbo.Dealers (DealerName);
GO

-- Speeds up searching customers by their full name.
CREATE NONCLUSTERED INDEX IX_Customers_FullName
ON dbo.Customers (FullName);
GO

-- Speeds up searching vehicles by Make and Model together or by Make alone.
CREATE NONCLUSTERED INDEX IX_Vehicles_Make_Model
ON dbo.Vehicles (Make, Model);
GO

-- Speeds up JOINs with Dealers and checks in sp_SoftDeleteDealer for active vehicles per dealer.
CREATE NONCLUSTERED INDEX IX_Vehicles_DealerId
ON dbo.Vehicles (DealerId);
GO

-- Speeds up LEFT JOINs with Customers in vw_VehicleDetails and lookups of vehicles bought by a customer.
CREATE NONCLUSTERED INDEX IX_Vehicles_CustomerId
ON dbo.Vehicles (CustomerId);
GO

-- Speeds up exact lookups and search filtering on a vehicle's VIN.
CREATE NONCLUSTERED INDEX IX_Vehicles_VIN
ON dbo.Vehicles (VIN);
GO

-- Speeds up filtering inventory by vehicle Status ('Available' vs 'Sold').
CREATE NONCLUSTERED INDEX IX_Vehicles_Status
ON dbo.Vehicles ([Status]);
GO

-- ============================================================================
-- VIEW: vw_VehicleDetails
-- Combines Vehicles with DealerName and CustomerName in one reusable virtual table
-- so queries and stored procedures do not have to repeat the same JOIN logic.
-- ============================================================================
CREATE VIEW dbo.vw_VehicleDetails
AS
SELECT
    v.VehicleId,
    v.VIN,
    v.DealerId,
    d.DealerName,
    d.City       AS DealerCity,
    v.CustomerId,
    c.FullName   AS CustomerName,
    v.Make,
    v.Model,
    v.[Year],
    v.Color,
    v.FuelType,
    v.Mileage,
    v.Price,
    v.[Status],
    v.IsDeleted,
    v.DeletedAt,
    v.CreatedAt,
    v.UpdatedAt
FROM dbo.Vehicles v
INNER JOIN dbo.Dealers d
    ON v.DealerId = d.DealerId
LEFT JOIN dbo.Customers c
    ON v.CustomerId = c.CustomerId;
GO

-- ============================================================================
-- TRIGGER: trg_Vehicles_SetUpdatedAt
-- Automatically updates the UpdatedAt timestamp whenever a vehicle row is modified,
-- so the database always tracks the last edit time without relying on app code.
-- ============================================================================
CREATE TRIGGER dbo.trg_Vehicles_SetUpdatedAt
ON dbo.Vehicles
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Prevent infinite loops if nested/recursive triggers are ever enabled on the server
    IF TRIGGER_NESTLEVEL() > 1
        RETURN;

    UPDATE v
    SET v.UpdatedAt = GETDATE()
    FROM dbo.Vehicles v
    INNER JOIN inserted i
        ON v.VehicleId = i.VehicleId;
END;
GO
