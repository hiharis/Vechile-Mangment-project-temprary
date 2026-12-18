using System.ComponentModel.DataAnnotations;

namespace VehicleDealershipApi.Models;

// Request body sent from query.html to POST /api/query.
public class SqlQueryRequest
{
    [Required(ErrorMessage = "Please enter a SQL query.")]
    public string Sql { get; set; } = string.Empty;
}

// Response returned by POST /api/query containing dynamic columns, rows, and stats.
public class SqlQueryResult
{
    public List<string> Columns { get; set; } = new();
    public List<List<object?>> Rows { get; set; } = new();
    public int RowCount { get; set; }
    public bool Truncated { get; set; }
    public long ElapsedMs { get; set; }
}
