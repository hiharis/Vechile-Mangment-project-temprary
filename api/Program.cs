using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using VehicleDealershipApi.Data;

var builder = WebApplication.CreateBuilder(args);

// Add controllers and customize validation errors into a simple { error: "..." } JSON shape
builder.Services.AddControllers()
    .ConfigureApiBehaviorOptions(options =>
    {
        options.InvalidModelStateResponseFactory = context =>
        {
            var firstError = context.ModelState.Values
                .SelectMany(v => v.Errors)
                .Select(e => e.ErrorMessage)
                .FirstOrDefault() ?? "Invalid input data.";

            return new BadRequestObjectResult(new { error = firstError });
        };
    });

// Enable Swagger for testing and exploring all API endpoints
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// Allow browser requests from any origin during local development
builder.Services.AddCors(options =>
{
    options.AddDefaultPolicy(policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyMethod()
              .AllowAnyHeader();
    });
});

// Register the SQL connection factory and Dapper repositories for dependency injection
builder.Services.AddSingleton<SqlConnectionFactory>();
builder.Services.AddScoped<DealerRepository>();
builder.Services.AddScoped<CustomerRepository>();
builder.Services.AddScoped<VehicleRepository>();
builder.Services.AddScoped<QueryRepository>();

var app = builder.Build();

// Convert database and server exceptions into clear JSON error messages
app.UseExceptionHandler(errorApp =>
{
    errorApp.Run(async context =>
    {
        context.Response.ContentType = "application/json";
        var exception = context.Features.Get<IExceptionHandlerFeature>()?.Error;

        if (exception is SqlException sqlEx)
        {
            // Custom THROW errors (50000-50099) raised by our stored procedures
            if (sqlEx.Number >= 50000 && sqlEx.Number <= 50099)
            {
                context.Response.StatusCode = StatusCodes.Status400BadRequest;
                await context.Response.WriteAsJsonAsync(new { error = sqlEx.Message });
                return;
            }

            // Duplicate Email or VIN (UNIQUE constraint violation)
            if (sqlEx.Number == 2627 || sqlEx.Number == 2601)
            {
                context.Response.StatusCode = StatusCodes.Status409Conflict;
                await context.Response.WriteAsJsonAsync(new { error = "A record with that Email or VIN already exists." });
                return;
            }

            // CHECK or FOREIGN KEY constraint violation
            if (sqlEx.Number == 547)
            {
                context.Response.StatusCode = StatusCodes.Status400BadRequest;
                await context.Response.WriteAsJsonAsync(new { error = "Invalid field value or related dealer/customer reference." });
                return;
            }
        }

        context.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await context.Response.WriteAsJsonAsync(new { error = exception?.Message ?? "An unexpected error occurred." });
    });
});

app.UseSwagger();
app.UseSwaggerUI();

app.UseCors();

// Serve index.html and static HTML/CSS/JS files from api/wwwroot/
app.UseDefaultFiles();
app.UseStaticFiles();

app.MapControllers();

app.Run();
