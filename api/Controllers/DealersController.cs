using Microsoft.AspNetCore.Mvc;
using VehicleDealershipApi.Data;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Controllers;

// Exposes REST API endpoints for managing Dealers.
[ApiController]
[Route("api/[controller]")]
public class DealersController : ControllerBase
{
    private readonly DealerRepository _repository;

    public DealersController(DealerRepository repository)
    {
        _repository = repository;
    }

    // GET /api/dealers?search=&page=1&pageSize=10&all=false
    // Searches active dealers with pagination, or returns all dealers when all=true for dropdowns.
    [HttpGet]
    public async Task<ActionResult<PagedResult<Dealer>>> GetAll(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10,
        [FromQuery] bool all = false)
    {
        var result = await _repository.SearchAsync(search, page, pageSize, all);
        return Ok(result);
    }

    // GET /api/dealers/deleted
    // Lists all soft-deleted dealers so they can be recovered.
    [HttpGet("deleted")]
    public async Task<ActionResult<IEnumerable<Dealer>>> GetDeleted()
    {
        var deleted = await _repository.GetDeletedAsync();
        return Ok(deleted);
    }

    // GET /api/dealers/{id}
    // Gets a single active dealer by ID.
    [HttpGet("{id:int}")]
    public async Task<ActionResult<Dealer>> GetById(int id)
    {
        var dealer = await _repository.GetByIdAsync(id);
        if (dealer == null)
        {
            return NotFound(new { error = "Dealer not found." });
        }
        return Ok(dealer);
    }

    // POST /api/dealers
    // Creates a new dealer record.
    [HttpPost]
    public async Task<ActionResult<Dealer>> Create([FromBody] DealerCreateUpdateDto dto)
    {
        var created = await _repository.AddAsync(dto);
        return CreatedAtAction(nameof(GetById), new { id = created.DealerId }, created);
    }

    // PUT /api/dealers/{id}
    // Updates an existing active dealer.
    [HttpPut("{id:int}")]
    public async Task<ActionResult<Dealer>> Update(int id, [FromBody] DealerCreateUpdateDto dto)
    {
        var updated = await _repository.UpdateAsync(id, dto);
        return Ok(updated);
    }

    // DELETE /api/dealers/{id}
    // Soft deletes a dealer (returns 400 error if the dealer still has active vehicles).
    [HttpDelete("{id:int}")]
    public async Task<IActionResult> SoftDelete(int id)
    {
        await _repository.SoftDeleteAsync(id);
        return Ok(new { message = "Dealer soft-deleted successfully." });
    }

    // POST /api/dealers/{id}/recover
    // Restores a soft-deleted dealer back to active status.
    [HttpPost("{id:int}/recover")]
    public async Task<ActionResult<Dealer>> Recover(int id)
    {
        var recovered = await _repository.RecoverAsync(id);
        return Ok(recovered);
    }
}
