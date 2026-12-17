-- =====================================================================
-- AHENK - 04: Stored procedure'ler
--
--   sp_rezervasyon_olustur  : "Masa Ayır" formu (INSERT)
--   sp_rezervasyon_guncelle : "Düzenle" formu   (UPDATE)
--   sp_rezervasyon_sil      : "Sil" onayı        (DELETE)
--
-- Procedure'ler SECURITY DEFINER'dır: sahibinin (ahenk_admin) yetkisiyle
-- çalışır. Böylece web uygulamasının kullanıcısı (ahenk_uygulama)
-- tablolara doğrudan yazma yetkisi olmadan, yalnızca bu kontrollü
-- yollardan veri değiştirebilir.
-- Hata mesajları Türkçedir; uygulama bunları formda kullanıcıya gösterir.
-- =====================================================================

SET ROLE ahenk_admin;
SET search_path = ahenk, public;

-- ---------------------------------------------------------------------
-- Yeni rezervasyon
--   1. Tarih / saat kontrolü
--   2. Müşteriyi telefona göre bulur; yoksa ekler, varsa adını günceller
--   3. Seçilen alanda kişi sayısına uygun boş masayı bulur
--   4. Rezervasyonu "Bekliyor" durumunda kaydeder ve id'yi döndürür
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_rezervasyon_olustur(
    p_ad_soyad    VARCHAR,
    p_telefon     VARCHAR,
    p_baslangic   TIMESTAMP,
    p_kisi        SMALLINT,
    p_alan        VARCHAR,
    p_ozel_gun    BOOLEAN,
    p_not         VARCHAR,
    INOUT p_rezervasyon_id INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
DECLARE
    v_alan_id    SMALLINT;
    v_masa_id    SMALLINT;
    v_musteri_id INTEGER;
BEGIN
    p_baslangic := date_trunc('minute', p_baslangic);

    IF p_baslangic <= LOCALTIMESTAMP THEN
        RAISE EXCEPTION 'Rezervasyon tarihi gelecekte olmalıdır.';
    END IF;

    IF p_baslangic::time NOT BETWEEN TIME '12:00' AND TIME '23:00' THEN
        RAISE EXCEPTION 'Rezervasyonlar 12:00 ile 23:00 arasında alınır.';
    END IF;

    SELECT alan_id INTO v_alan_id FROM oturma_alanlari WHERE ad = p_alan;
    IF v_alan_id IS NULL THEN
        RAISE EXCEPTION 'Geçerli bir oturma tercihi seçiniz.';
    END IF;

    v_masa_id := fn_uygun_masa_bul(v_alan_id, p_baslangic, p_kisi);
    IF v_masa_id IS NULL THEN
        RAISE EXCEPTION '% alanında bu saatte % kişilik boş masa kalmadı. Lütfen başka bir saat veya alan seçiniz.',
            p_alan, p_kisi;
    END IF;

    INSERT INTO musteriler (ad_soyad, telefon)
    VALUES (btrim(p_ad_soyad), btrim(p_telefon))
    ON CONFLICT (telefon) DO UPDATE SET ad_soyad = EXCLUDED.ad_soyad
    RETURNING musteri_id INTO v_musteri_id;

    INSERT INTO rezervasyonlar (musteri_id, masa_id, durum_id, baslangic, kisi_sayisi, ozel_gun, ozel_not)
    VALUES (v_musteri_id, v_masa_id, 1, p_baslangic, p_kisi, COALESCE(p_ozel_gun, FALSE), NULLIF(btrim(p_not), ''))
    RETURNING rezervasyon_id INTO p_rezervasyon_id;

EXCEPTION
    -- Aynı anda iki kişi aynı masayı almaya çalışırsa EXCLUDE kısıtı devreye girer
    WHEN exclusion_violation THEN
        RAISE EXCEPTION 'Seçtiğiniz masa az önce başka bir misafir tarafından ayrıldı. Lütfen tekrar deneyiniz.';
END;
$$;

-- ---------------------------------------------------------------------
-- Rezervasyon güncelleme
--   Alan, saat veya kişi sayısı değiştiyse (ya da mevcut masa artık
--   uygun değilse) yeni bir masa atanır. İptal edilen rezervasyon
--   masasını boşaltır, yeni masa aranmaz.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_rezervasyon_guncelle(
    p_rezervasyon_id INTEGER,
    p_ad_soyad    VARCHAR,
    p_telefon     VARCHAR,
    p_baslangic   TIMESTAMP,
    p_kisi        SMALLINT,
    p_alan        VARCHAR,
    p_ozel_gun    BOOLEAN,
    p_not         VARCHAR,
    p_durum       VARCHAR
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
DECLARE
    v_mevcut       rezervasyonlar%ROWTYPE;
    v_alan_id      SMALLINT;
    v_durum_id     SMALLINT;
    v_durum_aktif  BOOLEAN;
    v_masa_id      SMALLINT;
    v_musteri_id   INTEGER;
    v_masa_uygun   BOOLEAN;
BEGIN
    p_baslangic := date_trunc('minute', p_baslangic);

    SELECT * INTO v_mevcut FROM rezervasyonlar WHERE rezervasyon_id = p_rezervasyon_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Rezervasyon bulunamadı (#%).', p_rezervasyon_id;
    END IF;

    SELECT alan_id INTO v_alan_id FROM oturma_alanlari WHERE ad = p_alan;
    IF v_alan_id IS NULL THEN
        RAISE EXCEPTION 'Geçerli bir oturma tercihi seçiniz.';
    END IF;

    SELECT durum_id, aktif_mi INTO v_durum_id, v_durum_aktif
    FROM rezervasyon_durumlari WHERE ad = p_durum;
    IF v_durum_id IS NULL THEN
        RAISE EXCEPTION 'Geçerli bir durum seçiniz.';
    END IF;

    IF p_baslangic::time NOT BETWEEN TIME '12:00' AND TIME '23:00' THEN
        RAISE EXCEPTION 'Rezervasyonlar 12:00 ile 23:00 arasında alınır.';
    END IF;

    v_masa_id := v_mevcut.masa_id;

    IF v_durum_aktif THEN
        -- Mevcut masa: aynı alanda mı, kişi sayısına yetiyor mu, o saatte boş mu?
        SELECT (m.alan_id = v_alan_id
                AND m.kapasite >= p_kisi
                AND fn_masa_musait_mi(m.masa_id, p_baslangic, p_rezervasyon_id))
        INTO v_masa_uygun
        FROM masalar m WHERE m.masa_id = v_mevcut.masa_id;

        IF NOT v_masa_uygun THEN
            v_masa_id := fn_uygun_masa_bul(v_alan_id, p_baslangic, p_kisi, p_rezervasyon_id);
            IF v_masa_id IS NULL THEN
                RAISE EXCEPTION '% alanında bu saatte % kişilik boş masa yok.', p_alan, p_kisi;
            END IF;
        END IF;
    END IF;

    INSERT INTO musteriler (ad_soyad, telefon)
    VALUES (btrim(p_ad_soyad), btrim(p_telefon))
    ON CONFLICT (telefon) DO UPDATE SET ad_soyad = EXCLUDED.ad_soyad
    RETURNING musteri_id INTO v_musteri_id;

    UPDATE rezervasyonlar
    SET musteri_id  = v_musteri_id,
        masa_id     = v_masa_id,
        durum_id    = v_durum_id,
        baslangic   = p_baslangic,
        kisi_sayisi = p_kisi,
        ozel_gun    = COALESCE(p_ozel_gun, FALSE),
        ozel_not    = NULLIF(btrim(p_not), '')
    WHERE rezervasyon_id = p_rezervasyon_id;

EXCEPTION
    WHEN exclusion_violation THEN
        RAISE EXCEPTION 'Masa bu saatte başka bir rezervasyonla çakışıyor. Lütfen başka bir saat seçiniz.';
END;
$$;

-- ---------------------------------------------------------------------
-- Rezervasyon silme (ön siparişleri ON DELETE CASCADE ile silinir;
-- silme işlemi rezervasyon_gecmisi tablosuna tetikleyiciyle yazılır)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_rezervasyon_sil(p_rezervasyon_id INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ahenk, pg_temp
AS $$
BEGIN
    DELETE FROM rezervasyonlar WHERE rezervasyon_id = p_rezervasyon_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Rezervasyon bulunamadı (#%).', p_rezervasyon_id;
    END IF;
END;
$$;

RESET ROLE;
