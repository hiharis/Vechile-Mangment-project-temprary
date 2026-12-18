using Microsoft.AspNetCore.Mvc;
using VehicleDealershipApi.Data;
using VehicleDealershipApi.Models;

namespace VehicleDealershipApi.Controllers;

// Exposes REST API endpoints for managing Vehicles, updating prices, and selling vehicles.
[ApiController]
[Route("api/[controller]")]
public class VehiclesController : ControllerBase
{
    private readonly VehicleRepository _repository;

    public VehiclesController(VehicleRepository repository)
    {
        _repository = repository;
    }

    // GET /api/vehicles?search=&page=1&pageSize=10
    // Searches active vehicles with pagination.
    [HttpGet]
    public async Task<ActionResult<PagedResult<Vehicle>>> GetAll(
        [FromQuery] string? search = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10)
    {
        var result = await _repository.SearchAsync(search, page, pageSize);
        return Ok(result);
    }

    // GET /api/vehicles/deleted
    // Lists all soft-deleted vehicles so they can be recovered.
    [HttpGet("deleted")]
    public async Task<ActionResult<IEnumerable<Vehicle>>> GetDeleted()
    {
        var deleted = await _repository.GetDeletedAsync();
        return Ok(deleted);
    }

    // GET /api/vehicles/{id}
    // Gets a single active vehicle by ID.
    [HttpGet("{id:int}")]
    public async Task<ActionResult<Vehicle>> GetById(int id)
    {
        var vehicle = await _repository.GetByIdAsync(id);
        if (vehicle == null)
        {
            return NotFound(new { error = "Vehicle not found." });
        }
        return Ok(vehicle);
    }

    // POST /api/vehicles
    // Creates a new vehicle record.
    [HttpPost]
    public async Task<ActionResult<Vehicle>> Create([FromBody] VehicleCreateUpdateDto dto)
    {
        if (dto.Status == "Sold" && dto.CustomerId == null)
        {
            return BadRequest(new { error = "A Sold vehicle must have a Customer selected." });
        }

        var created = await _repository.AddAsync(dto);
        return CreatedAtAction(nameof(GetById), new { id = created.VehicleId }, created);
    }

    // PUT /api/vehicles/{id}
    // Updates an existing active vehicle.
    [HttpPut("{id:int}")]
    public async Task<ActionResult<Vehicle>> Update(int id, [FromBody] VehicleCreateUpdateDto dto)
    {
        if (dto.Status == "Sold" && dto.CustomerId == null)
        {
            return BadRequest(new { error = "A Sold vehicle must have a Customer selected." });
        }

        var updated = await _repository.UpdateAsync(id, dto);
        return Ok(updated);
    }

    // DELETE /api/vehicles/{id}
    // Soft deletes a vehicle.
    [HttpDelete("{id:int}")]
    public async Task<IActionResult> SoftDelete(int id)
    {
        await _repository.SoftDeleteAsync(id);
        return Ok(new { message = "Vehicle soft-deleted successfully." });
    }

    // POST /api/vehicles/{id}/recover
    // Restores a soft-deleted vehicle back to active inventory.
    [HttpPost("{id:int}/recover")]
    public async Task<ActionResult<Vehicle>> Recover(int id)
    {
        var recovered = await _repository.RecoverAsync(id);
        return Ok(recovered);
    }

    // PATCH /api/vehicles/{id}/price
    // Updates only the price of an active vehicle.
    [HttpPatch("{id:int}/price")]
    public async Task<ActionResult<Vehicle>> UpdatePrice(int id, [FromBody] UpdatePriceDto dto)
    {
        var updated = await _repository.UpdatePriceAsync(id, dto.Price);
        return Ok(updated);
    }

    // POST /api/vehicles/{id}/sell
    // Marks an Available vehicle as Sold to the specified customer inside a SQL transaction.
    [HttpPost("{id:int}/sell")]
    public async Task<ActionResult<Vehicle>> Sell(int id, [FromBody] SellVehicleDto dto)
    {
        var soldVehicle = await _repository.SellAsync(id, dto.CustomerId);
        return Ok(soldVehicle);
    }
}
