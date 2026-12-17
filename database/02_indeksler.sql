-- =====================================================================
-- AHENK - 02: Sorgu performansı için indeksler
--
-- PostgreSQL PRIMARY KEY ve UNIQUE kısıtları için otomatik indeks açar;
-- FOREIGN KEY sütunları için açmaz. Aşağıdaki indeksler sitedeki ve
-- raporlardaki sık sorguları hızlandırmak için eklendi.
-- EXCLUDE kısıtı da (masa_id, tsrange) üzerinde bir GiST indeksi oluşturur;
-- masa uygunluk kontrolü (fn_masa_musait_mi) bu indeksi kullanır.
-- Ölçümler için bkz. 07_performans_testi.sql
-- =====================================================================

SET ROLE ahenk_admin;
SET search_path = ahenk, public;

-- Rezervasyon listesi ve "yaklaşan rezervasyonlar" tarihe göre sıralanır/filtrelenir
CREATE INDEX ix_rez_baslangic ON rezervasyonlar (baslangic);

-- JOIN'lerde kullanılan yabancı anahtarlar
CREATE INDEX ix_rez_musteri ON rezervasyonlar (musteri_id);
CREATE INDEX ix_rez_durum   ON rezervasyonlar (durum_id);
CREATE INDEX ix_menu_kategori ON menu_ogeleri (kategori_id);
CREATE INDEX ix_masalar_alan  ON masalar (alan_id);
CREATE INDEX ix_on_siparis_menu ON rezervasyon_on_siparisleri (menu_id);

-- Kısmi (partial) indeks: yalnızca onay bekleyen rezervasyonlar.
-- Yönetici "bekleyenler" listesini çekerken tüm tabloyu taramaz; indeks küçük kalır.
CREATE INDEX ix_rez_bekleyen ON rezervasyonlar (baslangic) WHERE durum_id = 1;

-- İfade (expression) indeksi: müşteri adına büyük/küçük harf duyarsız arama
CREATE INDEX ix_musteri_ad_lower ON musteriler (lower(ad_soyad));

-- Kapsayan (covering) indeks: menü listesi kategoriye göre çekilirken
-- sık okunan sütunlar indeksin içinde de tutulur (index-only scan).
CREATE INDEX ix_menu_aktif_kategori ON menu_ogeleri (kategori_id, menu_id)
    INCLUDE (ad, fiyat) WHERE aktif;

-- Geçmiş kayıtları rezervasyona göre aranır
CREATE INDEX ix_gecmis_rez ON rezervasyon_gecmisi (rezervasyon_id, islem_zamani DESC);

RESET ROLE;
