-- =====================================================================
-- AHENK - 07: Örnek veriler
-- Rezervasyon tarihleri bugüne göre hesaplanır; böylece script ne zaman
-- çalıştırılırsa çalıştırılsın hem geçmiş hem yaklaşan kayıtlar olur.
-- =====================================================================

SET ROLE ahenk_admin;
SET search_path = ahenk, public;

INSERT INTO rezervasyon_durumlari (durum_id, ad, aktif_mi) VALUES
    (1, 'Bekliyor',     TRUE),
    (2, 'Onaylandı',    TRUE),
    (3, 'İptal Edildi', FALSE);

INSERT INTO kategoriler (ad, sira) VALUES
    ('Başlangıç', 1), ('Salata', 2), ('Ana Yemek', 3), ('Tatlı', 4), ('İçecek', 5);

INSERT INTO sefler (ad_soyad) VALUES
    ('Gordon Ramsay'), ('Nobu Matsuhisa'), ('Heston Blumenthal'),
    ('Thomas Keller'), ('Massimo Bottura');

-- Menü (eski MenuController içindeki sabit listeden taşındı)
INSERT INTO menu_ogeleri (menu_id, kategori_id, sef_id, ad, aciklama, fiyat, renk_sinifi, sef_ozel)
SELECT v.menu_id, k.kategori_id, s.sef_id, v.ad, v.aciklama, v.fiyat, v.renk, v.sef_ozel
FROM (VALUES
    (1,  'Başlangıç', NULL, 'Füme Patlıcan', 'İsli yoğurt, ceviz ve nar ekşisi ile.', 185, 'accent-sage', TRUE),
    (2,  'Ana Yemek', NULL, 'Deniz Mahsullü Risotto', 'Karides, kalamar, safran ve parmesan ile.', 465, 'accent-ocean', TRUE),
    (3,  'Ana Yemek', NULL, 'Dana Kaburga', 'Sekiz saat pişmiş kaburga, patates püresi ve demi-glace.', 540, 'accent-terracotta', FALSE),
    (4,  'Salata',    NULL, 'Mevsim Bahçesi', 'Taze yeşillikler, keçi peyniri ve turunç sos.', 220, 'accent-sage', FALSE),
    (5,  'Tatlı',     NULL, 'Limonlu Cheesecake', 'Limon kreması, badem kırığı ve orman meyveleri.', 195, 'accent-lemon', FALSE),
    (6,  'İçecek',    NULL, 'Alkolsüz İmza İçeceği', 'Narenciye, fesleğen ve ev yapımı şurup.', 170, 'accent-ocean', FALSE),
    (7,  'Ana Yemek', 'Gordon Ramsay', 'Dana Wellington', 'Mantar duxelles, ince çıtır hamur, kök sebzeler ve nar-ekşi erik jus.', 790, 'accent-terracotta', TRUE),
    (8,  'Ana Yemek', 'Nobu Matsuhisa', 'Miso Siyah Morina', 'Üç gün misoda dinlendirilmiş morina, zencefil turşusu ve narenciye.', 720, 'accent-ocean', TRUE),
    (9,  'Başlangıç', 'Heston Blumenthal', 'Et Meyvesi', 'Mandalina görünümünde tavuk ciğeri parfe, ızgara ekşi maya ve baharatlı jöle.', 395, 'accent-lemon', FALSE),
    (10, 'Başlangıç', 'Thomas Keller', 'İstiridye ve İnciler', 'İstiridye, inci tapiyoka sabayon, mersin balığı ve havyar dokunuşu.', 610, 'accent-ocean', FALSE),
    (11, 'Tatlı',     'Massimo Bottura', 'Düşen Limon Tartı', 'Limon kreması, kırılgan tart parçaları, bergamot ve yoğunlaştırılmış süt dondurması.', 290, 'accent-lemon', TRUE),
    (12, 'Başlangıç', NULL, 'Köz Kereviz', 'Kereviz kreması, yanık elma, fındık ve adaçayı yağı.', 340, 'accent-sage', FALSE),
    (13, 'Başlangıç', NULL, 'Deniz Tarağı', 'Karnabahar ipeği, yeşil elma ve limon otu.', 680, 'accent-ocean', TRUE),
    (14, 'Başlangıç', NULL, 'Enginar Kalbi', 'Bakla ezmesi, dereotu emülsiyonu ve çıtır pirinç.', 360, 'accent-sage', FALSE),
    (15, 'Başlangıç', NULL, 'İçli Köfte Yorumu', 'İnce bulgur çıtırı, kuzu tartar ve isot kreması.', 440, 'accent-terracotta', FALSE),
    (16, 'Başlangıç', NULL, 'Pancar Gülü', 'İsli keçi peyniri, vişne ve kavrulmuş çekirdek.', 325, 'accent-terracotta', FALSE),
    (17, 'Ana Yemek', NULL, 'Kuzu Sırtı', 'Fermente biber, firik buğdayı ve kekik jus.', 860, 'accent-terracotta', TRUE),
    (18, 'Ana Yemek', NULL, 'Ege Levreği', 'Rezene, koruk sosu ve deniz börülcesi.', 745, 'accent-ocean', FALSE),
    (19, 'Ana Yemek', NULL, 'Ördek Göğsü', 'Vişne, mor havuç ve kakuleli ördek jus.', 825, 'accent-terracotta', FALSE),
    (20, 'Ana Yemek', NULL, 'Trüflü Mantı', 'Minik dana mantısı, manda yoğurdu ve siyah trüf.', 640, 'accent-sage', FALSE),
    (21, 'Ana Yemek', NULL, 'Karnabahar', 'Köz karnabahar, tahin, kapari ve limon konfi.', 520, 'accent-sage', FALSE),
    (22, 'Salata',    NULL, 'Narenciye & Rezene', 'Kan portakalı, rezene, taze badem ve sumak.', 280, 'accent-lemon', FALSE),
    (23, 'Salata',    NULL, 'Izgara Şeftali', 'Burrata, fesleğen yağı ve domates suyu.', 315, 'accent-sage', FALSE),
    (24, 'Tatlı',     NULL, 'Antep Fıstığı', 'Fıstık pralin, baklava yaprağı ve süt dondurması.', 320, 'accent-sage', TRUE),
    (25, 'Tatlı',     NULL, 'Kakao Bahçesi', 'Bitter kakao, keçiboynuzu karamel ve kahve toprağı.', 310, 'accent-terracotta', FALSE),
    (26, 'Tatlı',     NULL, 'Ayva & Ihlamur', 'Poşe ayva, ıhlamur kreması ve ceviz kıtırı.', 285, 'accent-lemon', FALSE),
    (27, 'İçecek',    NULL, 'Sumak Tonik', 'Sumak, pembe greyfurt, ardıç ve soda; tamamen alkolsüz.', 190, 'accent-terracotta', FALSE),
    (28, 'İçecek',    NULL, 'Beyaz Çay & Yasemin', 'Soğuk demleme beyaz çay, yasemin ve beyaz şeftali.', 185, 'accent-lemon', FALSE),
    (29, 'İçecek',    NULL, 'Kavrulmuş Elma', 'Elma kabuğu, tarçın, tütsülenmiş çay ve soda; tamamen alkolsüz.', 195, 'accent-sage', FALSE)
) AS v(menu_id, kategori, sef, ad, aciklama, fiyat, renk, sef_ozel)
JOIN kategoriler k ON k.ad = v.kategori
LEFT JOIN sefler s ON s.ad_soyad = v.sef;

INSERT INTO oturma_alanlari (ad, aciklama) VALUES
    ('Salon',      'Ana salon, pencere kenarı ve orta masalar'),
    ('Teras',      'Açık hava, mevsime göre ısıtmalı'),
    ('Şef Masası', 'Mutfağa bakan, şefin anlatımıyla tadım deneyimi'),
    ('Özel Oda',   'Kalabalık gruplar ve kutlamalar için kapalı oda');

INSERT INTO masalar (alan_id, masa_no, kapasite)
SELECT a.alan_id, v.masa_no, v.kapasite
FROM (VALUES
    ('Salon', 'S1', 2), ('Salon', 'S2', 2), ('Salon', 'S3', 4), ('Salon', 'S4', 4),
    ('Salon', 'S5', 4), ('Salon', 'S6', 6), ('Salon', 'S7', 8),
    ('Teras', 'T1', 2), ('Teras', 'T2', 4), ('Teras', 'T3', 4), ('Teras', 'T4', 6),
    ('Şef Masası', 'SM1', 6),
    ('Özel Oda', 'O1', 12)
) AS v(alan, masa_no, kapasite)
JOIN oturma_alanlari a ON a.ad = v.alan;

INSERT INTO musteriler (ad_soyad, telefon, eposta) VALUES
    ('Beyza',            '0500 000 00 01', NULL),
    ('Nisa',             '0500 000 00 02', NULL),
    ('Semanur',          '0500 000 00 03', NULL),
    ('Ayşe Yılmaz',      '0532 111 22 33', 'ayse.yilmaz@ornek.com'),
    ('Mehmet Kaya',      '0533 222 33 44', 'mehmet.kaya@ornek.com'),
    ('Zeynep Demir',     '0541 333 44 55', 'zeynep@ornek.com'),
    ('Can Öztürk',       '0542 444 55 66', NULL),
    ('Elif Şahin',       '0505 555 66 77', 'elif.sahin@ornek.com'),
    ('Burak Arslan',     '0506 666 77 88', NULL),
    ('Selin Aydın',      '0535 777 88 99', 'selin.aydin@ornek.com'),
    ('Emre Çelik',       '0536 888 99 00', NULL),
    ('Deniz Koç',        '0537 999 00 11', 'deniz.koc@ornek.com'),
    ('Merve Polat',      '0538 123 45 67', NULL),
    ('Kerem Yıldız',     '0539 234 56 78', 'kerem@ornek.com'),
    ('Ece Kurt',         '0543 345 67 89', NULL);

-- Rezervasyonlar: gun = bugüne göre gün farkı (eksi: geçmiş)
INSERT INTO rezervasyonlar (musteri_id, masa_id, durum_id, baslangic, kisi_sayisi, ozel_gun, ozel_not)
SELECT mu.musteri_id, m.masa_id, v.durum_id,
       CURRENT_DATE + v.gun + v.saat, v.kisi, v.ozel_gun, v.ozel_not
FROM (VALUES
    ('0500 000 00 01', 'SM1',  1, TIME '19:00', 3,  2, TRUE,  'Doğum günü sürprizi.'),
    ('0500 000 00 02', 'T1',   2, TIME '20:00', 2,  1, FALSE, NULL),
    ('0500 000 00 03', 'S3',   3, TIME '19:30', 4,  1, FALSE, 'Pencere kenarı olursa sevinirim.'),
    ('0532 111 22 33', 'S1',   1, TIME '20:30', 2,  1, TRUE,  'Evlilik yıl dönümü.'),
    ('0533 222 33 44', 'O1',   4, TIME '19:00', 10, 1, TRUE,  'Şirket yemeği, fatura istenecek.'),
    ('0541 333 44 55', 'T2',   2, TIME '13:00', 3,  2, FALSE, NULL),
    ('0542 444 55 66', 'S6',   5, TIME '21:00', 5,  1, FALSE, NULL),
    ('0505 555 66 77', 'S2',   6, TIME '19:00', 2,  1, FALSE, 'Glütensiz menü.'),
    ('0506 666 77 88', 'T4',   7, TIME '20:00', 6,  1, TRUE,  'Mezuniyet kutlaması.'),
    ('0535 777 88 99', 'S4',   3, TIME '21:30', 3,  3, FALSE, NULL),
    -- geçmiş rezervasyonlar
    ('0536 888 99 00', 'S3',  -1, TIME '19:00', 4,  2, FALSE, NULL),
    ('0537 999 00 11', 'T1',  -2, TIME '20:00', 2,  2, TRUE,  'Doğum günü.'),
    ('0538 123 45 67', 'SM1', -3, TIME '19:30', 6,  2, FALSE, NULL),
    ('0539 234 56 78', 'S7',  -3, TIME '20:00', 8,  2, TRUE,  'Aile yemeği.'),
    ('0543 345 67 89', 'S1',  -4, TIME '19:00', 2,  3, FALSE, NULL),
    ('0532 111 22 33', 'S5',  -5, TIME '20:30', 4,  2, FALSE, NULL),
    ('0533 222 33 44', 'T3',  -6, TIME '13:30', 4,  2, FALSE, NULL),
    ('0541 333 44 55', 'O1',  -7, TIME '19:00', 12, 2, TRUE,  'Nişan yemeği.'),
    ('0505 555 66 77', 'S2',  -8, TIME '21:00', 2,  2, FALSE, NULL),
    ('0500 000 00 01', 'T2',  -9, TIME '20:00', 4,  2, FALSE, NULL),
    ('0500 000 00 02', 'S3', -10, TIME '19:00', 3,  2, FALSE, NULL),
    ('0500 000 00 03', 'SM1',-12, TIME '20:00', 5,  2, TRUE,  'Tadım menüsü.'),
    ('0536 888 99 00', 'S6', -14, TIME '19:30', 6,  2, FALSE, NULL),
    ('0537 999 00 11', 'T4', -15, TIME '20:30', 5,  3, FALSE, NULL),
    ('0542 444 55 66', 'S4', -20, TIME '19:00', 3,  2, FALSE, NULL)
) AS v(telefon, masa_no, gun, saat, kisi, durum_id, ozel_gun, ozel_not)
JOIN musteriler mu ON mu.telefon = v.telefon
JOIN masalar m     ON m.masa_no  = v.masa_no
ORDER BY v.gun;

-- Ön siparişler (rezervasyonun sırasına göre eşleştirilir)
INSERT INTO rezervasyon_on_siparisleri (rezervasyon_id, menu_id, adet, birim_fiyat)
SELECT r.rezervasyon_id, v.menu_id, v.adet, mo.fiyat
FROM (VALUES
    -- (müşteri telefonu, gün farkı, menu_id, adet)
    ('0500 000 00 01',   1, 7,  2), ('0500 000 00 01',  1, 24, 3), ('0500 000 00 01',  1, 27, 3),
    ('0532 111 22 33',   1, 10, 1), ('0532 111 22 33',  1, 8,  2), ('0532 111 22 33',  1, 11, 2),
    ('0533 222 33 44',   4, 17, 4), ('0533 222 33 44',  4, 7,  4), ('0533 222 33 44',  4, 1,  5),
    ('0533 222 33 44',   4, 24, 6), ('0533 222 33 44',  4, 6, 10),
    ('0506 666 77 88',   7, 20, 3), ('0506 666 77 88',  7, 2,  3), ('0506 666 77 88',  7, 25, 6),
    ('0537 999 00 11',  -2, 11, 2), ('0537 999 00 11', -2, 28, 2),
    ('0538 123 45 67',  -3, 13, 6), ('0538 123 45 67', -3, 17, 3), ('0538 123 45 67', -3, 7, 3),
    ('0539 234 56 78',  -3, 15, 4), ('0539 234 56 78', -3, 20, 4), ('0539 234 56 78', -3, 24, 8),
    ('0541 333 44 55',  -7, 7,  6), ('0541 333 44 55', -7, 18, 6), ('0541 333 44 55', -7, 24, 12),
    ('0541 333 44 55',  -7, 27, 12),
    ('0532 111 22 33',  -5, 1,  2), ('0532 111 22 33', -5, 19, 2),
    ('0500 000 00 03', -12, 9,  5), ('0500 000 00 03',-12, 10, 5), ('0500 000 00 03',-12, 11, 5),
    ('0536 888 99 00', -14, 2,  3), ('0536 888 99 00',-14, 3,  3), ('0536 888 99 00',-14, 24, 6)
) AS v(telefon, gun, menu_id, adet)
JOIN musteriler mu   ON mu.telefon = v.telefon
JOIN rezervasyonlar r ON r.musteri_id = mu.musteri_id AND r.baslangic::date = CURRENT_DATE + v.gun
JOIN menu_ogeleri mo ON mo.menu_id = v.menu_id;

-- Site kullanıcıları. Şifreler ders projesi için örnektir.
INSERT INTO kullanicilar (kullanici_adi, sifre_ozeti, ad_soyad, rol) VALUES
    ('yonetici', public.crypt('Ahenk.2026', public.gen_salt('bf')),    'AHENK Yöneticisi', 'yonetici'),
    ('personel', public.crypt('Personel.2026', public.gen_salt('bf')), 'Salon Personeli',  'personel');

ANALYZE musteriler, kategoriler, sefler, menu_ogeleri, oturma_alanlari, masalar,
        rezervasyon_durumlari, rezervasyonlar, rezervasyon_on_siparisleri, kullanicilar;

RESET ROLE;
