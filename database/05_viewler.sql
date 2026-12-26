-- =====================================================================
-- AHENK - 05: View'lar
--
-- Uygulamanın kullandıkları:
--   v_rezervasyon_liste        : Rezervasyonlar sayfası, düzenle/sil formları
--   v_yaklasan_rezervasyonlar  : "Yaklaşan masalar" bileşeni (giriş yapan personel)
--   v_yaklasan_maskeli         : Aynı bileşen, ziyaretçiler için maskeli
--   v_menu_detay               : Menü ve menü detay sayfaları
-- Raporlar sayfası (ve ahenk_raporcu kullanıcısı) için:
--   v_gunluk_doluluk           : Gün ve alan bazında doluluk oranı
--   v_populer_yemekler         : En çok ön sipariş alan yemekler
--   v_musteri_ozeti_maskeli    : Müşteri özeti, telefon/e-posta maskeli
--   v_rezervasyon_maskeli      : Rezervasyonlar, kişisel veriler maskeli
-- =====================================================================

SET ROLE ahenk_admin;
SET search_path = ahenk, public;

-- ---------------------------------------------------------------------
-- 1. Rezervasyon listesi (normalleştirilmiş tabloları sitedeki tek
--    "Reservation" modeline geri birleştirir)
-- ---------------------------------------------------------------------
CREATE VIEW v_rezervasyon_liste AS
SELECT r.rezervasyon_id,
       mu.ad_soyad,
       mu.telefon,
       r.baslangic,
       r.kisi_sayisi,
       a.ad            AS alan,
       ma.masa_no,
       r.ozel_gun,
       r.ozel_not,
       d.ad            AS durum,
       fn_rezervasyon_tutari(r.rezervasyon_id) AS on_siparis_tutari
FROM rezervasyonlar r
JOIN musteriler mu            ON mu.musteri_id = r.musteri_id
JOIN masalar ma               ON ma.masa_id    = r.masa_id
JOIN oturma_alanlari a        ON a.alan_id     = ma.alan_id
JOIN rezervasyon_durumlari d  ON d.durum_id    = r.durum_id;

-- ---------------------------------------------------------------------
-- 2. Yaklaşan (henüz gerçekleşmemiş, iptal edilmemiş) rezervasyonlar
-- ---------------------------------------------------------------------
CREATE VIEW v_yaklasan_rezervasyonlar AS
SELECT l.*
FROM v_rezervasyon_liste l
WHERE l.baslangic > LOCALTIMESTAMP
  AND l.durum <> 'İptal Edildi';

-- ---------------------------------------------------------------------
-- 3. Menü (kategori ve şef adıyla birlikte, yalnızca aktif yemekler)
-- ---------------------------------------------------------------------
CREATE VIEW v_menu_detay AS
SELECT m.menu_id,
       m.ad,
       m.aciklama,
       k.ad        AS kategori,
       k.sira      AS kategori_sira,
       m.fiyat,
       m.renk_sinifi,
       m.sef_ozel,
       s.ad_soyad  AS ilham_veren_sef
FROM menu_ogeleri m
JOIN kategoriler k  ON k.kategori_id = m.kategori_id
LEFT JOIN sefler s  ON s.sef_id      = m.sef_id
WHERE m.aktif;

-- ---------------------------------------------------------------------
-- 4. Günlük doluluk: her gün ve alan için rezervasyon, misafir sayısı
--    ve kapasiteye göre doluluk yüzdesi (iptaller hariç)
-- ---------------------------------------------------------------------
CREATE VIEW v_gunluk_doluluk AS
WITH alan_kapasite AS (
    SELECT alan_id, SUM(kapasite) AS kapasite
    FROM masalar WHERE aktif
    GROUP BY alan_id
)
SELECT r.baslangic::date                     AS tarih,
       a.ad                                  AS alan,
       COUNT(*)                              AS rezervasyon_sayisi,
       SUM(r.kisi_sayisi)                    AS misafir_sayisi,
       ak.kapasite                           AS alan_kapasitesi,
       ROUND(100.0 * SUM(r.kisi_sayisi) / NULLIF(ak.kapasite, 0), 1) AS doluluk_yuzdesi
FROM rezervasyonlar r
JOIN masalar m          ON m.masa_id = r.masa_id
JOIN oturma_alanlari a  ON a.alan_id = m.alan_id
JOIN alan_kapasite ak   ON ak.alan_id = a.alan_id
WHERE r.masa_mesgul
GROUP BY r.baslangic::date, a.ad, ak.kapasite;

-- ---------------------------------------------------------------------
-- 5. Popüler yemekler: ön siparişlere göre adet ve ciro sıralaması
-- ---------------------------------------------------------------------
CREATE VIEW v_populer_yemekler AS
SELECT m.menu_id,
       m.ad,
       k.ad                              AS kategori,
       SUM(o.adet)                       AS toplam_adet,
       COUNT(DISTINCT o.rezervasyon_id)  AS rezervasyon_sayisi,
       SUM(o.adet * o.birim_fiyat)       AS toplam_ciro,
       RANK() OVER (ORDER BY SUM(o.adet) DESC) AS sira
FROM rezervasyon_on_siparisleri o
JOIN rezervasyonlar r ON r.rezervasyon_id = o.rezervasyon_id
JOIN menu_ogeleri m   ON m.menu_id = o.menu_id
JOIN kategoriler k    ON k.kategori_id = m.kategori_id
WHERE r.masa_mesgul
GROUP BY m.menu_id, m.ad, k.ad;

-- ---------------------------------------------------------------------
-- 6. Müşteri özeti - MASKELİ (kişisel veriler gizlenir)
-- ---------------------------------------------------------------------
CREATE VIEW v_musteri_ozeti_maskeli AS
SELECT mu.musteri_id,
       split_part(mu.ad_soyad, ' ', 1)
         || CASE WHEN position(' ' IN mu.ad_soyad) > 0
                 THEN ' ' || left(split_part(mu.ad_soyad, ' ', 2), 1) || '.'
                 ELSE '' END                       AS ad_soyad,
       fn_telefon_maskele(mu.telefon)              AS telefon,
       fn_eposta_maskele(mu.eposta)                AS eposta,
       COUNT(r.rezervasyon_id)                     AS rezervasyon_sayisi,
       COUNT(r.rezervasyon_id) FILTER (WHERE r.durum_id = 3) AS iptal_sayisi,
       MAX(r.baslangic)                            AS son_rezervasyon,
       COALESCE(SUM(fn_rezervasyon_tutari(r.rezervasyon_id)), 0) AS toplam_on_siparis
FROM musteriler mu
LEFT JOIN rezervasyonlar r ON r.musteri_id = mu.musteri_id
GROUP BY mu.musteri_id, mu.ad_soyad, mu.telefon, mu.eposta;

-- ---------------------------------------------------------------------
-- 7. Rezervasyonlar - MASKELİ (raporcu kullanıcısı için)
-- ---------------------------------------------------------------------
CREATE VIEW v_rezervasyon_maskeli AS
SELECT l.rezervasyon_id,
       left(l.ad_soyad, 1) || '***'        AS ad_soyad,
       fn_telefon_maskele(l.telefon)       AS telefon,
       l.baslangic,
       l.kisi_sayisi,
       l.alan,
       l.durum,
       l.on_siparis_tutari
FROM v_rezervasyon_liste l;

-- ---------------------------------------------------------------------
-- 8. Yaklaşan rezervasyonlar - MASKELİ (siteye giriş yapmamış ziyaretçiler)
--    Sütunlar v_yaklasan_rezervasyonlar ile aynıdır; ad ve telefon
--    maskelenir, özel not ve sipariş tutarı hiç gönderilmez.
-- ---------------------------------------------------------------------
CREATE VIEW v_yaklasan_maskeli AS
SELECT y.rezervasyon_id,
       left(y.ad_soyad, 1) || '***'   AS ad_soyad,
       fn_telefon_maskele(y.telefon)  AS telefon,
       y.baslangic,
       y.kisi_sayisi,
       y.alan,
       y.masa_no,
       y.ozel_gun,
       NULL::VARCHAR(250)             AS ozel_not,
       y.durum,
       0::NUMERIC(12,2)               AS on_siparis_tutari
FROM v_yaklasan_rezervasyonlar y;

RESET ROLE;
