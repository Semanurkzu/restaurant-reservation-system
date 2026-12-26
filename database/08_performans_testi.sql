-- =====================================================================
-- AHENK - 08: Sorgu performansı testi (sunum için)
--
-- Çalıştırma:  psql -U postgres -d ahenk -f database/08_performans_testi.sql
--
-- Tüm test tek bir işlem (transaction) içinde yapılır ve sonunda
-- ROLLBACK edilir: veritabanında kalıcı değişiklik olmaz.
-- 1) Tabloya ~100.000 geçmiş rezervasyon eklenir.
-- 2) Aynı sorgular indeks OLMADAN ve indeks İLE "EXPLAIN ANALYZE"
--    ile çalıştırılır. "Seq Scan" -> "Index Scan" değişimini ve
--    "Execution Time" farkını ekran görüntüsü olarak sunumda kullanın.
-- =====================================================================

\encoding UTF8
SET search_path = ahenk, public;
\timing on

BEGIN;

-- Test verisi: 2000'den itibaren her 3 saatte bir, masalara sırayla dağıtılır
INSERT INTO rezervasyonlar (musteri_id, masa_id, durum_id, baslangic, kisi_sayisi)
SELECT 1 + (g % 15),
       1 + (g % 13),
       2,
       TIMESTAMP '2000-01-01 12:00' + (g / 13) * INTERVAL '1 day' + (g % 4) * INTERVAL '3 hours',
       1 + (g % 2)
FROM generate_series(0, 99999) AS g;

ANALYZE rezervasyonlar;

\echo '================ 1) Tarih aralığı sorgusu - İNDEKSSİZ ================'
DROP INDEX ix_rez_baslangic;
DROP INDEX ix_rez_bekleyen;
EXPLAIN ANALYZE
SELECT rezervasyon_id, baslangic, kisi_sayisi
FROM rezervasyonlar
WHERE baslangic BETWEEN TIMESTAMP '2010-03-01' AND TIMESTAMP '2010-03-07';

\echo '================ 1) Tarih aralığı sorgusu - İNDEKSLİ ================='
CREATE INDEX ix_rez_baslangic ON rezervasyonlar (baslangic);
EXPLAIN ANALYZE
SELECT rezervasyon_id, baslangic, kisi_sayisi
FROM rezervasyonlar
WHERE baslangic BETWEEN TIMESTAMP '2010-03-01' AND TIMESTAMP '2010-03-07';

\echo '================ 2) Müşterinin rezervasyonları - İNDEKSSİZ ==========='
DROP INDEX ix_rez_musteri;
EXPLAIN ANALYZE
SELECT count(*) FROM rezervasyonlar WHERE musteri_id = 7;

\echo '================ 2) Müşterinin rezervasyonları - İNDEKSLİ ============'
CREATE INDEX ix_rez_musteri ON rezervasyonlar (musteri_id);
EXPLAIN ANALYZE
SELECT count(*) FROM rezervasyonlar WHERE musteri_id = 7;

\echo '================ 3) Kısmi indeks: onay bekleyenler ==================='
-- Tam durum indeksini kaldırıp yalnızca kısmi indeksle deniyoruz;
-- boyut farkı için 5. bölümdeki listeye bakın.
DROP INDEX ix_rez_durum;
CREATE INDEX ix_rez_bekleyen ON rezervasyonlar (baslangic) WHERE durum_id = 1;
EXPLAIN ANALYZE
SELECT rezervasyon_id, baslangic
FROM rezervasyonlar
WHERE durum_id = 1
ORDER BY baslangic
LIMIT 20;

\echo '================ 4) Masa uygunluğu (EXCLUDE kısıtının GiST indeksi) =='
EXPLAIN ANALYZE
SELECT fn_masa_musait_mi(3::smallint, TIMESTAMP '2010-03-03 19:00');

EXPLAIN ANALYZE
SELECT 1 FROM rezervasyonlar r
WHERE r.masa_id = 3 AND r.masa_mesgul
  AND tsrange(r.baslangic, r.bitis) && tsrange(TIMESTAMP '2010-03-03 19:00', TIMESTAMP '2010-03-03 21:00');

\echo '================ 5) İndeks boyutları =================================='
SELECT indexrelname AS indeks, pg_size_pretty(pg_relation_size(indexrelid)) AS boyut
FROM pg_stat_user_indexes
WHERE schemaname = 'ahenk' AND relname = 'rezervasyonlar'
ORDER BY pg_relation_size(indexrelid) DESC;

ROLLBACK;

-- Sayaçlar (IDENTITY) ROLLBACK ile geri alınmaz; test sonrası kaldığı yere çekilir
SELECT setval(pg_get_serial_sequence('ahenk.rezervasyonlar', 'rezervasyon_id'),
              (SELECT COALESCE(max(rezervasyon_id), 0) + 1 FROM ahenk.rezervasyonlar), false);
SELECT setval(pg_get_serial_sequence('ahenk.rezervasyon_gecmisi', 'gecmis_id'),
              (SELECT COALESCE(max(gecmis_id), 0) + 1 FROM ahenk.rezervasyon_gecmisi), false);
