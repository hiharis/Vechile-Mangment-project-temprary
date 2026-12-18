using System.Data;
using Dapper;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Data;

// Handles all database operations for Dealers by calling SQL Server stored procedures via Dapper.
public class DealerRepository
{
    private readonly SqlConnectionFactory _connectionFactory;

    public DealerRepository(SqlConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // Searches active dealers with optional search text and pagination (or returns all when all = true).
    public async Task<PagedResult<Dealer>> SearchAsync(string? search, int page, int pageSize, bool all = false)
    {
        int safePage = page < 1 ? 1 : page;
        int effectivePageSize = all ? 0 : (pageSize < 1 ? 10 : Math.Min(pageSize, 100));

        using var connection = _connectionFactory.CreateConnection();
        using var multi = await connection.QueryMultipleAsync(
            "dbo.sp_SearchDealers",
            new { Search = search, Page = safePage, PageSize = effectivePageSize },
            commandType: CommandType.StoredProcedure);

        int totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<Dealer>()).ToList();

        return new PagedResult<Dealer>
        {
            Items = items,
            TotalCount = totalCount,
            Page = all ? 1 : safePage,
            PageSize = all ? totalCount : effectivePageSize
        };
    }

    // Gets a single active dealer by ID using sp_GetDealerById.
    public async Task<Dealer?> GetByIdAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<Dealer>(
            "dbo.sp_GetDealerById",
            new { DealerId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Adds a new dealer using sp_AddDealer and returns the created record.
    public async Task<Dealer> AddAsync(DealerCreateUpdateDto dto)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Dealer>(
            "dbo.sp_AddDealer",
            new
            {
                DealerName = dto.DealerName.Trim(),
                City = dto.City.Trim(),
                Phone = dto.Phone.Trim(),
                Email = dto.Email.Trim()
            },
            commandType: CommandType.StoredProcedure);
    }

    // Updates an active dealer using sp_UpdateDealer and returns the updated record.
    public async Task<Dealer> UpdateAsync(int id, DealerCreateUpdateDto dto)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Dealer>(
            "dbo.sp_UpdateDealer",
            new
            {
                DealerId = id,
                DealerName = dto.DealerName.Trim(),
                City = dto.City.Trim(),
                Phone = dto.Phone.Trim(),
                Email = dto.Email.Trim()
            },
            commandType: CommandType.StoredProcedure);
    }

    // Soft deletes a dealer using sp_SoftDeleteDealer (blocks if dealer has active vehicles).
    public async Task SoftDeleteAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            "dbo.sp_SoftDeleteDealer",
            new { DealerId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Recovers a soft-deleted dealer using sp_RecoverDealer.
    public async Task<Dealer> RecoverAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Dealer>(
            "dbo.sp_RecoverDealer",
            new { DealerId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Returns all soft-deleted dealers using sp_GetDeletedDealers.
    public async Task<IEnumerable<Dealer>> GetDeletedAsync()
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QueryAsync<Dealer>(
            "dbo.sp_GetDeletedDealers",
            commandType: CommandType.StoredProcedure);
    }
}
