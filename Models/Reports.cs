namespace RestaurantReservationSystem.Models;

// Raporlar sayfasındaki tablolar. Her biri bir PostgreSQL view'ından okunur.

// v_gunluk_doluluk
public class DailyOccupancy
{
    public DateOnly Date { get; set; }
    public string Area { get; set; } = string.Empty;
    public long ReservationCount { get; set; }
    public long GuestCount { get; set; }
    public long Capacity { get; set; }
    public decimal? OccupancyPercent { get; set; }
}

// v_populer_yemekler
public class PopularDish
{
    public int MenuId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public long TotalQuantity { get; set; }
    public long ReservationCount { get; set; }
    public decimal TotalRevenue { get; set; }
    public long Rank { get; set; }
}

// v_musteri_ozeti_maskeli (telefon ve e-posta maskelenmiş gelir)
public class CustomerSummary
{
    public int CustomerId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string? Email { get; set; }
    public long ReservationCount { get; set; }
    public long CancelledCount { get; set; }
    public DateTime? LastReservation { get; set; }
    public decimal TotalPreOrder { get; set; }
}

public class ReportsViewModel
{
    public IReadOnlyList<DailyOccupancy> Occupancy { get; init; } = [];
    public IReadOnlyList<PopularDish> PopularDishes { get; init; } = [];
    public IReadOnlyList<CustomerSummary> Customers { get; init; } = [];
}
