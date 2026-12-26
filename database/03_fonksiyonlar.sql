-- =====================================================================
-- AHENK - 03: Kullanıcı tanımlı fonksiyonlar
--
--   fn_telefon_maskele(telefon)            -> '0500 *** ** 01'
--   fn_eposta_maskele(eposta)              -> 'b***@ornek.com'
--   fn_masa_musait_mi(masa, zaman, haric)  -> boolean
--   fn_uygun_masa_bul(alan, zaman, kisi, haric) -> masa_id / NULL
--   fn_rezervasyon_tutari(rezervasyon)     -> ön sipariş toplam tutarı
--   fn_giris_dogrula(kullanici, sifre)     -> doğruysa kullanıcı satırı
--
-- Tablo okuyan fonksiyonlar SECURITY DEFINER'dır: view'lar içinden
-- çağrıldıklarında, çağıran kullanıcının tablolara doğrudan erişimi
-- olmasa da çalışabilsinler.
-- =====================================================================

SET ROLE ahenk_admin;
SET search_path = ahenk, public;

-- ---------------------------------------------------------------------
-- Telefon maskeleme: ilk 4 ve son 2 karakter görünür, aradaki rakamlar *
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_telefon_maskele(p_telefon TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE PARALLEL SAFE
AS $$
    SELECT CASE
        WHEN p_telefon IS NULL THEN NULL
        WHEN char_length(p_telefon) <= 6 THEN repeat('*', char_length(p_telefon))
        ELSE left(p_telefon, 4)
             || regexp_replace(substr(p_telefon, 5, char_length(p_telefon) - 6), '[0-9]', '*', 'g')
             || right(p_telefon, 2)
    END;
$$;

-- ---------------------------------------------------------------------
-- E-posta maskeleme: kullanıcı adının yalnızca ilk harfi görünür
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_eposta_maskele(p_eposta TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE PARALLEL SAFE
AS $$
    SELECT CASE
        WHEN p_eposta IS NULL OR position('@' IN p_eposta) = 0 THEN p_eposta
        ELSE left(p_eposta, 1) || '***' || substr(p_eposta, position('@' IN p_eposta))
    END;
$$;

-- ---------------------------------------------------------------------
-- Masa, verilen saatte 2 saatlik süre için boş mu?
-- p_haric_rez: güncellenen rezervasyonun kendisiyle çakışma sayılmasın diye.
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_masa_musait_mi(
    p_masa_id    SMALLINT,
    p_baslangic  TIMESTAMP,
    p_haric_rez  INTEGER DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE sql STABLE
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
    SELECT EXISTS (SELECT 1 FROM masalar m WHERE m.masa_id = p_masa_id AND m.aktif)
       AND NOT EXISTS (
            SELECT 1
            FROM rezervasyonlar r
            WHERE r.masa_id = p_masa_id
              AND r.masa_mesgul
              AND tsrange(r.baslangic, r.bitis) && tsrange(p_baslangic, p_baslangic + INTERVAL '2 hours')
              AND r.rezervasyon_id IS DISTINCT FROM p_haric_rez
       );
$$;

-- ---------------------------------------------------------------------
-- Alanda, kişi sayısına yeten ve o saatte boş olan en küçük masayı bulur.
-- Uygun masa yoksa NULL döner.
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_uygun_masa_bul(
    p_alan_id    SMALLINT,
    p_baslangic  TIMESTAMP,
    p_kisi       SMALLINT,
    p_haric_rez  INTEGER DEFAULT NULL
)
RETURNS SMALLINT
LANGUAGE sql STABLE
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
    SELECT m.masa_id
    FROM masalar m
    WHERE m.alan_id = p_alan_id
      AND m.aktif
      AND m.kapasite >= p_kisi
      AND fn_masa_musait_mi(m.masa_id, p_baslangic, p_haric_rez)
    ORDER BY m.kapasite, m.masa_no
    LIMIT 1;
$$;

-- ---------------------------------------------------------------------
-- Rezervasyonun ön sipariş toplam tutarı (sipariş yoksa 0)
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_rezervasyon_tutari(p_rezervasyon_id INTEGER)
RETURNS NUMERIC(12,2)
LANGUAGE sql STABLE
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
    SELECT COALESCE(SUM(o.adet * o.birim_fiyat), 0)::NUMERIC(12,2)
    FROM rezervasyon_on_siparisleri o
    WHERE o.rezervasyon_id = p_rezervasyon_id;
$$;

-- ---------------------------------------------------------------------
-- Site girişi: kullanıcı adı ve şifre doğruysa kullanıcının bilgilerini,
-- yanlışsa boş sonuç döndürür. Şifre özeti veritabanından dışarı çıkmaz;
-- ahenk_uygulama kullanıcısı "kullanicilar" tablosunu göremez.
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_giris_dogrula(p_kullanici_adi TEXT, p_sifre TEXT)
RETURNS TABLE (kullanici_adi TEXT, ad_soyad TEXT, rol TEXT)
LANGUAGE sql STABLE
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
    SELECT k.kullanici_adi, k.ad_soyad, k.rol
    FROM kullanicilar k
    WHERE k.kullanici_adi = lower(btrim(p_kullanici_adi))
      AND k.aktif
      AND k.sifre_ozeti = public.crypt(p_sifre, k.sifre_ozeti);
$$;

RESET ROLE;
