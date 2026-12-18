using System.ComponentModel.DataAnnotations;

namespace VehicleDealershipApi.Models;

// Represents a vehicle row returned from vw_VehicleDetails (includes DealerName and CustomerName).
public class Vehicle
{
    public int VehicleId { get; set; }
    public string VIN { get; set; } = string.Empty;
    public int DealerId { get; set; }
    public string DealerName { get; set; } = string.Empty;
    public string DealerCity { get; set; } = string.Empty;
    public int? CustomerId { get; set; }
    public string? CustomerName { get; set; }
    public string Make { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public int Year { get; set; }
    public string Color { get; set; } = string.Empty;
    public string FuelType { get; set; } = string.Empty;
    public int Mileage { get; set; }
    public decimal Price { get; set; }
    public string Status { get; set; } = "Available";
    public bool IsDeleted { get; set; }
    public DateTime? DeletedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

// Input body used when creating or updating a vehicle.
public class VehicleCreateUpdateDto
{
    [Required(ErrorMessage = "VIN is required.")]
    [StringLength(30)]
    public string VIN { get; set; } = string.Empty;

    [Range(1, int.MaxValue, ErrorMessage = "Please select a valid dealer.")]
    public int DealerId { get; set; }

    public int? CustomerId { get; set; }

    [Required(ErrorMessage = "Make is required.")]
    [StringLength(50)]
    public string Make { get; set; } = string.Empty;

    [Required(ErrorMessage = "Model is required.")]
    [StringLength(50)]
    public string Model { get; set; } = string.Empty;

    [Range(1990, 2030, ErrorMessage = "Year must be between 1990 and 2030.")]
    public int Year { get; set; }

    [Required(ErrorMessage = "Color is required.")]
    [StringLength(30)]
    public string Color { get; set; } = string.Empty;

    [Required(ErrorMessage = "Fuel type is required.")]
    [RegularExpression("^(Petrol|Diesel|Hybrid|Electric)$", ErrorMessage = "FuelType must be Petrol, Diesel, Hybrid, or Electric.")]
    public string FuelType { get; set; } = "Petrol";

    [Range(0, int.MaxValue, ErrorMessage = "Mileage cannot be negative.")]
    public int Mileage { get; set; }

    [Range(typeof(decimal), "0.01", "999999999.99", ErrorMessage = "Price must be greater than 0.")]
    public decimal Price { get; set; }

    [Required(ErrorMessage = "Status is required.")]
    [RegularExpression("^(Available|Sold)$", ErrorMessage = "Status must be Available or Sold.")]
    public string Status { get; set; } = "Available";
}

// Input body for PATCH /api/vehicles/{id}/price.
public class UpdatePriceDto
{
    [Range(typeof(decimal), "0.01", "999999999.99", ErrorMessage = "Price must be greater than 0.")]
    public decimal Price { get; set; }
}

// Input body for POST /api/vehicles/{id}/sell.
public class SellVehicleDto
{
    [Range(1, int.MaxValue, ErrorMessage = "Please select a valid customer.")]
    public int CustomerId { get; set; }
}
