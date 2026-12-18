# Vehicle Dealership Management System

A complete advanced database course project built with **Microsoft SQL Server (T-SQL)**, **ASP.NET Core 8 Web API (C# + Dapper)**, and **plain HTML/CSS/JavaScript**.

---

## Prerequisites

1. **Microsoft SQL Server** (SQL Server Express or Developer Edition)
2. **SQL Server Management Studio (SSMS)**
3. **.NET 8 SDK** (`dotnet --version` should show `8.0.x`)

---

## Step 1: Set Up the Database in SSMS

Open **SQL Server Management Studio (SSMS)**, connect to your SQL Server instance, and run the three SQL scripts in this exact order:

1. `database/01_schema.sql` — Creates `VehicleDealerDB`, the 3 tables (`Dealers`, `Customers`, `Vehicles`), constraints, indexes, `vw_VehicleDetails` view, and `trg_Vehicles_SetUpdatedAt` trigger.
2. `database/02_procedures.sql` — Creates all 23 stored procedures for `Dealers`, `Customers`, and `Vehicles` (including `sp_SellVehicle`).
3. `database/03_seed.sql` — Inserts sample data: 4 dealers, 8 customers, and 20 vehicles.

> Make sure you execute them in order (`01` -> `02` -> `03`). Use **Execute (F5)** for each file.

---

## Step 2: Configure the Connection String

Open `api/appsettings.json` and update `"DefaultConnection"` with your SQL Server details:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=YOUR_SERVER;Database=VehicleDealerDB;User Id=YOUR_USER;Password=YOUR_PASSWORD;TrustServerCertificate=True;"
  }
}
```

- **If using SQL Server Authentication** (e.g. `sa` on SQL Express):
  `Server=localhost\\SQLEXPRESS;Database=VehicleDealerDB;User Id=sa;Password=YourPassword123;TrustServerCertificate=True;`
- **If using Windows Authentication** (no username/password):
  `Server=localhost\\SQLEXPRESS;Database=VehicleDealerDB;Trusted_Connection=True;TrustServerCertificate=True;`

---

## Step 3: Run the Web API and UI

Open a terminal in the project root folder and run:

```bash
cd api
dotnet restore
dotnet run
```

When the server starts, you will see it listening on `http://localhost:5080`.

---

## URLs

- **Web UI (Home / Vehicles):** `http://localhost:5080/` or `http://localhost:5080/vehicles.html`
- **Customers Page:** `http://localhost:5080/customers.html`
- **Dealers Page:** `http://localhost:5080/dealers.html`
- **Swagger API Documentation:** `http://localhost:5080/swagger`

---

## Troubleshooting

### 1. "Login failed for user ..."
- Double-check your `User Id` and `Password` in `api/appsettings.json`.
- If you normally log into SSMS with Windows Authentication, either switch the connection string to `Trusted_Connection=True;` (removing `User Id` and `Password`) or enable Mixed Mode Authentication in SQL Server Properties -> Security.

### 2. "A connection was successfully established with the server, but then an error occurred during the login process... The certificate chain was issued by an authority that is not trusted"
- Make sure `TrustServerCertificate=True;` is included at the end of your connection string in `api/appsettings.json`.

### 3. "Address already in use" / Port 5080 is busy
- Another program is already using port `5080`, or an older `dotnet run` terminal is still open.
- Close the old terminal, or open `api/Properties/launchSettings.json` and change `http://localhost:5080` to another free port such as `http://localhost:5095`.
