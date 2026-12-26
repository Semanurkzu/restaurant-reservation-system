-- =====================================================================
-- AHENK - 01: Şema, tablolar, anahtarlar ve kısıtlar
--
-- 11 varlık (tablo):
--   musteriler, kategoriler, sefler, menu_ogeleri, oturma_alanlari,
--   masalar, rezervasyon_durumlari, rezervasyonlar,
--   rezervasyon_on_siparisleri, rezervasyon_gecmisi, kullanicilar
--
-- Normalizasyon: Eski SQLite sürümünde tek bir "Reservations" tablosu
-- vardı ve müşteri adı/telefonu, oturma alanı ve durum her satırda
-- metin olarak tekrar ediyordu. Bunlar ayrı tablolara bölündü (3NF):
--   - Müşteri bilgisi  -> musteriler        (telefon bir kez tutulur)
--   - Oturma alanı     -> oturma_alanlari + masalar
--   - Durum            -> rezervasyon_durumlari (sabit değer listesi)
--   - Menü kategorisi  -> kategoriler, ilham alınan şef -> sefler
--   - Ön sipariş       -> rezervasyon_on_siparisleri (çoka-çok ilişki)
--
-- Kısıt türleri: PRIMARY KEY, FOREIGN KEY, UNIQUE, NOT NULL, CHECK,
--                DEFAULT, EXCLUDE (çakışan masa rezervasyonunu engeller)
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;   -- EXCLUDE kısıtı için
CREATE EXTENSION IF NOT EXISTS pgcrypto;     -- şifre özetleri (bcrypt) için

CREATE SCHEMA ahenk AUTHORIZATION ahenk_admin;
SET ROLE ahenk_admin;
SET search_path = ahenk, public;

-- ---------------------------------------------------------------------
-- 1. MÜŞTERİLER
-- ---------------------------------------------------------------------
CREATE TABLE musteriler (
    musteri_id    INTEGER GENERATED ALWAYS AS IDENTITY,
    ad_soyad      VARCHAR(80)  NOT NULL,
    telefon       VARCHAR(30)  NOT NULL,
    eposta        VARCHAR(120),
    kayit_tarihi  TIMESTAMP    NOT NULL DEFAULT LOCALTIMESTAMP(0),

    CONSTRAINT pk_musteriler PRIMARY KEY (musteri_id),
    CONSTRAINT uq_musteriler_telefon UNIQUE (telefon),
    CONSTRAINT uq_musteriler_eposta UNIQUE (eposta),
    CONSTRAINT ck_musteriler_ad_uzunluk CHECK (char_length(btrim(ad_soyad)) BETWEEN 3 AND 80),
    CONSTRAINT ck_musteriler_telefon_bicim CHECK (telefon ~ '^\+?[0-9 ()-]{7,30}$'),
    CONSTRAINT ck_musteriler_eposta_bicim CHECK (eposta IS NULL OR eposta ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);

-- ---------------------------------------------------------------------
-- 2. KATEGORİLER
-- ---------------------------------------------------------------------
CREATE TABLE kategoriler (
    kategori_id  SMALLINT GENERATED ALWAYS AS IDENTITY,
    ad           VARCHAR(40) NOT NULL,
    sira         SMALLINT    NOT NULL DEFAULT 0,

    CONSTRAINT pk_kategoriler PRIMARY KEY (kategori_id),
    CONSTRAINT uq_kategoriler_ad UNIQUE (ad),
    CONSTRAINT ck_kategoriler_sira CHECK (sira >= 0)
);

-- ---------------------------------------------------------------------
-- 3. ŞEFLER (menüdeki yemeklere ilham veren şefler)
-- ---------------------------------------------------------------------
CREATE TABLE sefler (
    sef_id    SMALLINT GENERATED ALWAYS AS IDENTITY,
    ad_soyad  VARCHAR(80) NOT NULL,

    CONSTRAINT pk_sefler PRIMARY KEY (sef_id),
    CONSTRAINT uq_sefler_ad UNIQUE (ad_soyad)
);

-- ---------------------------------------------------------------------
-- 4. MENÜ ÖĞELERİ
--    menu_id elle verilir: wwwroot/images/dishes/{menu_id}.jpg ile eşleşir.
-- ---------------------------------------------------------------------
CREATE TABLE menu_ogeleri (
    menu_id      INTEGER       NOT NULL,
    kategori_id  SMALLINT      NOT NULL,
    sef_id       SMALLINT,
    ad           VARCHAR(80)   NOT NULL,
    aciklama     VARCHAR(300)  NOT NULL,
    fiyat        NUMERIC(10,2) NOT NULL,
    renk_sinifi  VARCHAR(30)   NOT NULL DEFAULT 'accent-terracotta',
    sef_ozel     BOOLEAN       NOT NULL DEFAULT FALSE,
    aktif        BOOLEAN       NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_menu_ogeleri PRIMARY KEY (menu_id),
    CONSTRAINT fk_menu_kategori FOREIGN KEY (kategori_id)
        REFERENCES kategoriler (kategori_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_menu_sef FOREIGN KEY (sef_id)
        REFERENCES sefler (sef_id) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT uq_menu_ad UNIQUE (ad),
    CONSTRAINT ck_menu_fiyat CHECK (fiyat > 0 AND fiyat < 100000),
    CONSTRAINT ck_menu_renk CHECK (renk_sinifi IN ('accent-terracotta', 'accent-sage', 'accent-ocean', 'accent-lemon'))
);

-- ---------------------------------------------------------------------
-- 5. OTURMA ALANLARI
-- ---------------------------------------------------------------------
CREATE TABLE oturma_alanlari (
    alan_id   SMALLINT GENERATED ALWAYS AS IDENTITY,
    ad        VARCHAR(30)  NOT NULL,
    aciklama  VARCHAR(200),

    CONSTRAINT pk_oturma_alanlari PRIMARY KEY (alan_id),
    CONSTRAINT uq_oturma_alanlari_ad UNIQUE (ad)
);

-- ---------------------------------------------------------------------
-- 6. MASALAR
-- ---------------------------------------------------------------------
CREATE TABLE masalar (
    masa_id   SMALLINT GENERATED ALWAYS AS IDENTITY,
    alan_id   SMALLINT    NOT NULL,
    masa_no   VARCHAR(10) NOT NULL,
    kapasite  SMALLINT    NOT NULL,
    aktif     BOOLEAN     NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_masalar PRIMARY KEY (masa_id),
    CONSTRAINT fk_masa_alan FOREIGN KEY (alan_id)
        REFERENCES oturma_alanlari (alan_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_masalar_no UNIQUE (masa_no),
    CONSTRAINT ck_masalar_kapasite CHECK (kapasite BETWEEN 1 AND 12)
);

-- ---------------------------------------------------------------------
-- 7. REZERVASYON DURUMLARI (sabit değer / lookup tablosu)
-- ---------------------------------------------------------------------
CREATE TABLE rezervasyon_durumlari (
    durum_id  SMALLINT    NOT NULL,
    ad        VARCHAR(20) NOT NULL,
    aktif_mi  BOOLEAN     NOT NULL,   -- masayı meşgul eder mi?

    CONSTRAINT pk_rezervasyon_durumlari PRIMARY KEY (durum_id),
    CONSTRAINT uq_rezervasyon_durumlari_ad UNIQUE (ad)
);

-- ---------------------------------------------------------------------
-- 8. REZERVASYONLAR
--    Bir rezervasyon masayı 2 saat boyunca meşgul eder (bitis sütunu
--    otomatik hesaplanır). EXCLUDE kısıtı, aynı masanın çakışan saatlerde
--    iki kez ayrılmasını veritabanı seviyesinde engeller.
-- ---------------------------------------------------------------------
CREATE TABLE rezervasyonlar (
    rezervasyon_id    INTEGER GENERATED ALWAYS AS IDENTITY,
    musteri_id        INTEGER      NOT NULL,
    masa_id           SMALLINT     NOT NULL,
    durum_id          SMALLINT     NOT NULL DEFAULT 1,
    baslangic         TIMESTAMP(0) NOT NULL,
    bitis             TIMESTAMP(0) GENERATED ALWAYS AS (baslangic + INTERVAL '2 hours') STORED,
    kisi_sayisi       SMALLINT     NOT NULL,
    ozel_gun          BOOLEAN      NOT NULL DEFAULT FALSE,
    ozel_not          VARCHAR(250),
    masa_mesgul       BOOLEAN      NOT NULL DEFAULT TRUE,  -- durumdan türetilir (tetikleyici)
    olusturma_tarihi  TIMESTAMP(0) NOT NULL DEFAULT LOCALTIMESTAMP(0),

    CONSTRAINT pk_rezervasyonlar PRIMARY KEY (rezervasyon_id),
    CONSTRAINT fk_rez_musteri FOREIGN KEY (musteri_id)
        REFERENCES musteriler (musteri_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_rez_masa FOREIGN KEY (masa_id)
        REFERENCES masalar (masa_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_rez_durum FOREIGN KEY (durum_id)
        REFERENCES rezervasyon_durumlari (durum_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_rez_kisi_sayisi CHECK (kisi_sayisi BETWEEN 1 AND 12),
    CONSTRAINT ck_rez_saat CHECK (baslangic::time BETWEEN TIME '12:00' AND TIME '23:00'),
    CONSTRAINT ex_rez_masa_cakisma EXCLUDE USING gist (
        masa_id WITH =,
        tsrange(baslangic, bitis) WITH &&
    ) WHERE (masa_mesgul)
);

-- ---------------------------------------------------------------------
-- 9. REZERVASYON ÖN SİPARİŞLERİ (rezervasyon <-> menü, çoka-çok)
-- ---------------------------------------------------------------------
CREATE TABLE rezervasyon_on_siparisleri (
    rezervasyon_id  INTEGER       NOT NULL,
    menu_id         INTEGER       NOT NULL,
    adet            SMALLINT      NOT NULL DEFAULT 1,
    birim_fiyat     NUMERIC(10,2) NOT NULL,  -- sipariş anındaki fiyat saklanır

    CONSTRAINT pk_on_siparis PRIMARY KEY (rezervasyon_id, menu_id),
    CONSTRAINT fk_on_siparis_rez FOREIGN KEY (rezervasyon_id)
        REFERENCES rezervasyonlar (rezervasyon_id) ON DELETE CASCADE,
    CONSTRAINT fk_on_siparis_menu FOREIGN KEY (menu_id)
        REFERENCES menu_ogeleri (menu_id) ON DELETE RESTRICT,
    CONSTRAINT ck_on_siparis_adet CHECK (adet BETWEEN 1 AND 50),
    CONSTRAINT ck_on_siparis_fiyat CHECK (birim_fiyat > 0)
);

-- ---------------------------------------------------------------------
-- 10. REZERVASYON GEÇMİŞİ (denetim kaydı, tetikleyici ile dolar)
-- ---------------------------------------------------------------------
CREATE TABLE rezervasyon_gecmisi (
    gecmis_id       BIGINT GENERATED ALWAYS AS IDENTITY,
    rezervasyon_id  INTEGER      NOT NULL,   -- silinen kayıtlar da izlensin diye FK yok
    islem           VARCHAR(10)  NOT NULL,
    eski_durum      VARCHAR(20),
    yeni_durum      VARCHAR(20),
    islem_zamani    TIMESTAMP(0) NOT NULL DEFAULT LOCALTIMESTAMP(0),
    islem_yapan     NAME         NOT NULL DEFAULT session_user,

    CONSTRAINT pk_rezervasyon_gecmisi PRIMARY KEY (gecmis_id),
    CONSTRAINT ck_gecmis_islem CHECK (islem IN ('EKLEME', 'GUNCELLEME', 'SILME'))
);

-- ---------------------------------------------------------------------
-- 11. KULLANICILAR (siteye giriş yapan restoran çalışanları)
--     Şifrenin kendisi hiçbir yerde tutulmaz; yalnızca bcrypt özeti saklanır.
-- ---------------------------------------------------------------------
CREATE TABLE kullanicilar (
    kullanici_id   INTEGER GENERATED ALWAYS AS IDENTITY,
    kullanici_adi  VARCHAR(30) NOT NULL,
    sifre_ozeti    VARCHAR(72) NOT NULL,
    ad_soyad       VARCHAR(80) NOT NULL,
    rol            VARCHAR(10) NOT NULL DEFAULT 'personel',
    aktif          BOOLEAN     NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_kullanicilar PRIMARY KEY (kullanici_id),
    CONSTRAINT uq_kullanicilar_adi UNIQUE (kullanici_adi),
    CONSTRAINT ck_kullanicilar_adi CHECK (kullanici_adi ~ '^[a-z0-9_.]{3,30}$'),
    CONSTRAINT ck_kullanicilar_ozet CHECK (sifre_ozeti LIKE '$2a$%'),
    CONSTRAINT ck_kullanicilar_rol CHECK (rol IN ('yonetici', 'personel'))
);

-- ---------------------------------------------------------------------
-- TETİKLEYİCİLER
-- ---------------------------------------------------------------------

-- masa_mesgul sütununu durum tablosundan doldurur (EXCLUDE kısıtı
-- başka tabloya bakamadığı için bu bilgi satırda tutulur).
CREATE FUNCTION trg_rez_masa_mesgul() RETURNS trigger
LANGUAGE plpgsql
SET search_path = ahenk, pg_temp   -- pgAdmin'den elle yapılan işlemlerde de çalışsın
AS $$
BEGIN
    SELECT d.aktif_mi INTO NEW.masa_mesgul
    FROM rezervasyon_durumlari d
    WHERE d.durum_id = NEW.durum_id;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_rez_masa_mesgul
    BEFORE INSERT OR UPDATE OF durum_id ON rezervasyonlar
    FOR EACH ROW EXECUTE FUNCTION trg_rez_masa_mesgul();

-- Her ekleme / durum değişikliği / silme işlemini geçmiş tablosuna yazar.
CREATE FUNCTION trg_rez_gecmis() RETURNS trigger
LANGUAGE plpgsql
SET search_path = ahenk, pg_temp   -- pgAdmin'den elle yapılan işlemlerde de çalışsın
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO rezervasyon_gecmisi (rezervasyon_id, islem, yeni_durum)
        SELECT NEW.rezervasyon_id, 'EKLEME', d.ad
        FROM rezervasyon_durumlari d WHERE d.durum_id = NEW.durum_id;
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO rezervasyon_gecmisi (rezervasyon_id, islem, eski_durum, yeni_durum)
        SELECT NEW.rezervasyon_id, 'GUNCELLEME', e.ad, y.ad
        FROM rezervasyon_durumlari e, rezervasyon_durumlari y
        WHERE e.durum_id = OLD.durum_id AND y.durum_id = NEW.durum_id;
        RETURN NEW;
    ELSE
        INSERT INTO rezervasyon_gecmisi (rezervasyon_id, islem, eski_durum)
        SELECT OLD.rezervasyon_id, 'SILME', d.ad
        FROM rezervasyon_durumlari d WHERE d.durum_id = OLD.durum_id;
        RETURN OLD;
    END IF;
END;
$$;

CREATE TRIGGER tg_rez_gecmis
    AFTER INSERT OR UPDATE OR DELETE ON rezervasyonlar
    FOR EACH ROW EXECUTE FUNCTION trg_rez_gecmis();

RESET ROLE;
