using System.Data;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using NpgsqlTypes;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Services;

// Site girişi. Şifreyi uygulama değil veritabanı kontrol eder (fn_giris_dogrula);
// şifre özeti uygulamaya hiç gelmez.
public class UserStore
{
    private readonly AhenkDbContext _db;

    public UserStore(AhenkDbContext db)
    {
        _db = db;
    }

    // Bilgiler doğruysa kullanıcıyı, yanlışsa null döndürür.
    public StaffUser? Verify(string userName, string password)
    {
        var connection = (NpgsqlConnection)_db.Database.GetDbConnection();
        if (connection.State != ConnectionState.Open)
        {
            connection.Open();
        }

        using var command = new NpgsqlCommand(
            "SELECT kullanici_adi, ad_soyad, rol FROM ahenk.fn_giris_dogrula(@kullanici, @sifre)", connection);
        command.Parameters.AddWithValue("kullanici", NpgsqlDbType.Text, userName);
        command.Parameters.AddWithValue("sifre", NpgsqlDbType.Text, password);

        using var reader = command.ExecuteReader();
        return reader.Read()
            ? new StaffUser(reader.GetString(0), reader.GetString(1), reader.GetString(2))
            : null;
    }
}
