-- ============================================================================
-- 03_seed.sql
-- Inserts initial sample data: 4 dealers, 8 customers, and 20 vehicles.
-- Safe to run once after 01_schema.sql and 02_procedures.sql.
-- ============================================================================

USE VehicleDealerDB;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Dealers)
BEGIN
    -- 1. Insert 4 realistic dealers
    INSERT INTO dbo.Dealers (DealerName, City, Phone, Email)
    VALUES
        ('Summit Auto Mall',      'Austin',      '512-555-0101', 'sales@summitautomall.com'),
        ('Lakeside Motors',       'Chicago',     '312-555-0142', 'contact@lakesidemotors.com'),
        ('Pacific Coast Cars',    'San Diego',   '619-555-0188', 'hello@pacificcoastcars.com'),
        ('Metro Premier Auto',    'Atlanta',     '404-555-0165', 'info@metropremierauto.com');

    -- Look up generated DealerIds by unique email
    DECLARE @D1 INT = (SELECT DealerId FROM dbo.Dealers WHERE Email = 'sales@summitautomall.com');
    DECLARE @D2 INT = (SELECT DealerId FROM dbo.Dealers WHERE Email = 'contact@lakesidemotors.com');
    DECLARE @D3 INT = (SELECT DealerId FROM dbo.Dealers WHERE Email = 'hello@pacificcoastcars.com');
    DECLARE @D4 INT = (SELECT DealerId FROM dbo.Dealers WHERE Email = 'info@metropremierauto.com');

    -- 2. Insert 8 realistic customers
    INSERT INTO dbo.Customers (FullName, Phone, Email, [Address])
    VALUES
        ('Alice Johnson',   '512-555-1001', 'alice.johnson@example.com',   '104 Oakwood Dr, Austin, TX'),
        ('Brian Martinez',  '312-555-1002', 'brian.martinez@example.com',  '2250 N Clark St, Chicago, IL'),
        ('Clara Chen',      '619-555-1003', 'clara.chen@example.com',      '890 Harbor Blvd, San Diego, CA'),
        ('David Patel',     '404-555-1004', 'david.patel@example.com',     '415 Peachtree Rd, Atlanta, GA'),
        ('Elena Rossi',     '512-555-1005', 'elena.rossi@example.com',     '720 Congress Ave, Austin, TX'),
        ('Frank Williams',  '312-555-1006', 'frank.williams@example.com',  '510 W Adams St, Chicago, IL'),
        ('Grace Kim',       '619-555-1007', 'grace.kim@example.com',       '340 Coronado Ave, San Diego, CA'),
        ('Hassan Ali',      '404-555-1008', 'hassan.ali@example.com',      '980 Midtown Way, Atlanta, GA');

    -- Look up CustomerIds for the pre-sold sample vehicles
    DECLARE @C1 INT = (SELECT CustomerId FROM dbo.Customers WHERE Email = 'alice.johnson@example.com');
    DECLARE @C2 INT = (SELECT CustomerId FROM dbo.Customers WHERE Email = 'brian.martinez@example.com');
    DECLARE @C3 INT = (SELECT CustomerId FROM dbo.Customers WHERE Email = 'clara.chen@example.com');
    DECLARE @C4 INT = (SELECT CustomerId FROM dbo.Customers WHERE Email = 'david.patel@example.com');
    DECLARE @C5 INT = (SELECT CustomerId FROM dbo.Customers WHERE Email = 'elena.rossi@example.com');

    -- 3. Insert 20 realistic vehicles (15 Available, 5 Sold)
    INSERT INTO dbo.Vehicles (VIN, DealerId, CustomerId, Make, Model, [Year], Color, FuelType, Mileage, Price, [Status])
    VALUES
        ('1HGCM82633A100001', @D1, NULL, 'Toyota',     'Camry',        2023, 'Silver',   'Hybrid',   12400, 29500.00, 'Available'),
        ('1HGCM82633A100002', @D1, @C1,  'Honda',      'Civic',        2022, 'Blue',     'Petrol',   18900, 23800.00, 'Sold'),
        ('1HGCM82633A100003', @D1, NULL, 'Ford',       'F-150',        2024, 'Black',    'Petrol',    4500, 46900.00, 'Available'),
        ('1HGCM82633A100004', @D1, NULL, 'Tesla',      'Model 3',      2023, 'White',    'Electric',  9800, 36500.00, 'Available'),
        ('1HGCM82633A100005', @D1, @C5,  'Mazda',      'CX-5',         2021, 'Red',      'Petrol',   31200, 24900.00, 'Sold'),

        ('2T1BURHE0JC200006', @D2, NULL, 'Toyota',     'RAV4',         2024, 'Gray',     'Hybrid',    3100, 35200.00, 'Available'),
        ('2T1BURHE0JC200007', @D2, @C2,  'Subaru',     'Outback',      2022, 'Green',    'Petrol',   22400, 28400.00, 'Sold'),
        ('2T1BURHE0JC200008', @D2, NULL, 'Hyundai',    'Ioniq 5',      2024, 'White',    'Electric',  1800, 43900.00, 'Available'),
        ('2T1BURHE0JC200009', @D2, NULL, 'Chevrolet',  'Silverado',    2021, 'Blue',     'Diesel',   41500, 39800.00, 'Available'),
        ('2T1BURHE0JC200010', @D2, NULL, 'Honda',      'Accord',       2023, 'Black',    'Hybrid',   14200, 31200.00, 'Available'),

        ('3FA6P0H78HR300011', @D3, NULL, 'Tesla',      'Model Y',      2024, 'Silver',   'Electric',  2900, 44500.00, 'Available'),
        ('3FA6P0H78HR300012', @D3, @C3,  'BMW',        '330i',         2022, 'White',    'Petrol',   19600, 37400.00, 'Sold'),
        ('3FA6P0H78HR300013', @D3, NULL, 'Kia',        'Sportage',     2023, 'Red',      'Hybrid',   11500, 30900.00, 'Available'),
        ('3FA6P0H78HR300014', @D3, NULL, 'Volkswagen', 'Golf GTI',     2021, 'Gray',     'Petrol',   28300, 27600.00, 'Available'),
        ('3FA6P0H78HR300015', @D3, NULL, 'Ford',       'Mustang',      2023, 'Yellow',   'Petrol',    7400, 41200.00, 'Available'),

        ('5YJ3E1EA7KF400016', @D4, NULL, 'Mercedes',   'Sprinter',     2022, 'White',    'Diesel',   35800, 48500.00, 'Available'),
        ('5YJ3E1EA7KF400017', @D4, @C4,  'Toyota',     'Corolla',      2021, 'Silver',   'Petrol',   29700, 19800.00, 'Sold'),
        ('5YJ3E1EA7KF400018', @D4, NULL, 'Nissan',     'Leaf',         2023, 'Blue',     'Electric',  8600, 25400.00, 'Available'),
        ('5YJ3E1EA7KF400019', @D4, NULL, 'Jeep',       'Grand Cherokee', 2022, 'Black',  'Petrol',   24100, 38900.00, 'Available'),
        ('5YJ3E1EA7KF400020', @D4, NULL, 'Lexus',      'ES 300h',      2024, 'Gray',     'Hybrid',    2200, 45800.00, 'Available');
END
GO
