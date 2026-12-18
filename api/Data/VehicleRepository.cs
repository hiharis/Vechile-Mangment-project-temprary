using System.Data;
using Dapper;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Data;

// Handles all database operations for Vehicles by calling SQL Server stored procedures via Dapper.
public class VehicleRepository
{
    private readonly SqlConnectionFactory _connectionFactory;

    public VehicleRepository(SqlConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // Searches active vehicles with pagination using sp_SearchVehicles.
    public async Task<PagedResult<Vehicle>> SearchAsync(string? search, int page, int pageSize)
    {
        int safePage = page < 1 ? 1 : page;
        int safePageSize = pageSize < 1 ? 10 : Math.Min(pageSize, 100);

        using var connection = _connectionFactory.CreateConnection();
        using var multi = await connection.QueryMultipleAsync(
            "dbo.sp_SearchVehicles",
            new { Search = search, Page = safePage, PageSize = safePageSize },
            commandType: CommandType.StoredProcedure);

        int totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<Vehicle>()).ToList();

        return new PagedResult<Vehicle>
        {
            Items = items,
            TotalCount = totalCount,
            Page = safePage,
            PageSize = safePageSize
        };
    }

    // Gets a single active vehicle (with dealer and customer names) using sp_GetVehicleById.
    public async Task<Vehicle?> GetByIdAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<Vehicle>(
            "dbo.sp_GetVehicleById",
            new { VehicleId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Adds a new vehicle using sp_AddVehicle and returns the created record.
    public async Task<Vehicle> AddAsync(VehicleCreateUpdateDto dto)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Vehicle>(
            "dbo.sp_AddVehicle",
            new
            {
                VIN = dto.VIN.Trim(),
                dto.DealerId,
                dto.CustomerId,
                Make = dto.Make.Trim(),
                Model = dto.Model.Trim(),
                dto.Year,
                Color = dto.Color.Trim(),
                dto.FuelType,
                dto.Mileage,
                dto.Price,
                dto.Status
            },
            commandType: CommandType.StoredProcedure);
    }

    // Updates an active vehicle using sp_UpdateVehicle and returns the updated record.
    public async Task<Vehicle> UpdateAsync(int id, VehicleCreateUpdateDto dto)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Vehicle>(
            "dbo.sp_UpdateVehicle",
            new
            {
                VehicleId = id,
                VIN = dto.VIN.Trim(),
                dto.DealerId,
                dto.CustomerId,
                Make = dto.Make.Trim(),
                Model = dto.Model.Trim(),
                dto.Year,
                Color = dto.Color.Trim(),
                dto.FuelType,
                dto.Mileage,
                dto.Price,
                dto.Status
            },
            commandType: CommandType.StoredProcedure);
    }

    // Soft deletes a vehicle using sp_SoftDeleteVehicle.
    public async Task SoftDeleteAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            "dbo.sp_SoftDeleteVehicle",
            new { VehicleId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Recovers a soft-deleted vehicle using sp_RecoverVehicle.
    public async Task<Vehicle> RecoverAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Vehicle>(
            "dbo.sp_RecoverVehicle",
            new { VehicleId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Returns all soft-deleted vehicles using sp_GetDeletedVehicles.
    public async Task<IEnumerable<Vehicle>> GetDeletedAsync()
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QueryAsync<Vehicle>(
            "dbo.sp_GetDeletedVehicles",
            commandType: CommandType.StoredProcedure);
    }

    // Updates only the vehicle price using sp_UpdateVehiclePrice.
    public async Task<Vehicle> UpdatePriceAsync(int id, decimal newPrice)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Vehicle>(
            "dbo.sp_UpdateVehiclePrice",
            new { VehicleId = id, NewPrice = newPrice },
            commandType: CommandType.StoredProcedure);
    }

    // Sells an available vehicle to a customer inside a SQL transaction via sp_SellVehicle.
    public async Task<Vehicle> SellAsync(int id, int customerId)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Vehicle>(
            "dbo.sp_SellVehicle",
            new { VehicleId = id, CustomerId = customerId },
            commandType: CommandType.StoredProcedure);
    }
}
