using System.Data;
using Microsoft.Data.SqlClient;

namespace VehicleDealershipApi.Data;

// Creates SQL Server database connections using DefaultConnection and ReadOnlyConnection in appsettings.json.
public class SqlConnectionFactory
{
    private readonly string _connectionString;
    private readonly string _readOnlyConnectionString;

    public SqlConnectionFactory(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("Connection string 'DefaultConnection' was not found.");

        string? readOnly = configuration.GetConnectionString("ReadOnlyConnection");
        _readOnlyConnectionString = IsPlaceholderOrEmpty(readOnly) ? _connectionString : readOnly!;
    }

    // Opens and returns a new SqlConnection instance for Dapper stored procedure calls.
    public IDbConnection CreateConnection()
    {
        return new SqlConnection(_connectionString);
    }

    // Returns a read-only SqlConnection (using dealer_reader if configured, or falling back to DefaultConnection).
    public SqlConnection CreateReadOnlyConnection()
    {
        return new SqlConnection(_readOnlyConnectionString);
    }

    private static bool IsPlaceholderOrEmpty(string? connectionString)
    {
        if (string.IsNullOrWhiteSpace(connectionString))
        {
            return true;
        }

        return connectionString.Contains("YOUR_SERVER", StringComparison.OrdinalIgnoreCase)
            || connectionString.Contains("YOUR_USER", StringComparison.OrdinalIgnoreCase)
            || connectionString.Contains("YOUR_PASSWORD", StringComparison.OrdinalIgnoreCase)
            || connectionString.Contains("YOUR_READONLY_PASSWORD", StringComparison.OrdinalIgnoreCase);
    }
}
