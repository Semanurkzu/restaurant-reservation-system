"""AHENK uçtan uca testi: siteyi gerçek tarayıcıyla gezer, sonucu veritabanında kontrol eder.

Ön koşul: database/kur.sql ile yeni kurulmuş veritabanı ve http://localhost:5054'te çalışan site.
    pip install playwright && playwright install chromium
    PGPASSWORD=<postgres şifresi> python tests/site_testi.py
Test kendi eklediği rezervasyonu sonunda siler.
"""
import os
import subprocess
from datetime import datetime, timedelta
from pathlib import Path

from playwright.sync_api import sync_playwright

SITE = os.environ.get("AHENK_SITE", "http://localhost:5054")
OUT = Path(os.environ.get("AHENK_EKRAN", "test-ekranlari"))
OUT.mkdir(exist_ok=True)
TELEFON = "0555 010 20 30"


def sql(query):
    return subprocess.run(
        ["psql", "-h", "localhost", "-U", "postgres", "-d", "ahenk", "-v", "ON_ERROR_STOP=1", "-tAc",
         "SET client_min_messages=error; SET search_path=ahenk,public; " + query],
        check=True, capture_output=True, text=True, encoding="utf-8").stdout.replace("SET\n", "").strip()


def ok(name, condition, detail=""):
    print(("GEÇTİ  " if condition else "KALDI  ") + name, detail if not condition else "", flush=True)
    if not condition:
        raise SystemExit(1)


def login(page, user, password):
    page.goto(f"{SITE}/Account/Login")
    page.fill("#UserName", user)
    page.fill("#Password", password)
    page.click("button:has-text('Giriş Yap')")


def fill_reservation(page, when, guests, area, name="Test Misafiri"):
    page.goto(f"{SITE}/Reservations/Create")
    page.fill("#CustomerName", name)
    page.fill("#Phone", TELEFON)
    page.fill("#ReservationDate", when.strftime("%Y-%m-%dT%H:%M"))
    page.select_option("#GuestCount", str(guests))
    page.select_option("#SeatingArea", area)
    page.fill("#Note", "Pencere kenarı")


with sync_playwright() as p:
    browser = p.chromium.launch()
    shot = lambda page, name: page.screenshot(path=str(OUT / f"{name}.png"))
    options = dict(viewport={"width": 1440, "height": 810}, device_scale_factor=2, locale="tr-TR")
    visitor = browser.new_context(**options).new_page()

    # --- Ziyaretçi ---
    for path in ["/", "/Home/About", "/Home/Error", "/Menu", "/Menu/Details/7", "/Reservations/Create", "/Account/Login"]:
        ok(f"ziyaretçi {path} açılıyor", visitor.goto(SITE + path).status == 200)
    ok("29 yemek veritabanından geliyor", sql("SELECT count(*) FROM menu_ogeleri") == "29")
    visitor.goto(SITE + "/")
    visitor.wait_for_timeout(1200)
    shot(visitor, "ana-sayfa")
    visitor.goto(SITE + "/Menu")
    shot(visitor, "menu")
    visitor.goto(SITE + "/")
    widget = visitor.locator(".upcoming-widget")
    ok("ziyaretçiye adlar maskeli", "***" in widget.inner_text() and "Beyza" not in widget.inner_text())
    widget.scroll_into_view_if_needed()
    shot(visitor, "ziyaretci-maskeli")
    for path in ["/Reservations", "/Reservations/Edit/1", "/Reservations/Delete/1", "/Reports"]:
        visitor.goto(SITE + path)
        ok(f"ziyaretçi {path} -> giriş sayfası", "/Account/Login" in visitor.url, visitor.url)
    visitor.goto(SITE + "/Reservations/Success/1")
    ok("ziyaretçi başkasının kaydını göremez", "/Create" in visitor.url, visitor.url)

    # --- INSERT ---
    when = (datetime.now() + timedelta(days=40)).replace(hour=19, minute=0, second=0, microsecond=0)
    fill_reservation(visitor, when, 4, "Teras")
    shot(visitor, "masa-ayir")
    visitor.click("button:has-text('Rezervasyon Talebi')")
    ok("ekleme başarı sayfası", "/Success" in visitor.url and "Test Misafiri" in visitor.inner_text("main"), visitor.url)
    row = sql(f"SELECT rezervasyon_id, kisi_sayisi, durum FROM v_rezervasyon_liste WHERE telefon='{TELEFON}'")
    rid = row.split("|")[0]
    ok("INSERT veritabanında", row == f"{rid}|4|Bekliyor", row)
    fill_reservation(visitor, when.replace(hour=9), 2, "Salon")
    visitor.click("button:has-text('Rezervasyon Talebi')")
    ok("saat kuralı hatası gösteriliyor", "12:00 ile 23:00" in visitor.inner_text(".reservation-form"))
    # Şef Masası tek masadır: önce personel kaydı düzenlenip oraya taşınacak, sonra aynı saat denenecek

    # --- Giriş ---
    staff = browser.new_context(**options).new_page()
    login(staff, "yonetici", "yanlis-sifre")
    ok("yanlış şifre reddediliyor", "hatalı" in staff.inner_text(".reservation-form"))
    login(staff, "personel", "Personel.2026")
    ok("personel girişi", staff.url.endswith("/Reservations"), staff.url)
    ok("personel Sil bağlantısını görmüyor", staff.locator("a.danger").count() == 0)
    for path in ["/Reports", f"/Reservations/Delete/{rid}"]:
        staff.goto(SITE + path)
        ok(f"personel {path} açamıyor", "/Account/Denied" in staff.url, staff.url)

    # --- UPDATE ---
    staff.goto(f"{SITE}/Reservations/Edit/{rid}")
    staff.select_option("#GuestCount", "6")
    staff.select_option("#SeatingArea", "Şef Masası")
    staff.select_option("#Status", "Onaylandı")
    shot(staff, "duzenle")
    staff.click("button:has-text('Değişiklikleri Kaydet')")
    row = sql(f"SELECT kisi_sayisi, alan, masa_no, durum FROM v_rezervasyon_liste WHERE rezervasyon_id={rid}")
    ok("UPDATE veritabanında", row == "6|Şef Masası|SM1|Onaylandı", row)
    fill_reservation(visitor, when.replace(hour=20), 2, "Şef Masası")
    visitor.click("button:has-text('Rezervasyon Talebi')")
    ok("dolu masa hatası gösteriliyor", "boş masa kalmadı" in visitor.inner_text(".reservation-form"))
    shot(visitor, "dolu-masa")

    # --- Yönetici ---
    admin = browser.new_context(**options).new_page()
    login(admin, "yonetici", "Ahenk.2026")
    admin.goto(SITE + "/Reports")
    ok("raporlar açılıyor", "0532 *** ** 33" in admin.inner_text("main"))
    ok("raporlarda açık telefon yok", "0532 111 22 33" not in admin.inner_text("main"))
    for i, name in enumerate(["rapor-doluluk", "rapor-populer", "rapor-musteri"]):
        admin.locator(".report-section").nth(i).evaluate("e => window.scrollTo(0, e.getBoundingClientRect().top + scrollY - 60)")
        shot(admin, name)
    admin.goto(SITE + "/Reservations")
    admin.locator(".reservation-table").evaluate("e => window.scrollTo(0, e.getBoundingClientRect().top + scrollY - 150)")
    shot(admin, "liste")

    # --- DELETE ---
    admin.goto(f"{SITE}/Reservations/Delete/{rid}")
    shot(admin, "sil")
    admin.click("button:has-text('Evet, Sil')")
    ok("DELETE veritabanında", sql(f"SELECT count(*) FROM rezervasyonlar WHERE rezervasyon_id={rid}") == "0")
    log = sql(f"SELECT string_agg(islem, ',' ORDER BY gecmis_id) FROM rezervasyon_gecmisi WHERE rezervasyon_id={rid}")
    ok("geçmiş tablosu üç işlemi de yazmış", log == "EKLEME,GUNCELLEME,SILME", log)
    sql(f"DELETE FROM musteriler WHERE telefon='{TELEFON}'")

    admin.click("button:has-text('Çıkış')")
    admin.goto(SITE + "/Reservations")
    ok("çıkıştan sonra liste kapalı", "/Account/Login" in admin.url)

    # --- Telefon ekranı ---
    mobile = browser.new_context(viewport={"width": 390, "height": 844}, locale="tr-TR").new_page()
    login(mobile, "yonetici", "Ahenk.2026")
    mobile.click(".nav-toggle")
    ok("mobil menüde Raporlar ve Çıkış var", mobile.locator(".nav-links >> text=Çıkış").is_visible())
    mobile.wait_for_timeout(400)
    shot(mobile, "mobil-menu")
    browser.close()

print("Tüm testler geçti.")
