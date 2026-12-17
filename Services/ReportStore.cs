using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Services;

// Yönetici raporları: tamamı PostgreSQL view'larından okunur.
public class ReportStore
{
    private readonly AhenkDbContext _db;

    public ReportStore(AhenkDbContext db)
    {
        _db = db;
    }

    public ReportsViewModel GetReports()
    {
        return new ReportsViewModel
        {
            Occupancy = _db.DailyOccupancy.AsNoTracking()
                .OrderByDescending(row => row.Date).ThenBy(row => row.Area)
                .Take(20)
                .ToList(),
            PopularDishes = _db.PopularDishes.AsNoTracking()
                .OrderBy(row => row.Rank).ThenBy(row => row.Name)
                .Take(10)
                .ToList(),
            Customers = _db.CustomerSummaries.AsNoTracking()
                .OrderByDescending(row => row.ReservationCount).ThenBy(row => row.CustomerId)
                .ToList()
        };
    }
}
