using System.ComponentModel.DataAnnotations;

namespace RestaurantReservationSystem.Models;

// Giriş formu
public class LoginViewModel
{
    [Required(ErrorMessage = "Kullanıcı adını giriniz.")]
    [Display(Name = "Kullanıcı Adı")]
    public string UserName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Şifreyi giriniz.")]
    [DataType(DataType.Password)]
    [Display(Name = "Şifre")]
    public string Password { get; set; } = string.Empty;

    public string? ReturnUrl { get; set; }
}

// fn_giris_dogrula'nın döndürdüğü kullanıcı
public record StaffUser(string UserName, string FullName, string Role);

// kullanicilar.rol sütunundaki değerler
public static class Roles
{
    public const string Manager = "yonetici";
    public const string Staff = "personel";
    public const string ManagerOrStaff = Manager + "," + Staff;
}
