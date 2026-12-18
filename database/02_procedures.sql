-- ============================================================================
-- 02_procedures.sql
-- Creates all stored procedures for Dealers, Customers, and Vehicles.
-- All API database calls go through these parameterized stored procedures.
-- ============================================================================

USE VehicleDealerDB;
GO

-- ============================================================================
-- DEALERS STORED PROCEDURES
-- ============================================================================

-- Inserts a new dealer after checking no active dealer already uses the email,
-- and returns the newly created dealer row.
CREATE OR ALTER PROCEDURE dbo.sp_AddDealer
    @DealerName NVARCHAR(100),
    @City       NVARCHAR(100),
    @Phone      NVARCHAR(30),
    @Email      NVARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Dealers WHERE Email = @Email AND IsDeleted = 0)
    BEGIN
        THROW 50023, 'An active dealer with this email already exists.', 1;
    END

    INSERT INTO dbo.Dealers (DealerName, City, Phone, Email)
    VALUES (@DealerName, @City, @Phone, @Email);

    DECLARE @NewDealerId INT = SCOPE_IDENTITY();

    SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Dealers
    WHERE DealerId = @NewDealerId;
END;
GO

-- Updates an active dealer's details after checking email uniqueness among active dealers.
CREATE OR ALTER PROCEDURE dbo.sp_UpdateDealer
    @DealerId   INT,
    @DealerName NVARCHAR(100),
    @City       NVARCHAR(100),
    @Phone      NVARCHAR(30),
    @Email      NVARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Dealers WHERE DealerId = @DealerId AND IsDeleted = 0)
    BEGIN
        THROW 50001, 'Dealer not found or has been deleted.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.Dealers WHERE Email = @Email AND IsDeleted = 0 AND DealerId <> @DealerId)
    BEGIN
        THROW 50024, 'Another active dealer with this email already exists.', 1;
    END

    UPDATE dbo.Dealers
    SET DealerName = @DealerName,
        City       = @City,
        Phone      = @Phone,
        Email      = @Email
    WHERE DealerId = @DealerId
      AND IsDeleted = 0;

    SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Dealers
    WHERE DealerId = @DealerId;
END;
GO

-- Soft deletes a dealer by marking IsDeleted = 1.
-- Blocks deletion if the dealer still has any active (non-deleted) vehicles.
CREATE OR ALTER PROCEDURE dbo.sp_SoftDeleteDealer
    @DealerId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Dealers WHERE DealerId = @DealerId AND IsDeleted = 0)
    BEGIN
        THROW 50002, 'Dealer not found or is already deleted.', 1;
    END

    -- Business rule: do not allow deleting a dealer that still has active vehicles
    IF EXISTS (SELECT 1 FROM dbo.Vehicles WHERE DealerId = @DealerId AND IsDeleted = 0)
    BEGIN
        THROW 50003, 'Cannot delete this dealer because it still has active vehicles. Delete or move the vehicles first.', 1;
    END

    UPDATE dbo.Dealers
    SET IsDeleted = 1,
        DeletedAt = GETDATE()
    WHERE DealerId = @DealerId;
END;
GO

-- Restores a soft-deleted dealer back to active status and clears DeletedAt.
-- Blocks recovery with a clear error if an active dealer is already using the same email.
CREATE OR ALTER PROCEDURE dbo.sp_RecoverDealer
    @DealerId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Email NVARCHAR(150);

    SELECT @Email = Email
    FROM dbo.Dealers
    WHERE DealerId = @DealerId
      AND IsDeleted = 1;

    IF @Email IS NULL
    BEGIN
        THROW 50004, 'Deleted dealer not found.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.Dealers WHERE Email = @Email AND IsDeleted = 0 AND DealerId <> @DealerId)
    BEGIN
        THROW 50025, 'Cannot recover this dealer because another active dealer is already using the same email.', 1;
    END

    UPDATE dbo.Dealers
    SET IsDeleted = 0,
        DeletedAt = NULL
    WHERE DealerId = @DealerId;

    SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Dealers
    WHERE DealerId = @DealerId;
END;
GO

-- Retrieves a single active dealer by its primary key.
CREATE OR ALTER PROCEDURE dbo.sp_GetDealerById
    @DealerId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Dealers
    WHERE DealerId = @DealerId
      AND IsDeleted = 0;
END;
GO

-- Searches active dealers by name, city, or email with pagination.
-- If @PageSize <= 0, returns all matching active dealers (used for dropdowns).
CREATE OR ALTER PROCEDURE dbo.sp_SearchDealers
    @Search   NVARCHAR(100) = NULL,
    @Page     INT = 1,
    @PageSize INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanSearch NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@Search, '')));
    IF @Page < 1 SET @Page = 1;

    -- First result set: total matching records (for pagination UI)
    SELECT COUNT(*) AS TotalCount
    FROM dbo.Dealers
    WHERE IsDeleted = 0
      AND (
            @CleanSearch = ''
            OR DealerName LIKE '%' + @CleanSearch + '%'
            OR City       LIKE '%' + @CleanSearch + '%'
            OR Email      LIKE '%' + @CleanSearch + '%'
          );

    -- Second result set: either all rows (for dropdowns) or one page of rows
    IF @PageSize <= 0
    BEGIN
        SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
        FROM dbo.Dealers
        WHERE IsDeleted = 0
          AND (
                @CleanSearch = ''
                OR DealerName LIKE '%' + @CleanSearch + '%'
                OR City       LIKE '%' + @CleanSearch + '%'
                OR Email      LIKE '%' + @CleanSearch + '%'
              )
        ORDER BY DealerName ASC;
    END
    ELSE
    BEGIN
        SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
        FROM dbo.Dealers
        WHERE IsDeleted = 0
          AND (
                @CleanSearch = ''
                OR DealerName LIKE '%' + @CleanSearch + '%'
                OR City       LIKE '%' + @CleanSearch + '%'
                OR Email      LIKE '%' + @CleanSearch + '%'
              )
        ORDER BY DealerId DESC
        OFFSET (@Page - 1) * @PageSize ROWS
        FETCH NEXT @PageSize ROWS ONLY;
    END
END;
GO

-- Returns all soft-deleted dealers so they can be reviewed and recovered.
CREATE OR ALTER PROCEDURE dbo.sp_GetDeletedDealers
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DealerId, DealerName, City, Phone, Email, IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Dealers
    WHERE IsDeleted = 1
    ORDER BY DeletedAt DESC;
END;
GO

-- ============================================================================
-- CUSTOMERS STORED PROCEDURES
-- ============================================================================

-- Inserts a new customer after checking no active customer already uses the email,
-- and returns the newly created customer row.
CREATE OR ALTER PROCEDURE dbo.sp_AddCustomer
    @FullName NVARCHAR(100),
    @Phone    NVARCHAR(30),
    @Email    NVARCHAR(150),
    @Address  NVARCHAR(250)
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Customers WHERE Email = @Email AND IsDeleted = 0)
    BEGIN
        THROW 50026, 'An active customer with this email already exists.', 1;
    END

    INSERT INTO dbo.Customers (FullName, Phone, Email, [Address])
    VALUES (@FullName, @Phone, @Email, @Address);

    DECLARE @NewCustomerId INT = SCOPE_IDENTITY();

    SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Customers
    WHERE CustomerId = @NewCustomerId;
END;
GO

-- Updates an active customer's details after checking email uniqueness among active customers.
CREATE OR ALTER PROCEDURE dbo.sp_UpdateCustomer
    @CustomerId INT,
    @FullName   NVARCHAR(100),
    @Phone      NVARCHAR(30),
    @Email      NVARCHAR(150),
    @Address    NVARCHAR(250)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerId = @CustomerId AND IsDeleted = 0)
    BEGIN
        THROW 50005, 'Customer not found or has been deleted.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.Customers WHERE Email = @Email AND IsDeleted = 0 AND CustomerId <> @CustomerId)
    BEGIN
        THROW 50027, 'Another active customer with this email already exists.', 1;
    END

    UPDATE dbo.Customers
    SET FullName  = @FullName,
        Phone     = @Phone,
        Email     = @Email,
        [Address] = @Address
    WHERE CustomerId = @CustomerId
      AND IsDeleted = 0;

    SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Customers
    WHERE CustomerId = @CustomerId;
END;
GO

-- Soft deletes a customer by setting IsDeleted = 1 and recording DeletedAt.
-- Keeping the row in the table preserves foreign key integrity for past vehicle sales.
CREATE OR ALTER PROCEDURE dbo.sp_SoftDeleteCustomer
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerId = @CustomerId AND IsDeleted = 0)
    BEGIN
        THROW 50006, 'Customer not found or is already deleted.', 1;
    END

    UPDATE dbo.Customers
    SET IsDeleted = 1,
        DeletedAt = GETDATE()
    WHERE CustomerId = @CustomerId;
END;
GO

-- Restores a soft-deleted customer back to active status.
-- Blocks recovery with a clear error if an active customer is already using the same email.
CREATE OR ALTER PROCEDURE dbo.sp_RecoverCustomer
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Email NVARCHAR(150);

    SELECT @Email = Email
    FROM dbo.Customers
    WHERE CustomerId = @CustomerId
      AND IsDeleted = 1;

    IF @Email IS NULL
    BEGIN
        THROW 50007, 'Deleted customer not found.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.Customers WHERE Email = @Email AND IsDeleted = 0 AND CustomerId <> @CustomerId)
    BEGIN
        THROW 50028, 'Cannot recover this customer because another active customer is already using the same email.', 1;
    END

    UPDATE dbo.Customers
    SET IsDeleted = 0,
        DeletedAt = NULL
    WHERE CustomerId = @CustomerId;

    SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Customers
    WHERE CustomerId = @CustomerId;
END;
GO

-- Retrieves a single active customer by its primary key.
CREATE OR ALTER PROCEDURE dbo.sp_GetCustomerById
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Customers
    WHERE CustomerId = @CustomerId
      AND IsDeleted = 0;
END;
GO

-- Searches active customers by name, phone, email, or address with pagination.
-- If @PageSize <= 0, returns all matching active customers (used for dropdowns).
CREATE OR ALTER PROCEDURE dbo.sp_SearchCustomers
    @Search   NVARCHAR(100) = NULL,
    @Page     INT = 1,
    @PageSize INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanSearch NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@Search, '')));
    IF @Page < 1 SET @Page = 1;

    -- First result set: total matching records
    SELECT COUNT(*) AS TotalCount
    FROM dbo.Customers
    WHERE IsDeleted = 0
      AND (
            @CleanSearch = ''
            OR FullName  LIKE '%' + @CleanSearch + '%'
            OR Phone     LIKE '%' + @CleanSearch + '%'
            OR Email     LIKE '%' + @CleanSearch + '%'
            OR [Address] LIKE '%' + @CleanSearch + '%'
          );

    -- Second result set: all rows (for dropdowns) or one page of rows
    IF @PageSize <= 0
    BEGIN
        SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
        FROM dbo.Customers
        WHERE IsDeleted = 0
          AND (
                @CleanSearch = ''
                OR FullName  LIKE '%' + @CleanSearch + '%'
                OR Phone     LIKE '%' + @CleanSearch + '%'
                OR Email     LIKE '%' + @CleanSearch + '%'
                OR [Address] LIKE '%' + @CleanSearch + '%'
              )
        ORDER BY FullName ASC;
    END
    ELSE
    BEGIN
        SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
        FROM dbo.Customers
        WHERE IsDeleted = 0
          AND (
                @CleanSearch = ''
                OR FullName  LIKE '%' + @CleanSearch + '%'
                OR Phone     LIKE '%' + @CleanSearch + '%'
                OR Email     LIKE '%' + @CleanSearch + '%'
                OR [Address] LIKE '%' + @CleanSearch + '%'
              )
        ORDER BY CustomerId DESC
        OFFSET (@Page - 1) * @PageSize ROWS
        FETCH NEXT @PageSize ROWS ONLY;
    END
END;
GO

-- Returns all soft-deleted customers so they can be reviewed and recovered.
CREATE OR ALTER PROCEDURE dbo.sp_GetDeletedCustomers
AS
BEGIN
    SET NOCOUNT ON;

    SELECT CustomerId, FullName, Phone, Email, [Address], IsDeleted, DeletedAt, CreatedAt
    FROM dbo.Customers
    WHERE IsDeleted = 1
    ORDER BY DeletedAt DESC;
END;
GO

-- ============================================================================
-- VEHICLES STORED PROCEDURES
-- ============================================================================

-- Inserts a new vehicle after verifying the dealer (and optional buyer) exist and are active.
CREATE OR ALTER PROCEDURE dbo.sp_AddVehicle
    @VIN        NVARCHAR(30),
    @DealerId   INT,
    @CustomerId INT = NULL,
    @Make       NVARCHAR(50),
    @Model      NVARCHAR(50),
    @Year       INT,
    @Color      NVARCHAR(30),
    @FuelType   NVARCHAR(20),
    @Mileage    INT,
    @Price      DECIMAL(12, 2),
    @Status     NVARCHAR(20) = 'Available'
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Vehicles WHERE VIN = @VIN AND IsDeleted = 0)
    BEGIN
        THROW 50029, 'An active vehicle with this VIN already exists.', 1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Dealers WHERE DealerId = @DealerId AND IsDeleted = 0)
    BEGIN
        THROW 50008, 'Selected dealer does not exist or is deleted.', 1;
    END

    IF @CustomerId IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerId = @CustomerId AND IsDeleted = 0)
        BEGIN
            THROW 50009, 'Selected customer does not exist or is deleted.', 1;
        END
        SET @Status = 'Sold';
    END
    ELSE IF @Status = 'Sold'
    BEGIN
        THROW 50010, 'A Sold vehicle must have a Customer selected.', 1;
    END

    INSERT INTO dbo.Vehicles (VIN, DealerId, CustomerId, Make, Model, [Year], Color, FuelType, Mileage, Price, [Status])
    VALUES (@VIN, @DealerId, @CustomerId, @Make, @Model, @Year, @Color, @FuelType, @Mileage, @Price, @Status);

    DECLARE @NewVehicleId INT = SCOPE_IDENTITY();

    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE VehicleId = @NewVehicleId;
END;
GO

-- Updates an active vehicle's details. Trigger trg_Vehicles_SetUpdatedAt sets UpdatedAt automatically.
CREATE OR ALTER PROCEDURE dbo.sp_UpdateVehicle
    @VehicleId  INT,
    @VIN        NVARCHAR(30),
    @DealerId   INT,
    @CustomerId INT = NULL,
    @Make       NVARCHAR(50),
    @Model      NVARCHAR(50),
    @Year       INT,
    @Color      NVARCHAR(30),
    @FuelType   NVARCHAR(20),
    @Mileage    INT,
    @Price      DECIMAL(12, 2),
    @Status     NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Vehicles WHERE VehicleId = @VehicleId AND IsDeleted = 0)
    BEGIN
        THROW 50011, 'Vehicle not found or has been deleted.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.Vehicles WHERE VIN = @VIN AND IsDeleted = 0 AND VehicleId <> @VehicleId)
    BEGIN
        THROW 50030, 'Another active vehicle with this VIN already exists.', 1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Dealers WHERE DealerId = @DealerId AND IsDeleted = 0)
    BEGIN
        THROW 50012, 'Selected dealer does not exist or is deleted.', 1;
    END

    IF @CustomerId IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerId = @CustomerId AND IsDeleted = 0)
        BEGIN
            THROW 50013, 'Selected customer does not exist or is deleted.', 1;
        END
        SET @Status = 'Sold';
    END
    ELSE IF @Status = 'Sold'
    BEGIN
        THROW 50014, 'A Sold vehicle must have a Customer selected.', 1;
    END

    UPDATE dbo.Vehicles
    SET VIN        = @VIN,
        DealerId   = @DealerId,
        CustomerId = @CustomerId,
        Make       = @Make,
        Model      = @Model,
        [Year]     = @Year,
        Color      = @Color,
        FuelType   = @FuelType,
        Mileage    = @Mileage,
        Price      = @Price,
        [Status]   = @Status
    WHERE VehicleId = @VehicleId
      AND IsDeleted = 0;

    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE VehicleId = @VehicleId;
END;
GO

-- Soft deletes a vehicle by marking IsDeleted = 1 and setting DeletedAt.
CREATE OR ALTER PROCEDURE dbo.sp_SoftDeleteVehicle
    @VehicleId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Vehicles WHERE VehicleId = @VehicleId AND IsDeleted = 0)
    BEGIN
        THROW 50015, 'Vehicle not found or is already deleted.', 1;
    END

    UPDATE dbo.Vehicles
    SET IsDeleted = 1,
        DeletedAt = GETDATE()
    WHERE VehicleId = @VehicleId;
END;
GO

-- Restores a soft-deleted vehicle back to active inventory.
-- Blocks recovery with a clear error if another active vehicle is already using the same VIN.
CREATE OR ALTER PROCEDURE dbo.sp_RecoverVehicle
    @VehicleId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @VIN NVARCHAR(30);

    SELECT @VIN = VIN
    FROM dbo.Vehicles
    WHERE VehicleId = @VehicleId
      AND IsDeleted = 1;

    IF @VIN IS NULL
    BEGIN
        THROW 50016, 'Deleted vehicle not found.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.Vehicles WHERE VIN = @VIN AND IsDeleted = 0 AND VehicleId <> @VehicleId)
    BEGIN
        THROW 50031, 'Cannot recover this vehicle because another active vehicle is already using the same VIN.', 1;
    END

    UPDATE dbo.Vehicles
    SET IsDeleted = 0,
        DeletedAt = NULL
    WHERE VehicleId = @VehicleId;

    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE VehicleId = @VehicleId;
END;
GO

-- Retrieves a single active vehicle along with its DealerName and CustomerName from vw_VehicleDetails.
CREATE OR ALTER PROCEDURE dbo.sp_GetVehicleById
    @VehicleId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE VehicleId = @VehicleId
      AND IsDeleted = 0;
END;
GO

-- Searches active vehicles using vw_VehicleDetails by Make, Model, VIN, DealerName, Color, or Status with pagination.
CREATE OR ALTER PROCEDURE dbo.sp_SearchVehicles
    @Search   NVARCHAR(100) = NULL,
    @Page     INT = 1,
    @PageSize INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanSearch NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@Search, '')));
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 10;

    -- First result set: total matching active vehicles
    SELECT COUNT(*) AS TotalCount
    FROM dbo.vw_VehicleDetails
    WHERE IsDeleted = 0
      AND (
            @CleanSearch = ''
            OR Make       LIKE '%' + @CleanSearch + '%'
            OR Model      LIKE '%' + @CleanSearch + '%'
            OR VIN        LIKE '%' + @CleanSearch + '%'
            OR DealerName LIKE '%' + @CleanSearch + '%'
            OR Color      LIKE '%' + @CleanSearch + '%'
            OR [Status]   LIKE '%' + @CleanSearch + '%'
          );

    -- Second result set: requested page of vehicle details
    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE IsDeleted = 0
      AND (
            @CleanSearch = ''
            OR Make       LIKE '%' + @CleanSearch + '%'
            OR Model      LIKE '%' + @CleanSearch + '%'
            OR VIN        LIKE '%' + @CleanSearch + '%'
            OR DealerName LIKE '%' + @CleanSearch + '%'
            OR Color      LIKE '%' + @CleanSearch + '%'
            OR [Status]   LIKE '%' + @CleanSearch + '%'
          )
    ORDER BY VehicleId DESC
    OFFSET (@Page - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- Returns all soft-deleted vehicles joined with dealer and customer names.
CREATE OR ALTER PROCEDURE dbo.sp_GetDeletedVehicles
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE IsDeleted = 1
    ORDER BY DeletedAt DESC;
END;
GO

-- Updates only the price of an active vehicle. Also fires the UpdatedAt trigger.
CREATE OR ALTER PROCEDURE dbo.sp_UpdateVehiclePrice
    @VehicleId INT,
    @NewPrice  DECIMAL(12, 2)
AS
BEGIN
    SET NOCOUNT ON;

    IF @NewPrice <= 0
    BEGIN
        THROW 50017, 'Price must be greater than zero.', 1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Vehicles WHERE VehicleId = @VehicleId AND IsDeleted = 0)
    BEGIN
        THROW 50018, 'Vehicle not found or has been deleted.', 1;
    END

    UPDATE dbo.Vehicles
    SET Price = @NewPrice
    WHERE VehicleId = @VehicleId
      AND IsDeleted = 0;

    SELECT *
    FROM dbo.vw_VehicleDetails
    WHERE VehicleId = @VehicleId;
END;
GO

-- Sells an available vehicle to a customer inside a safe SQL TRANSACTION with TRY/CATCH.
-- Locks the vehicle row during the check, verifies Status = 'Available' and Customer exists,
-- updates CustomerId and Status = 'Sold', and rolls back completely if any step fails.
CREATE OR ALTER PROCEDURE dbo.sp_SellVehicle
    @VehicleId  INT,
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CurrentStatus  NVARCHAR(20);
        DECLARE @VehicleDeleted BIT;

        -- Lock the vehicle row until the transaction commits or rolls back
        SELECT
            @CurrentStatus  = [Status],
            @VehicleDeleted = IsDeleted
        FROM dbo.Vehicles WITH (UPDLOCK, HOLDLOCK)
        WHERE VehicleId = @VehicleId;

        IF @CurrentStatus IS NULL OR @VehicleDeleted = 1
        BEGIN
            THROW 50020, 'Vehicle not found or has been deleted.', 1;
        END

        IF @CurrentStatus <> 'Available'
        BEGIN
            THROW 50021, 'This vehicle has already been sold.', 1;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerId = @CustomerId AND IsDeleted = 0)
        BEGIN
            THROW 50022, 'Selected customer was not found or has been deleted.', 1;
        END

        UPDATE dbo.Vehicles
        SET CustomerId = @CustomerId,
            [Status]   = 'Sold'
        WHERE VehicleId = @VehicleId;

        COMMIT TRANSACTION;

        SELECT *
        FROM dbo.vw_VehicleDetails
        WHERE VehicleId = @VehicleId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO
