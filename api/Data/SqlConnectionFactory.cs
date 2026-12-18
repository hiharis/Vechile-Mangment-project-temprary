using System.Data;
using Microsoft.Data.SqlClient;

namespace VehicleDealershipApi.Data;

// Creates SQL Server database connections using the DefaultConnection string in appsettings.json.
public class SqlConnectionFactory
{
    private readonly string _connectionString;

    public SqlConnectionFactory(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("Connection string 'DefaultConnection' was not found.");
    }

    // Opens and returns a new SqlConnection instance for Dapper queries.
    public IDbConnection CreateConnection()
    {
        return new SqlConnection(_connectionString);
    }
}
