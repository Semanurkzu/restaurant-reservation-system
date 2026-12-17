using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Services;

// Menü artık kod içinde değil, veritabanındadır (v_menu_detay view'ı).
public class MenuStore
{
    private readonly AhenkDbContext _db;

    public MenuStore(AhenkDbContext db)
    {
        _db = db;
    }

    public IReadOnlyList<MenuItem> GetAll(string? category = null)
    {
        var query = _db.MenuItems.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(category))
        {
            query = query.Where(item => item.Category == category);
        }

        return query.OrderBy(item => item.Id).ToList();
    }

    public IReadOnlyList<string> GetCategories()
    {
        return _db.MenuItems.AsNoTracking()
            .GroupBy(item => new { item.Category, item.CategoryOrder })
            .OrderBy(group => group.Key.CategoryOrder)
            .Select(group => group.Key.Category)
            .ToList();
    }

    public MenuItem? Find(int id)
    {
        return _db.MenuItems.AsNoTracking().FirstOrDefault(item => item.Id == id);
    }

    public IReadOnlyList<MenuItem> GetRelated(MenuItem item, int count)
    {
        return _db.MenuItems.AsNoTracking()
            .Where(other => other.Category == item.Category && other.Id != item.Id)
            .OrderBy(other => other.Id)
            .Take(count)
            .ToList();
    }
}
