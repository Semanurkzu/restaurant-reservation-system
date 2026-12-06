using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Models;

namespace RestaurantReservationSystem.Services;

// Rezervasyon verisine erişimin tek noktası. Tüm işlemler Entity Framework Core ile
// doğrudan SQLite veritabanına (ahenk.db) yazılır ve oradan okunur.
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

    public IReadOnlyList<Reservation> GetUpcoming(int count)
    {
        var now = DateTime.Now;
        return _db.Reservations.AsNoTracking()
            .Where(reservation => reservation.ReservationDate > now)
            .OrderBy(reservation => reservation.ReservationDate)
            .Take(count)
            .ToList();
    }

    public Reservation? Find(int id)
    {
        return _db.Reservations.AsNoTracking().FirstOrDefault(reservation => reservation.Id == id);
    }

    // INSERT
    public Reservation Add(Reservation reservation)
    {
        reservation.Id = 0;
        reservation.Status = "Bekliyor";
        _db.Reservations.Add(reservation);
        _db.SaveChanges();
        return reservation;
    }

    // UPDATE
    public bool Update(Reservation reservation)
    {
        var existing = _db.Reservations.FirstOrDefault(item => item.Id == reservation.Id);
        if (existing is null)
        {
            return false;
        }

        existing.CustomerName = reservation.CustomerName;
        existing.Phone = reservation.Phone;
        existing.ReservationDate = reservation.ReservationDate;
        existing.GuestCount = reservation.GuestCount;
        existing.SeatingArea = reservation.SeatingArea;
        existing.IsSpecialOccasion = reservation.IsSpecialOccasion;
        existing.Note = reservation.Note;
        existing.Status = reservation.Status;
        _db.SaveChanges();
        return true;
    }

    // DELETE
    public bool Delete(int id)
    {
        var existing = _db.Reservations.FirstOrDefault(item => item.Id == id);
        if (existing is null)
        {
            return false;
        }

        _db.Reservations.Remove(existing);
        _db.SaveChanges();
        return true;
    }
}
