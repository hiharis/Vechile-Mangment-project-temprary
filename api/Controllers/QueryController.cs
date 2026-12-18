using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using VehicleDealershipApi.Data;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Controllers;

// Exposes a read-only SQL query endpoint for running custom SELECT queries from query.html.
[ApiController]
[Route("api/[controller]")]
public class QueryController : ControllerBase
{
    private readonly QueryRepository _repository;

    public QueryController(QueryRepository repository)
    {
        _repository = repository;
    }

    // POST /api/query
    // Validates and executes a read-only SELECT query and returns dynamic columns, rows, count, truncation flag, and elapsed time.
    [HttpPost]
    public async Task<ActionResult<SqlQueryResult>> Execute([FromBody] SqlQueryRequest request)
    {
        try
        {
            var result = await _repository.ExecuteReadOnlyQueryAsync(request.Sql);
            return Ok(result);
        }
        catch (ArgumentException ex)
        {
            // Layer 2 validation error (non-SELECT, forbidden keyword, comment, or multiple statements)
            return BadRequest(new { error = ex.Message });
        }
        catch (SqlException ex)
        {
            // Return readable SQL Server errors (syntax error, invalid column/table, permission denied, or timeout)
            return BadRequest(new { error = ex.Message });
        }
    }
}
