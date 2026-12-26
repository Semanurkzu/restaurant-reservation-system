using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using RestaurantReservationSystem.Models;
using RestaurantReservationSystem.Services;

namespace RestaurantReservationSystem.Controllers;

// Yetkiler: masa ayırma herkese açık; liste ve düzenleme personele,
// silme yalnızca yöneticiye açıktır.
public class ReservationsController : Controller
{
    private readonly ReservationStore _store;

    public ReservationsController(ReservationStore store)
    {
        _store = store;
    }

    [Authorize(Roles = Roles.ManagerOrStaff)]
    public IActionResult Index()
    {
        return View(_store.GetAll());
    }

    [HttpGet]
    public IActionResult Create()
    {
        return View(new Reservation
        {
            ReservationDate = DateTime.Today.AddDays(1).AddHours(19),
            GuestCount = 2
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Create(Reservation reservation)
    {
        if (reservation.ReservationDate <= DateTime.Now)
        {
            ModelState.AddModelError(nameof(reservation.ReservationDate), "Rezervasyon tarihi gelecekte olmalıdır.");
        }

        if (!string.IsNullOrEmpty(reservation.SeatingArea) && !Reservation.SeatingAreas.Contains(reservation.SeatingArea))
        {
            ModelState.AddModelError(nameof(reservation.SeatingArea), "Geçerli bir oturma tercihi seçiniz.");
        }

        if (!ModelState.IsValid)
        {
            return View(reservation);
        }

        try
        {
            // sp_rezervasyon_olustur: müşteriyi kaydeder, uygun masayı seçer
            var newId = _store.Add(reservation);
            TempData["NewReservationId"] = newId;
            return RedirectToAction(nameof(Success), new { id = newId });
        }
        catch (ReservationException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(reservation);
        }
    }

    public IActionResult Success(int id)
    {
        // Adresteki numarayı değiştirerek başkasının rezervasyonu görülemesin:
        // sayfa yalnızca kaydı az önce oluşturan kişiye ve personele açılır.
        var isOwner = TempData.Peek("NewReservationId") is int newId && newId == id;
        var reservation = isOwner || User.Identity?.IsAuthenticated == true ? _store.Find(id) : null;
        return reservation is null ? RedirectToAction(nameof(Create)) : View(reservation);
    }

    // GÜNCELLEME: mevcut kaydı formda göster
    [HttpGet]
    [Authorize(Roles = Roles.ManagerOrStaff)]
    public IActionResult Edit(int id)
    {
        var reservation = _store.Find(id);
        return reservation is null ? NotFound() : View(reservation);
    }

    // GÜNCELLEME: değişiklikleri veritabanına yaz (UPDATE)
    [HttpPost]
    [ValidateAntiForgeryToken]
    [Authorize(Roles = Roles.ManagerOrStaff)]
    public IActionResult Edit(int id, Reservation reservation)
    {
        if (id != reservation.Id)
        {
            return BadRequest();
        }

        if (!string.IsNullOrEmpty(reservation.SeatingArea) && !Reservation.SeatingAreas.Contains(reservation.SeatingArea))
        {
            ModelState.AddModelError(nameof(reservation.SeatingArea), "Geçerli bir oturma tercihi seçiniz.");
        }

        if (!Reservation.Statuses.Contains(reservation.Status))
        {
            ModelState.AddModelError(nameof(reservation.Status), "Geçerli bir durum seçiniz.");
        }

        if (!ModelState.IsValid)
        {
            return View(reservation);
        }

        if (_store.Find(id) is null)
        {
            return NotFound();
        }

        try
        {
            // sp_rezervasyon_guncelle: gerekirse yeni masa atar
            _store.Update(reservation);
        }
        catch (ReservationException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(reservation);
        }

        TempData["Message"] = $"{reservation.CustomerName} adlı rezervasyon güncellendi.";
        TempData["NewReservationId"] = reservation.Id;
        return RedirectToAction(nameof(Index));
    }

    // SİLME: onay sayfası
    [HttpGet]
    [Authorize(Roles = Roles.Manager)]
    public IActionResult Delete(int id)
    {
        var reservation = _store.Find(id);
        return reservation is null ? NotFound() : View(reservation);
    }

    // SİLME: kaydı veritabanından kaldır (DELETE)
    [HttpPost, ActionName("Delete")]
    [ValidateAntiForgeryToken]
    [Authorize(Roles = Roles.Manager)]
    public IActionResult DeleteConfirmed(int id)
    {
        var reservation = _store.Find(id);
        if (reservation is null)
        {
            return NotFound();
        }

        try
        {
            _store.Delete(id);
        }
        catch (ReservationException ex)
        {
            TempData["Message"] = ex.Message;
            return RedirectToAction(nameof(Index));
        }

        TempData["Message"] = $"{reservation.CustomerName} adlı rezervasyon silindi.";
        return RedirectToAction(nameof(Index));
    }
}
