-- =====================================================================
-- AHENK - 06: Yetkilendirme ve maskeleme
--
-- En az yetki ilkesi:
--   ahenk_uygulama (web sitesi)
--     - Tablolara HİÇBİR doğrudan yetkisi yok.
--     - Sitenin ihtiyaç duyduğu view'ları okuyabilir.
--     - Veri değişikliği yalnızca stored procedure'lerle yapılır.
--   ahenk_raporcu (raporlama)
--     - Yalnızca rapor view'larını okuyabilir.
--     - Kişisel verilere (ad, telefon, e-posta) yalnızca MASKELİ
--       view'lar üzerinden ulaşır; v_rezervasyon_liste'yi göremez.
--
--   Sitedeki kullanıcılar (kullanicilar tablosu, fn_giris_dogrula)
--     - ziyaretçi : menü, masa ayırma; başkalarının bilgisi maskeli
--     - personel  : + rezervasyon listesi ve düzenleme
--     - yonetici  : + silme ve raporlar
--
-- Deneme (psql):
--   SET ROLE ahenk_raporcu;
--   SELECT * FROM ahenk.musteriler;              -- HATA: permission denied
--   SELECT * FROM ahenk.v_musteri_ozeti_maskeli; -- 0500 *** ** 01
--   RESET ROLE;
-- =====================================================================

SET search_path = ahenk, public;

-- Varsayılan yetkileri kaldır: PUBLIC fonksiyon çalıştıramasın
REVOKE ALL ON SCHEMA ahenk FROM PUBLIC;
REVOKE ALL ON ALL TABLES    IN SCHEMA ahenk FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA ahenk FROM PUBLIC;
REVOKE ALL ON ALL PROCEDURES IN SCHEMA ahenk FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE ahenk_admin IN SCHEMA ahenk
    REVOKE EXECUTE ON ROUTINES FROM PUBLIC;

GRANT USAGE ON SCHEMA ahenk TO ahenk_uygulama, ahenk_raporcu;

-- ---------------------------------------------------------------------
-- Web uygulaması
-- ---------------------------------------------------------------------
GRANT SELECT ON
    v_rezervasyon_liste,
    v_yaklasan_rezervasyonlar,
    v_yaklasan_maskeli,
    v_menu_detay,
    v_gunluk_doluluk,
    v_populer_yemekler,
    v_musteri_ozeti_maskeli
TO ahenk_uygulama;

-- Oturma alanı ve durum listeleri (formlardaki açılır menüler)
GRANT SELECT ON oturma_alanlari, rezervasyon_durumlari TO ahenk_uygulama;

GRANT EXECUTE ON PROCEDURE
    sp_rezervasyon_olustur(VARCHAR, VARCHAR, TIMESTAMP, SMALLINT, VARCHAR, BOOLEAN, VARCHAR, INTEGER),
    sp_rezervasyon_guncelle(INTEGER, VARCHAR, VARCHAR, TIMESTAMP, SMALLINT, VARCHAR, BOOLEAN, VARCHAR, VARCHAR),
    sp_rezervasyon_sil(INTEGER)
TO ahenk_uygulama;

-- View'lar içinde kullanılan fonksiyonlar
GRANT EXECUTE ON FUNCTION
    fn_rezervasyon_tutari(INTEGER),
    fn_telefon_maskele(TEXT),
    fn_eposta_maskele(TEXT),
    fn_masa_musait_mi(SMALLINT, TIMESTAMP, INTEGER),
    fn_uygun_masa_bul(SMALLINT, TIMESTAMP, SMALLINT, INTEGER),
    fn_giris_dogrula(TEXT, TEXT)
TO ahenk_uygulama;

-- ---------------------------------------------------------------------
-- Raporcu: yalnızca özet ve maskeli view'lar
-- ---------------------------------------------------------------------
GRANT SELECT ON
    v_gunluk_doluluk,
    v_populer_yemekler,
    v_musteri_ozeti_maskeli,
    v_rezervasyon_maskeli,
    v_menu_detay
TO ahenk_raporcu;

GRANT EXECUTE ON FUNCTION
    fn_rezervasyon_tutari(INTEGER),
    fn_telefon_maskele(TEXT),
    fn_eposta_maskele(TEXT)
TO ahenk_raporcu;

-- Raporcu uzun sorgularla sunucuyu yormasın
ALTER ROLE ahenk_raporcu SET statement_timeout = '30s';
ALTER ROLE ahenk_uygulama SET search_path = ahenk;
ALTER ROLE ahenk_raporcu  SET search_path = ahenk;
