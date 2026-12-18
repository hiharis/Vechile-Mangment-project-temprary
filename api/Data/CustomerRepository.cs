using System.Data;
using Dapper;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Data;

// Handles all database operations for Customers by calling SQL Server stored procedures via Dapper.
public class CustomerRepository
{
    private readonly SqlConnectionFactory _connectionFactory;

    public CustomerRepository(SqlConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // Searches active customers with optional search text and pagination (or returns all when all = true).
    public async Task<PagedResult<Customer>> SearchAsync(string? search, int page, int pageSize, bool all = false)
    {
        int safePage = page < 1 ? 1 : page;
        int effectivePageSize = all ? 0 : (pageSize < 1 ? 10 : Math.Min(pageSize, 100));

        using var connection = _connectionFactory.CreateConnection();
        using var multi = await connection.QueryMultipleAsync(
            "dbo.sp_SearchCustomers",
            new { Search = search, Page = safePage, PageSize = effectivePageSize },
            commandType: CommandType.StoredProcedure);

        int totalCount = await multi.ReadSingleAsync<int>();
        var items = (await multi.ReadAsync<Customer>()).ToList();

        return new PagedResult<Customer>
        {
            Items = items,
            TotalCount = totalCount,
            Page = all ? 1 : safePage,
            PageSize = all ? totalCount : effectivePageSize
        };
    }

    // Gets a single active customer by ID using sp_GetCustomerById.
    public async Task<Customer?> GetByIdAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<Customer>(
            "dbo.sp_GetCustomerById",
            new { CustomerId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Adds a new customer using sp_AddCustomer and returns the created record.
    public async Task<Customer> AddAsync(CustomerCreateUpdateDto dto)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Customer>(
            "dbo.sp_AddCustomer",
            new
            {
                FullName = dto.FullName.Trim(),
                Phone = dto.Phone.Trim(),
                Email = dto.Email.Trim(),
                Address = dto.Address.Trim()
            },
            commandType: CommandType.StoredProcedure);
    }

    // Updates an active customer using sp_UpdateCustomer and returns the updated record.
    public async Task<Customer> UpdateAsync(int id, CustomerCreateUpdateDto dto)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Customer>(
            "dbo.sp_UpdateCustomer",
            new
            {
                CustomerId = id,
                FullName = dto.FullName.Trim(),
                Phone = dto.Phone.Trim(),
                Email = dto.Email.Trim(),
                Address = dto.Address.Trim()
            },
            commandType: CommandType.StoredProcedure);
    }

    // Soft deletes a customer using sp_SoftDeleteCustomer.
    public async Task SoftDeleteAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            "dbo.sp_SoftDeleteCustomer",
            new { CustomerId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Recovers a soft-deleted customer using sp_RecoverCustomer.
    public async Task<Customer> RecoverAsync(int id)
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<Customer>(
            "dbo.sp_RecoverCustomer",
            new { CustomerId = id },
            commandType: CommandType.StoredProcedure);
    }

    // Returns all soft-deleted customers using sp_GetDeletedCustomers.
    public async Task<IEnumerable<Customer>> GetDeletedAsync()
    {
        using var connection = _connectionFactory.CreateConnection();
        return await connection.QueryAsync<Customer>(
            "dbo.sp_GetDeletedCustomers",
            commandType: CommandType.StoredProcedure);
    }
}
