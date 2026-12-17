using Microsoft.AspNetCore.Mvc;
using RestaurantReservationSystem.Models;
using RestaurantReservationSystem.Services;

namespace RestaurantReservationSystem.Controllers;

public class MenuController : Controller
{
    // Yemekler veritabanından (v_menu_detay) gelir.
    private readonly MenuStore _menu;

    public MenuController(MenuStore menu)
    {
        _menu = menu;
    }

    // Tadım menüsü sitenin tanıtım içeriğidir; veritabanında tutulmaz.
    private static readonly IReadOnlyList<TastingCourse> TastingMenu = new List<TastingCourse>
    {
        new() { Sequence = 1, Moment = "Karşılama", Name = "Sumak Bulutu", Description = "Nar suyu, sumak ve fesleğen yağı." },
        new() { Sequence = 2, Moment = "Tek Lokma", Name = "Tarhana Çıtırı", Description = "Olgun domates ve süzme yoğurt." },
        new() { Sequence = 3, Moment = "Tek Lokma", Name = "Zeytin Taşı", Description = "Gemlik zeytini, kekik ve badem." },
        new() { Sequence = 4, Moment = "Soğuk", Name = "Pancar Gülü", Description = "İsli keçi peyniri ve vişne." },
        new() { Sequence = 5, Moment = "Soğuk", Name = "Enginar", Description = "Bakla, dereotu ve limon." },
        new() { Sequence = 6, Moment = "Deniz", Name = "İstiridye İncisi", Description = "Salatalık, elma ve deniz börülcesi." },
        new() { Sequence = 7, Moment = "Sıcak", Name = "Köz Kereviz", Description = "Yanık elma ve fındık." },
        new() { Sequence = 8, Moment = "Hamur", Name = "Minik Mantı", Description = "Manda yoğurdu ve siyah trüf." },
        new() { Sequence = 9, Moment = "Deniz", Name = "Ege Levreği", Description = "Koruk ve rezene." },
        new() { Sequence = 10, Moment = "Toprak", Name = "Kuzu Sırtı", Description = "Firik ve fermente biber." },
        new() { Sequence = 11, Moment = "Geçiş", Name = "Koruk Granita", Description = "Yeşil erik ve taze nane." },
        new() { Sequence = 12, Moment = "Süt", Name = "Yoğurt", Description = "Bal, polen ve zeytinyağı." },
        new() { Sequence = 13, Moment = "Tatlı", Name = "Antep Fıstığı", Description = "Baklava yaprağı ve süt." },
        new() { Sequence = 14, Moment = "Tatlı", Name = "Ayva & Ihlamur", Description = "Ceviz ve ıhlamur kreması." },
        new() { Sequence = 15, Moment = "Minyon", Name = "Kakao Bonbon", Description = "Keçiboynuzu karameli." },
        new() { Sequence = 16, Moment = "Kapanış", Name = "Türk Kahvesi Lokumu", Description = "Damla sakızı ve fındık." }
    };

    public IActionResult Index(string? category)
    {
        ViewData["SelectedCategory"] = category;
        ViewData["Categories"] = _menu.GetCategories();
        ViewData["TastingMenu"] = TastingMenu;
        return View(_menu.GetAll(category));
    }

    public IActionResult Details(int id)
    {
        var item = _menu.Find(id);
        if (item is null)
        {
            return NotFound();
        }

        ViewData["RelatedItems"] = _menu.GetRelated(item, 3);
        return View(item);
    }
}
