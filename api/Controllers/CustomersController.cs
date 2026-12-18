using Microsoft.AspNetCore.Mvc;
using VehicleDealershipApi.Data;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Controllers;

// Exposes REST API endpoints for managing Customers.
[ApiController]
[Route("api/[controller]")]
public class CustomersController : ControllerBase
{
    private readonly CustomerRepository _repository;

    public CustomersController(CustomerRepository repository)
    {
        _repository = repository;
    }

    // GET /api/customers?search=&page=1&pageSize=10&all=false
    // Searches active customers with pagination, or returns all customers when all=true for dropdowns.
    [HttpGet]
    public async Task<ActionResult<PagedResult<Customer>>> GetAll(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10,
        [FromQuery] bool all = false)
    {
        var result = await _repository.SearchAsync(search, page, pageSize, all);
        return Ok(result);
    }

    // GET /api/customers/deleted
    // Lists all soft-deleted customers so they can be recovered.
    [HttpGet("deleted")]
    public async Task<ActionResult<IEnumerable<Customer>>> GetDeleted()
    {
        var deleted = await _repository.GetDeletedAsync();
        return Ok(deleted);
    }

    // GET /api/customers/{id}
    // Gets a single active customer by ID.
    [HttpGet("{id:int}")]
    public async Task<ActionResult<Customer>> GetById(int id)
    {
        var customer = await _repository.GetByIdAsync(id);
        if (customer == null)
        {
            return NotFound(new { error = "Customer not found." });
        }
        return Ok(customer);
    }

    // POST /api/customers
    // Creates a new customer record.
    [HttpPost]
    public async Task<ActionResult<Customer>> Create([FromBody] CustomerCreateUpdateDto dto)
    {
        var created = await _repository.AddAsync(dto);
        return CreatedAtAction(nameof(GetById), new { id = created.CustomerId }, created);
    }

    // PUT /api/customers/{id}
    // Updates an existing active customer.
    [HttpPut("{id:int}")]
    public async Task<ActionResult<Customer>> Update(int id, [FromBody] CustomerCreateUpdateDto dto)
    {
        var updated = await _repository.UpdateAsync(id, dto);
        return Ok(updated);
    }

    // DELETE /api/customers/{id}
    // Soft deletes a customer.
    [HttpDelete("{id:int}")]
    public async Task<IActionResult> SoftDelete(int id)
    {
        await _repository.SoftDeleteAsync(id);
        return Ok(new { message = "Customer soft-deleted successfully." });
    }

    // POST /api/customers/{id}/recover
    // Restores a soft-deleted customer back to active status.
    [HttpPost("{id:int}/recover")]
    public async Task<ActionResult<Customer>> Recover(int id)
    {
        var recovered = await _repository.RecoverAsync(id);
        return Ok(recovered);
    }
}
