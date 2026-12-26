using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using RestaurantReservationSystem.Models;
using RestaurantReservationSystem.Services;

namespace RestaurantReservationSystem.Controllers;

// Yönetici raporları: doluluk, popüler yemekler ve maskeli müşteri özeti.
// Veriler PostgreSQL view'larından gelir (bkz. database/05_viewler.sql).
[Authorize(Roles = Roles.Manager)]
public class ReportsController : Controller
{
    private readonly ReportStore _reports;

    public ReportsController(ReportStore reports)
    {
        _reports = reports;
    }

    public IActionResult Index()
    {
        return View(_reports.GetReports());
    }
}
