using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Data;

// Uygulamanın gerçek veritabanı bağlantısı. Veriler proje klasöründeki ahenk.db (SQLite) dosyasında tutulur.
public class AhenkDbContext : DbContext
{
    public AhenkDbContext(DbContextOptions<AhenkDbContext> options) : base(options)
    {
    }

    public DbSet<Reservation> Reservations => Set<Reservation>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Reservation>(entity =>
        {
            entity.ToTable("Reservations");
            entity.Property(r => r.CustomerName).HasMaxLength(80);
            entity.Property(r => r.Phone).HasMaxLength(30);
            entity.Property(r => r.SeatingArea).HasMaxLength(30);
            entity.Property(r => r.Note).HasMaxLength(250);
            entity.Property(r => r.Status).HasMaxLength(20);
        });
    }

    // Veritabanı ilk kez oluşturulduğunda örnek kayıtları ekler.
    public static void Seed(AhenkDbContext db)
    {
        if (db.Reservations.Any())
        {
            return;
        }

        db.Reservations.AddRange(
            new Reservation { CustomerName = "Beyza", Phone = "0500 000 00 01", ReservationDate = DateTime.Today.AddDays(1).AddHours(19), GuestCount = 3, SeatingArea = "Şef Masası", IsSpecialOccasion = true, Note = "Doğum günü sürprizi.", Status = "Onaylandı" },
            new Reservation { CustomerName = "Nisa", Phone = "0500 000 00 02", ReservationDate = DateTime.Today.AddDays(2).AddHours(20), GuestCount = 2, SeatingArea = "Teras", Status = "Bekliyor" });
        db.SaveChanges();
    }
}
