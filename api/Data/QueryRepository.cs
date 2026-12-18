using System.Data;
using System.Diagnostics;
using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Data;

// Validates and executes read-only SELECT queries using SqlDataReader so any columns can be returned dynamically.
public class QueryRepository
{
    private const int MaxRows = 500;
    private const int TimeoutSeconds = 10;

    // Matches single-quoted SQL string literals (including escaped '' quotes) so string values are ignored when checking keywords.
    private static readonly Regex StringLiteralRegex = new(@"'(?:''|[^'])*'", RegexOptions.Compiled);

    // Matches queries that start with SELECT or WITH (case-insensitive).
    private static readonly Regex StartsWithSelectOrWithRegex = new(@"^\s*(SELECT|WITH)\b", RegexOptions.IgnoreCase | RegexOptions.Compiled);

    // Matches dangerous SQL keywords as whole words so column names like CreatedAt, UpdatedAt, and IsDeleted are still allowed.
    private static readonly Regex ForbiddenKeywordRegex = new(
        @"\b(INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|TRUNCATE|EXEC|EXECUTE|MERGE|GRANT|REVOKE|DENY|SHUTDOWN|BACKUP|RESTORE|OPENROWSET|OPENQUERY|OPENDATASOURCE|INTO|WAITFOR|DBCC)\b|\b(?:xp_|sp_)[a-zA-Z0-9_]*",
        RegexOptions.IgnoreCase | RegexOptions.Compiled);

    private readonly SqlConnectionFactory _connectionFactory;

    public QueryRepository(SqlConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // Layer 2: Validates that the user entered a single read-only SELECT or WITH query with no comments or write/admin keywords.
    public static string ValidateReadOnlySql(string? rawSql)
    {
        if (string.IsNullOrWhiteSpace(rawSql))
        {
            throw new ArgumentException("Only SELECT queries are allowed. Please enter a SQL query.");
        }

        string trimmed = rawSql.Trim();

        // Reject SQL line comments (--) and block comments (/* */) so attackers cannot hide commands inside comments.
        if (trimmed.Contains("--", StringComparison.Ordinal) ||
            trimmed.Contains("/*", StringComparison.Ordinal) ||
            trimmed.Contains("*/", StringComparison.Ordinal))
        {
            throw new ArgumentException("Only SELECT queries are allowed. SQL comments (-- or /* */) are not permitted.");
        }

        // Remove valid single-quoted string literals before inspecting semicolons and keywords.
        string sqlWithoutStrings = StringLiteralRegex.Replace(trimmed, " ");

        // If any single quote remains after removing closed literals, there is an unclosed string literal.
        if (sqlWithoutStrings.Contains('\''))
        {
            throw new ArgumentException("Only SELECT queries are allowed. Please check for unclosed quotes in your query.");
        }

        // Allow at most one optional trailing semicolon at the very end, and reject any semicolon followed by another statement.
        string trimmedNoStrings = sqlWithoutStrings.TrimEnd();
        if (trimmedNoStrings.EndsWith(';'))
        {
            trimmedNoStrings = trimmedNoStrings[..^1].TrimEnd();
        }

        if (trimmedNoStrings.Contains(';'))
        {
            throw new ArgumentException("Only SELECT queries are allowed. Multiple SQL statements (;) are not permitted.");
        }

        // Require the statement to begin with SELECT or WITH (Common Table Expression).
        if (!StartsWithSelectOrWithRegex.IsMatch(trimmedNoStrings))
        {
            throw new ArgumentException("Only SELECT queries are allowed. Your query must start with SELECT or WITH.");
        }

        // Reject dangerous write, schema, permission, or system procedure keywords as whole words.
        Match forbiddenMatch = ForbiddenKeywordRegex.Match(trimmedNoStrings);
        if (forbiddenMatch.Success)
        {
            throw new ArgumentException($"Only SELECT queries are allowed. Keyword '{forbiddenMatch.Value}' is not permitted.");
        }

        // Strip a single trailing semicolon from the actual SQL sent to SQL Server.
        return trimmed.EndsWith(';') ? trimmed[..^1].TrimEnd() : trimmed;
    }

    // Executes the validated SELECT query under Layer 1 (read-only user) and Layer 3 (rollback transaction, 10s timeout, 500-row cap).
    public async Task<SqlQueryResult> ExecuteReadOnlyQueryAsync(string rawSql)
    {
        string validatedSql = ValidateReadOnlySql(rawSql);

        var stopwatch = Stopwatch.StartNew();
        var result = new SqlQueryResult();

        await using SqlConnection connection = _connectionFactory.CreateReadOnlyConnection();
        await connection.OpenAsync();

        // Layer 3: Wrap execution in a transaction that is ALWAYS rolled back even if anything slips through.
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(IsolationLevel.ReadCommitted);

        try
        {
            await using var command = new SqlCommand(validatedSql, connection, transaction)
            {
                CommandType = CommandType.Text,
                CommandTimeout = TimeoutSeconds
            };

            await using SqlDataReader reader = await command.ExecuteReaderAsync();

            // Read column names dynamically from whatever columns the query returned.
            for (int i = 0; i < reader.FieldCount; i++)
            {
                string colName = reader.GetName(i);
                result.Columns.Add(string.IsNullOrWhiteSpace(colName) ? $"Column{i + 1}" : colName);
            }

            // Read at most 500 rows to protect browser and server memory.
            while (await reader.ReadAsync())
            {
                if (result.Rows.Count >= MaxRows)
                {
                    result.Truncated = true;
                    command.Cancel();
                    break;
                }

                var row = new List<object?>(reader.FieldCount);
                for (int i = 0; i < reader.FieldCount; i++)
                {
                    if (await reader.IsDBNullAsync(i))
                    {
                        row.Add(null);
                    }
                    else
                    {
                        object value = reader.GetValue(i);
                        row.Add(value is byte[] bytes ? Convert.ToHexString(bytes) : value);
                    }
                }

                result.Rows.Add(row);
            }
        }
        finally
        {
            // Always roll back the transaction so no changes can ever persist.
            try
            {
                if (transaction.Connection != null)
                {
                    await transaction.RollbackAsync();
                }
            }
            catch
            {
                // Ignore rollback failures if the connection already closed or timed out.
            }
        }

        stopwatch.Stop();
        result.RowCount = result.Rows.Count;
        result.ElapsedMs = stopwatch.ElapsedMilliseconds;
        return result;
    }
}
