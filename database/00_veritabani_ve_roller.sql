-- =====================================================================
-- AHENK - 00: Veritabanı ve roller
-- Bu dosya "postgres" süper kullanıcısıyla çalıştırılır (kur.sql içinden).
-- =====================================================================

-- Önceki kurulumu temizle (tekrar tekrar çalıştırılabilsin diye)
DROP DATABASE IF EXISTS ahenk WITH (FORCE);
DROP ROLE IF EXISTS ahenk_uygulama;
DROP ROLE IF EXISTS ahenk_raporcu;
DROP ROLE IF EXISTS ahenk_admin;

-- ---------------------------------------------------------------------
-- ROLLER (yetkilendirme)
--   ahenk_admin    : Tüm nesnelerin sahibi. Giriş yapamaz (NOLOGIN);
--                    nesneler bu rolün yetkileriyle oluşturulur.
--   ahenk_uygulama : Web sitesinin bağlandığı kullanıcı. Tablolara
--                    doğrudan yazamaz; yalnızca view okur ve
--                    stored procedure çalıştırır.
--   ahenk_raporcu  : Raporlama kullanıcısı. Yalnızca maskelenmiş
--                    rapor view'larını okuyabilir.
-- ---------------------------------------------------------------------
CREATE ROLE ahenk_admin NOLOGIN;
-- Not: Şifreler ders projesi için örnektir; gerçek ortamda değiştirin.
CREATE ROLE ahenk_uygulama LOGIN PASSWORD 'ahenk_uygulama_123' CONNECTION LIMIT 20;
CREATE ROLE ahenk_raporcu  LOGIN PASSWORD 'ahenk_raporcu_123'  CONNECTION LIMIT 5;

CREATE DATABASE ahenk
    OWNER ahenk_admin
    ENCODING 'UTF8'
    TEMPLATE template0;

-- Veritabanına varsayılan olarak herkes bağlanamasın
REVOKE ALL ON DATABASE ahenk FROM PUBLIC;
GRANT CONNECT ON DATABASE ahenk TO ahenk_uygulama, ahenk_raporcu;
