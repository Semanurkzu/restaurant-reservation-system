using System.Data;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using NpgsqlTypes;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Services;

// Rezervasyon verisine erişimin tek noktası.
//  - Okuma: v_rezervasyon_liste, v_yaklasan_rezervasyonlar ve v_yaklasan_maskeli view'ları
//  - Yazma: sp_rezervasyon_olustur / sp_rezervasyon_guncelle / sp_rezervasyon_sil
//    stored procedure'leri (uygulama kullanıcısının tablolara yazma yetkisi yoktur)
public class ReservationStore
{
    private readonly AhenkDbContext _db;

    public ReservationStore(AhenkDbContext db)
    {
        _db = db;
    }

    public IReadOnlyList<Reservation> GetAll()
    {
        return _db.Reservations.AsNoTracking()
            .OrderBy(reservation => reservation.ReservationDate)
            .ToList();
    }

    // Ziyaretçiye maskeli view, giriş yapmış personele açık view okunur.
    public IReadOnlyList<Reservation> GetUpcoming(int count, bool masked)
    {
        var upcoming = masked
            ? _db.Reservations.FromSqlRaw("SELECT * FROM ahenk.v_yaklasan_maskeli")
            : _db.Reservations.FromSqlRaw("SELECT * FROM ahenk.v_yaklasan_rezervasyonlar");

        return upcoming
            .AsNoTracking()
            .OrderBy(reservation => reservation.ReservationDate)
            .Take(count)
            .ToList();
    }

    public Reservation? Find(int id)
    {
        return _db.Reservations.AsNoTracking().FirstOrDefault(reservation => reservation.Id == id);
    }

    // INSERT -> CALL sp_rezervasyon_olustur(...)
    public int Add(Reservation reservation)
    {
        using var command = CreateCommand(
            "CALL ahenk.sp_rezervasyon_olustur(@ad, @telefon, @baslangic, @kisi, @alan, @ozel_gun, @not, NULL)");
        AddCommonParameters(command, reservation);

        var newId = Execute(command, c => c.ExecuteScalar());
        return Convert.ToInt32(newId);
    }

    // UPDATE -> CALL sp_rezervasyon_guncelle(...)
    public void Update(Reservation reservation)
    {
        using var command = CreateCommand(
            "CALL ahenk.sp_rezervasyon_guncelle(@id, @ad, @telefon, @baslangic, @kisi, @alan, @ozel_gun, @not, @durum)");
        command.Parameters.AddWithValue("id", NpgsqlDbType.Integer, reservation.Id);
        AddCommonParameters(command, reservation);
        command.Parameters.AddWithValue("durum", NpgsqlDbType.Varchar, reservation.Status);

        Execute(command, c => c.ExecuteNonQuery());
    }

    // DELETE -> CALL sp_rezervasyon_sil(...)
    public void Delete(int id)
    {
        using var command = CreateCommand("CALL ahenk.sp_rezervasyon_sil(@id)");
        command.Parameters.AddWithValue("id", NpgsqlDbType.Integer, id);

        Execute(command, c => c.ExecuteNonQuery());
    }

    private NpgsqlCommand CreateCommand(string sql)
    {
        var connection = (NpgsqlConnection)_db.Database.GetDbConnection();
        if (connection.State != ConnectionState.Open)
        {
            connection.Open();
        }

        return new NpgsqlCommand(sql, connection);
    }

    private static void AddCommonParameters(NpgsqlCommand command, Reservation reservation)
    {
        command.Parameters.AddWithValue("ad", NpgsqlDbType.Varchar, reservation.CustomerName);
        command.Parameters.AddWithValue("telefon", NpgsqlDbType.Varchar, reservation.Phone);
        command.Parameters.AddWithValue("baslangic", NpgsqlDbType.Timestamp,
            DateTime.SpecifyKind(reservation.ReservationDate, DateTimeKind.Unspecified));
        command.Parameters.AddWithValue("kisi", NpgsqlDbType.Smallint, (short)reservation.GuestCount);
        command.Parameters.AddWithValue("alan", NpgsqlDbType.Varchar, reservation.SeatingArea);
        command.Parameters.AddWithValue("ozel_gun", NpgsqlDbType.Boolean, reservation.IsSpecialOccasion);
        command.Parameters.AddWithValue("not", NpgsqlDbType.Varchar, (object?)reservation.Note ?? DBNull.Value);
    }

    // Veritabanının iş kuralı hatalarını (RAISE EXCEPTION, CHECK, EXCLUDE...)
    // kullanıcıya gösterilebilecek ReservationException'a çevirir.
    private static T Execute<T>(NpgsqlCommand command, Func<NpgsqlCommand, T> action)
    {
        try
        {
            return action(command);
        }
        catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.RaiseException)
        {
            throw new ReservationException(ex.MessageText, ex);
        }
        catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.CheckViolation)
        {
            throw new ReservationException(
                $"Girilen bilgiler veritabanı kuralına uymuyor ({ex.ConstraintName}).", ex);
        }
        catch (PostgresException ex) when (ex.SqlState is PostgresErrorCodes.ExclusionViolation or PostgresErrorCodes.UniqueViolation)
        {
            throw new ReservationException("Bu kayıt mevcut bir kayıtla çakışıyor.", ex);
        }
    }
}

// Veritabanından gelen, kullanıcıya gösterilecek iş kuralı hatası
public class ReservationException : Exception
{
    public ReservationException(string message, Exception inner) : base(message, inner)
    {
    }
}
