using System.ComponentModel.DataAnnotations;

namespace RestaurantReservationSystem.Models;

public class Reservation
{
    public int Id { get; set; }

    [Required(ErrorMessage = "Ad soyad alanı zorunludur.")]
    [Display(Name = "Ad Soyad")]
    [StringLength(80, MinimumLength = 3, ErrorMessage = "Ad soyad 3-80 karakter arasında olmalıdır.")]
    public string CustomerName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Telefon alanı zorunludur.")]
    [Display(Name = "Telefon")]
    [Phone(ErrorMessage = "Geçerli bir telefon numarası giriniz.")]
    public string Phone { get; set; } = string.Empty;

    [Required(ErrorMessage = "Tarih ve saat seçiniz.")]
    [Display(Name = "Rezervasyon Tarihi")]
    public DateTime ReservationDate { get; set; }

    [Range(1, 12, ErrorMessage = "Kişi sayısı 1-12 arasında olmalıdır.")]
    [Display(Name = "Kişi Sayısı")]
    public int GuestCount { get; set; }

    [Required(ErrorMessage = "Oturma tercihi seçiniz.")]
    [Display(Name = "Oturma Tercihi")]
    public string SeatingArea { get; set; } = string.Empty;

    [Display(Name = "Özel gün kutlaması")]
    public bool IsSpecialOccasion { get; set; }

    [Display(Name = "Özel Not")]
    [StringLength(250, ErrorMessage = "Not en fazla 250 karakter olabilir.")]
    public string? Note { get; set; }

    [Display(Name = "Durum")]
    public string Status { get; set; } = "Bekliyor";

    // Veritabanının atadığı masa (stored procedure seçer; formdan girilmez)
    [Display(Name = "Masa")]
    public string? TableNumber { get; set; }

    // Ön sipariş toplamı: fn_rezervasyon_tutari() ile hesaplanır
    [Display(Name = "Ön Sipariş")]
    public decimal PreOrderTotal { get; set; }

    public static readonly IReadOnlyList<string> SeatingAreas = new[] { "Salon", "Teras", "Şef Masası", "Özel Oda" };

    public static readonly IReadOnlyList<string> Statuses = new[] { "Bekliyor", "Onaylandı", "İptal Edildi" };
}
