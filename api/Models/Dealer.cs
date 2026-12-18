using System.ComponentModel.DataAnnotations;

namespace VehicleDealershipApi.Models;

// Represents a row from the Dealers table.
public class Dealer
{
    public int DealerId { get; set; }
    public string DealerName { get; set; } = string.Empty;
    public string City { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public bool IsDeleted { get; set; }
    public DateTime? DeletedAt { get; set; }
    public DateTime CreatedAt { get; set; }
}

// Input body used when creating or updating a dealer.
public class DealerCreateUpdateDto
{
    [Required(ErrorMessage = "Dealer name is required.")]
    [StringLength(100)]
    public string DealerName { get; set; } = string.Empty;

    [Required(ErrorMessage = "City is required.")]
    [StringLength(100)]
    public string City { get; set; } = string.Empty;

    [Required(ErrorMessage = "Phone number is required.")]
    [StringLength(30)]
    public string Phone { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email is required.")]
    [EmailAddress(ErrorMessage = "Please enter a valid email address.")]
    [StringLength(150)]
    public string Email { get; set; } = string.Empty;
}
