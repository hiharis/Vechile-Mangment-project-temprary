-- ============================================================================
-- 04_readonly_user.sql
-- Creates a read-only SQL Server login and database user ("dealer_reader")
-- with ONLY db_datareader permissions on VehicleDealerDB.
-- This protects the database at the SQL Server permission layer (Layer 1)
-- when running user-typed queries on the SQL Query page.
-- ============================================================================

USE master;
GO

-- Create the server-level SQL login if it does not already exist.
-- Replace YOUR_READONLY_PASSWORD with a strong password before executing.
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'dealer_reader')
BEGIN
    CREATE LOGIN [dealer_reader]
    WITH PASSWORD = N'YOUR_READONLY_PASSWORD',
         CHECK_POLICY = OFF,
         CHECK_EXPIRATION = OFF,
         DEFAULT_DATABASE = [VehicleDealerDB];
END;
GO

USE VehicleDealerDB;
GO

-- Create a database user in VehicleDealerDB mapped to the dealer_reader login.
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'dealer_reader')
BEGIN
    CREATE USER [dealer_reader] FOR LOGIN [dealer_reader];
END;
GO

-- Grant ONLY db_datareader so dealer_reader can run SELECT queries on tables
-- and views (such as vw_VehicleDetails), with NO INSERT, UPDATE, DELETE,
-- DDL (DROP/ALTER/CREATE), or EXECUTE permissions.
IF IS_ROLEMEMBER(N'db_datareader', N'dealer_reader') <> 1
   OR IS_ROLEMEMBER(N'db_datareader', N'dealer_reader') IS NULL
BEGIN
    ALTER ROLE [db_datareader] ADD MEMBER [dealer_reader];
END;
GO
