-- =====================================================================
-- AHENK - Tüm veritabanını sıfırdan kurar.
--
--   psql -U postgres -f database/kur.sql
--
-- UYARI: "ahenk" veritabanı varsa silinip yeniden oluşturulur.
-- =====================================================================
\set ON_ERROR_STOP on
\encoding UTF8

\echo '>> 00 Veritabanı ve roller'
\ir 00_veritabani_ve_roller.sql

\connect ahenk
-- \connect istemci kodlamasını sıfırlar; Türkçe Windows'ta (WIN1254) yeniden ayarlanmalı
\encoding UTF8

\echo '>> 01 Tablolar, anahtarlar, kısıtlar, tetikleyiciler'
\ir 01_tablolar.sql
\echo '>> 02 İndeksler'
\ir 02_indeksler.sql
\echo '>> 03 Fonksiyonlar'
\ir 03_fonksiyonlar.sql
\echo '>> 04 Stored procedure''ler'
\ir 04_stored_procedureler.sql
\echo '>> 05 View''lar'
\ir 05_viewler.sql
\echo '>> 06 Yetkiler'
\ir 06_yetkiler.sql
\echo '>> 07 Örnek veriler'
\ir 07_ornek_veri.sql

\echo '>> Kurulum tamamlandı.'
