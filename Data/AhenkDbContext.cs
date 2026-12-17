using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Data;

// PostgreSQL bağlantısı. Uygulama tablolara doğrudan erişmez:
// okuma işlemleri view'lardan yapılır, yazma işlemleri ise stored procedure'lerle
// (bkz. ReservationStore). Veritabanı yapısı database/ klasöründeki SQL dosyalarındadır.
public class AhenkDbContext : DbContext
{
    public AhenkDbContext(DbContextOptions<AhenkDbContext> options) : base(options)
    {
    }

    public DbSet<Reservation> Reservations => Set<Reservation>();
    public DbSet<MenuItem> MenuItems => Set<MenuItem>();
    public DbSet<DailyOccupancy> DailyOccupancy => Set<DailyOccupancy>();
    public DbSet<PopularDish> PopularDishes => Set<PopularDish>();
    public DbSet<CustomerSummary> CustomerSummaries => Set<CustomerSummary>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.HasDefaultSchema("ahenk");

        modelBuilder.Entity<Reservation>(entity =>
        {
            entity.ToView("v_rezervasyon_liste");
            entity.HasKey(r => r.Id);
            entity.Property(r => r.Id).HasColumnName("rezervasyon_id");
            entity.Property(r => r.CustomerName).HasColumnName("ad_soyad");
            entity.Property(r => r.Phone).HasColumnName("telefon");
            entity.Property(r => r.ReservationDate).HasColumnName("baslangic").HasColumnType("timestamp without time zone");
            entity.Property(r => r.GuestCount).HasColumnName("kisi_sayisi").HasConversion<short>();
            entity.Property(r => r.SeatingArea).HasColumnName("alan");
            entity.Property(r => r.TableNumber).HasColumnName("masa_no");
            entity.Property(r => r.IsSpecialOccasion).HasColumnName("ozel_gun");
            entity.Property(r => r.Note).HasColumnName("ozel_not");
            entity.Property(r => r.Status).HasColumnName("durum");
            entity.Property(r => r.PreOrderTotal).HasColumnName("on_siparis_tutari");
        });

        modelBuilder.Entity<MenuItem>(entity =>
        {
            entity.ToView("v_menu_detay");
            entity.HasKey(m => m.Id);
            entity.Property(m => m.Id).HasColumnName("menu_id");
            entity.Property(m => m.Name).HasColumnName("ad");
            entity.Property(m => m.Description).HasColumnName("aciklama");
            entity.Property(m => m.Category).HasColumnName("kategori");
            entity.Property(m => m.CategoryOrder).HasColumnName("kategori_sira");
            entity.Property(m => m.Price).HasColumnName("fiyat");
            entity.Property(m => m.AccentClass).HasColumnName("renk_sinifi");
            entity.Property(m => m.IsChefSpecial).HasColumnName("sef_ozel");
            entity.Property(m => m.InspiredBy).HasColumnName("ilham_veren_sef");
            entity.Ignore(m => m.ImagePath);
            entity.Ignore(m => m.ImageCredit);
        });

        modelBuilder.Entity<DailyOccupancy>(entity =>
        {
            entity.ToView("v_gunluk_doluluk");
            entity.HasNoKey();
            entity.Property(d => d.Date).HasColumnName("tarih");
            entity.Property(d => d.Area).HasColumnName("alan");
            entity.Property(d => d.ReservationCount).HasColumnName("rezervasyon_sayisi");
            entity.Property(d => d.GuestCount).HasColumnName("misafir_sayisi");
            entity.Property(d => d.Capacity).HasColumnName("alan_kapasitesi");
            entity.Property(d => d.OccupancyPercent).HasColumnName("doluluk_yuzdesi");
        });

        modelBuilder.Entity<PopularDish>(entity =>
        {
            entity.ToView("v_populer_yemekler");
            entity.HasNoKey();
            entity.Property(p => p.MenuId).HasColumnName("menu_id");
            entity.Property(p => p.Name).HasColumnName("ad");
            entity.Property(p => p.Category).HasColumnName("kategori");
            entity.Property(p => p.TotalQuantity).HasColumnName("toplam_adet");
            entity.Property(p => p.ReservationCount).HasColumnName("rezervasyon_sayisi");
            entity.Property(p => p.TotalRevenue).HasColumnName("toplam_ciro");
            entity.Property(p => p.Rank).HasColumnName("sira");
        });

        modelBuilder.Entity<CustomerSummary>(entity =>
        {
            entity.ToView("v_musteri_ozeti_maskeli");
            entity.HasNoKey();
            entity.Property(c => c.CustomerId).HasColumnName("musteri_id");
            entity.Property(c => c.Name).HasColumnName("ad_soyad");
            entity.Property(c => c.Phone).HasColumnName("telefon");
            entity.Property(c => c.Email).HasColumnName("eposta");
            entity.Property(c => c.ReservationCount).HasColumnName("rezervasyon_sayisi");
            entity.Property(c => c.CancelledCount).HasColumnName("iptal_sayisi");
            entity.Property(c => c.LastReservation).HasColumnName("son_rezervasyon").HasColumnType("timestamp without time zone");
            entity.Property(c => c.TotalPreOrder).HasColumnName("toplam_on_siparis");
        });
    }
}
