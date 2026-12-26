# AHENK - Restoran Rezervasyon Sistemi

Üniversitenin ilk gününden beri yakın arkadaş olan Beyza, Nisa ve Semanur'un dostluğunu simgeleyen ASP.NET Core MVC restoran rezervasyon ve menü yönetim projesi.

## Proje ekibi

- Beyza
- Nisa
- Semanur

## İlk hafta gereksinimleri

- [x] En az 3 Controller
- [x] Her Controller için en az 2 View
- [x] İlk hafta için en az 6 View
- [x] Responsive özel CSS tasarımı
- [x] Razor ile dinamik menü kartları ve rezervasyon tablosu
- [x] Model doğrulamalı rezervasyon formu

## İkinci hafta gereksinimleri

- [x] **ViewComponent:** `UpcomingReservationsViewComponent` yaklaşan rezervasyonları kendi verisiyle listeler.
  - Ana sayfada (`Home/Index`) 3 kayıtla, "Masa Ayır" sayfasında (`Reservations/Create`) 2 kayıtla ve farklı başlıkla gösterilir.
- [x] **PartialView:** `_ReservationCard`, rezervasyon özet kartıdır. ViewComponent içinde ve başarı sayfasında (`Reservations/Success`) kullanılır.
- [x] **PartialView:** `_MenuLine`, menü satırıdır. Menü listesinde (`Menu/Index`) ve detay sayfasının "Bunları da beğenebilirsiniz" bölümünde (`Menu/Details`) kullanılır.
- [x] **HtmlHelpers ile form:** Rezervasyon formu `Html.BeginForm`, `LabelFor`, `TextBoxFor`, `DropDownListFor`, `CheckBoxFor`, `TextAreaFor`, `ValidationMessageFor` ve `AntiForgeryToken` ile oluşturuldu.
- [x] **Sayfalar arası veri:** Formdan girilen rezervasyon, `ReservationStore` servisi aracılığıyla veritabanına kaydedilir ve hemen şu sayfalarda görünür:
  - Başarı sayfası
  - Rezervasyon listesi (yeni kayıt vurgulanır)
  - Ana sayfadaki ViewComponent

## Üçüncü hafta gereksinimleri (Veritabanı CRUD)

- [x] **Veritabanı:** PostgreSQL (başlangıçta SQLite kullanılıyordu; veritabanı dersi isterleri için PostgreSQL'e geçildi, bkz. aşağıdaki bölüm).
- [x] **Ekleme (INSERT):** `Masa Ayır` formu → `ReservationsController.Create` → `sp_rezervasyon_olustur`
- [x] **Güncelleme (UPDATE):** Rezervasyonlar tablosunda `Düzenle` → `ReservationsController.Edit` → `sp_rezervasyon_guncelle`
- [x] **Silme (DELETE):** Rezervasyonlar tablosunda `Sil` → onay sayfası → `ReservationsController.Delete` → `sp_rezervasyon_sil`

## Veritabanı (PostgreSQL)

Tüm veritabanı nesneleri `database/` klasöründeki SQL dosyalarındadır:

| Dosya | İçerik |
|---|---|
| `kur.sql` | Hepsini sırayla çalıştırır (veritabanını sıfırdan kurar) |
| `00_veritabani_ve_roller.sql` | `ahenk` veritabanı ve `ahenk_admin`, `ahenk_uygulama`, `ahenk_raporcu` rolleri |
| `01_tablolar.sql` | 11 tablo, anahtarlar, kısıtlar, tetikleyiciler |
| `02_indeksler.sql` | Performans indeksleri (B-tree, kısmi, ifade, kapsayan) |
| `03_fonksiyonlar.sql` | 6 kullanıcı tanımlı fonksiyon |
| `04_stored_procedureler.sql` | 3 stored procedure |
| `05_viewler.sql` | 8 view |
| `06_yetkiler.sql` | GRANT/REVOKE ile yetkilendirme ve maskeleme |
| `07_ornek_veri.sql` | Menü, masalar, müşteriler, rezervasyonlar, ön siparişler, site kullanıcıları |
| `08_performans_testi.sql` | 100.000 kayıtla `EXPLAIN ANALYZE` karşılaştırması (sunum için) |

### Ders isterleri ile eşleşme

| İster | Karşılığı |
|---|---|
| En az 6 varlık | `musteriler`, `kategoriler`, `sefler`, `menu_ogeleri`, `oturma_alanlari`, `masalar`, `rezervasyon_durumlari`, `rezervasyonlar`, `rezervasyon_on_siparisleri`, `rezervasyon_gecmisi`, `kullanicilar` (11 tablo) |
| Normalizasyon | Eski tek `Reservations` tablosundaki müşteri, alan ve durum bilgileri ayrı tablolara bölündü (3NF); rezervasyon ↔ menü çoka-çok ilişkisi ara tabloyla kuruldu |
| Anahtar ve bütünlük stratejisi | Her tabloda `IDENTITY` birincil anahtar, isimlendirilmiş yabancı anahtarlar (`ON DELETE RESTRICT / CASCADE / SET NULL`), lookup tablosu, tetikleyiciyle denetim kaydı |
| En az 5 kısıt, 3 farklı tür | `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `CHECK` (kişi sayısı, fiyat, telefon/e-posta biçimi, saat aralığı), `DEFAULT`, `EXCLUDE` (aynı masa aynı saatte iki kez ayrılamaz) |
| Sorgu performansı | `02_indeksler.sql` + ölçüm için `08_performans_testi.sql` |
| En az 2 stored procedure | `sp_rezervasyon_olustur`, `sp_rezervasyon_guncelle`, `sp_rezervasyon_sil` |
| En az 5 view | `v_rezervasyon_liste`, `v_yaklasan_rezervasyonlar`, `v_menu_detay`, `v_gunluk_doluluk`, `v_populer_yemekler`, `v_musteri_ozeti_maskeli`, `v_rezervasyon_maskeli`, `v_yaklasan_maskeli` |
| En az 2 fonksiyon | `fn_telefon_maskele`, `fn_eposta_maskele`, `fn_masa_musait_mi`, `fn_uygun_masa_bul`, `fn_rezervasyon_tutari`, `fn_giris_dogrula` |
| Yetkilendirme ve maskeleme | Site `ahenk_uygulama` ile bağlanır: tablolara erişimi yoktur, yalnızca view okur ve procedure çalıştırır. `ahenk_raporcu` kişisel verileri yalnızca maskeli view'lardan görür. Sitede ziyaretçi / personel / yönetici rolleri vardır |
| Ön yüz | Bu ASP.NET Core MVC sitesi; ayrıca **Raporlar** sayfası view'lardan beslenir |

### Varlık-ilişki diyagramı

![AHENK ER diyagramı](docs/er-diyagrami.png)

### Site kullanıcıları

Personel girişi sayfasındaki hesaplar `07_ornek_veri.sql` ile gelir (ders projesi için örnek şifreler):

| Kullanıcı adı | Şifre | Yapabildikleri |
|---|---|---|
| (giriş yok) | | Menü, masa ayırma. Başkalarının adı maskeli görünür |
| `personel` | `Personel.2026` | + Rezervasyon listesi ve düzenleme |
| `yonetici` | `Ahenk.2026` | + Silme ve Raporlar |

Şifreler veritabanında bcrypt özeti olarak durur; kontrolü `fn_giris_dogrula` yapar.

### Kurulum

> Projeyi daha önce kurduysanız 2. adımı **yeniden çalıştırın**: yeni tablo ve fonksiyonlar gelir, `ahenk` veritabanı örnek verilerle sıfırlanır.

1. [PostgreSQL](https://www.postgresql.org/download/windows/) kurun (14 veya üstü; kurulumda `postgres` kullanıcısına bir şifre verin).
2. Proje klasöründe veritabanını kurun:

   ```bash
   psql -U postgres -f database/kur.sql
   ```

   (`psql` komutu bulunamazsa: `"C:\Program Files\PostgreSQL\17\bin\psql.exe" -U postgres -f database/kur.sql`)
3. Uygulamanın bağlantı ayarı `appsettings.json` içindeki `ConnectionStrings:Ahenk` alanındadır. PostgreSQL 5432 dışında bir portta çalışıyorsa buradan değiştirin.

### Canlı gösterim

1. `dotnet run` ile uygulamayı açın; **Personel Girişi**'nden `yonetici` olarak girin.
2. pgAdmin veya `psql -U postgres -d ahenk` ile `ahenk` şemasındaki tabloları açın.
3. Sitede bir rezervasyon ekleyin / düzenleyin / silin; ardından `SELECT * FROM ahenk.rezervasyonlar;` ve `SELECT * FROM ahenk.rezervasyon_gecmisi;` ile değişikliği gösterin.
4. Aynı masa ve saat için kapasiteyi aşan rezervasyonlar deneyin: procedure Türkçe hata mesajı döndürür, form bunu gösterir.
5. Yetki gösterimi:

   ```sql
   SET ROLE ahenk_raporcu;
   SELECT * FROM ahenk.musteriler;              -- HATA: permission denied
   SELECT * FROM ahenk.v_musteri_ozeti_maskeli; -- telefonlar 0500 *** ** 01 biçiminde
   RESET ROLE;
   ```

## MVC yapısı

| Controller | View'lar |
|---|---|
| `HomeController` | `Index`, `About`, `Error` |
| `MenuController` | `Index`, `Details` |
| `ReservationsController` | `Index`, `Create`, `Success`, `Edit`, `Delete` |
| `ReportsController` | `Index` |
| `AccountController` | `Login`, `Denied` |

## Çalıştırma

Bilgisayarda .NET 8 SDK (veya daha yenisi) ve PostgreSQL kurulu olmalıdır. Önce yukarıdaki "Kurulum" adımlarıyla veritabanını oluşturun.

```bash
dotnet restore
dotnet run
```

Ardından terminalde gösterilen localhost adresini tarayıcıda açın.

## Test

`tests/site_testi.py` siteyi tarayıcıyla gezer; ekleme, güncelleme, silme, yetki ve maskelemeyi veritabanında kontrol eder. Her `push`'ta GitHub Actions üzerinde PostgreSQL ile birlikte otomatik çalışır.

## İlk hafta özellikleri

- Responsive navigasyon ve mobil menü
- Gerçek lüks restoran sitelerinden ilham alan, fotoğraf odaklı editoryal arayüz
- Projeye özel üretilmiş yerel kahraman ve tabak görselleri
- Ana sayfa, proje hakkında sayfası ve dönem yol haritası
- Controller'dan gelen örnek verilerle dinamik Razor menüsü
- Kategoriye göre menü filtreleme
- Menü detay sayfası
- Dinamik rezervasyon listesi
- Doğrulamalı rezervasyon oluşturma formu
- Başarı sayfası

## Sonraki haftalar için plan

1. ~~Entity Framework Core ve veritabanı bağlantısı~~ (PostgreSQL)
2. Menü, kategori ve masa için yönetim ekranları
3. ~~Tarih-saat bazlı masa uygunluk kontrolü~~ (`fn_uygun_masa_bul`, `EXCLUDE` kısıtı)
4. ~~Giriş ve roller~~ (`kullanicilar`, `AccountController`)
5. ~~Raporlar sayfası~~
6. Arama ve filtreleme
