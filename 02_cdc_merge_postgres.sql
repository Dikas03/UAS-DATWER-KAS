-- ============================================================================
-- TAHAP 3: SIMULASI UPDATE DATA INKREMENTAL / CHANGE DATA CAPTURE (CDC)
-- Platform: PostgreSQL (Supabase) + Verifikasi Sinkronisasi BigQuery
-- Tujuan: Menjalankan DML MERGE INTO (Upsert) tanpa duplikasi data
-- ============================================================================

-- BAGIAN A: EKSEKUSI DI POSTGRESQL (SUPABASE SQL EDITOR)

-- 1. Membuat Tabel Utama & Tabel Staging di PostgreSQL
CREATE TABLE IF NOT EXISTS fact_game_sales (
    title VARCHAR(255),
    console VARCHAR(50),
    genre VARCHAR(100),
    publisher VARCHAR(150),
    developer VARCHAR(150),
    critic_score FLOAT8,
    total_sales FLOAT8,
    na_sales FLOAT8,
    jp_sales FLOAT8,
    pal_sales FLOAT8,
    other_sales FLOAT8,
    release_date DATE,
    release_year_date DATE,
    publisher_email VARCHAR(255),
    PRIMARY KEY (title, console)
);

CREATE TABLE IF NOT EXISTS stg_game_updates (
    LIKE fact_game_sales INCLUDING ALL
);

-- 2. Memasukkan Data Simulasi Perubahan Harian (1 Update + 1 Insert Baru)
TRUNCATE TABLE stg_game_updates;

INSERT INTO stg_game_updates VALUES
(
    'Grand Theft Auto V', 'PS4', 'Action', 'Rockstar Games', 'Rockstar North',
    9.7, 19.89, 6.36, 0.60, 9.91, 3.02,
    '2014-11-18', '2014-01-01', 'rockstargames@publisher-partner.com'
),
(
    'Nusantara Cyber Quest 2026', 'PC', 'Role-Playing', 'Unsoed Interactive', 'Purwokerto Studio',
    9.2, 1.45, 0.60, 0.35, 0.40, 0.10,
    '2026-11-15', '2026-01-01', 'unsoedinteractive@publisher-partner.com'
);

-- 3. Eksekusi Perintah MERGE INTO untuk Sinkronisasi Upsert
MERGE INTO fact_game_sales AS target
USING stg_game_updates AS source
ON target.title = source.title AND target.console = source.console
WHEN MATCHED THEN
    UPDATE SET
        total_sales = source.total_sales,
        na_sales = source.na_sales,
        jp_sales = source.jp_sales,
        pal_sales = source.pal_sales,
        other_sales = source.other_sales,
        critic_score = source.critic_score
WHEN NOT MATCHED THEN
    INSERT (
        title, console, genre, publisher, developer,
        critic_score, total_sales, na_sales, jp_sales, pal_sales, other_sales,
        release_date, release_year_date, publisher_email
    )
    VALUES (
        source.title, source.console, source.genre, source.publisher, source.developer,
        source.critic_score, source.total_sales, source.na_sales, source.jp_sales, source.pal_sales, source.other_sales,
        source.release_date, source.release_year_date, source.publisher_email
    );

-- 4. Verifikasi Hasil MERGE di PostgreSQL
SELECT title, console, publisher, total_sales, release_date
FROM fact_game_sales
WHERE (title = 'Grand Theft Auto V' AND console = 'PS4')
   OR title = 'Nusantara Cyber Quest 2026'
ORDER BY total_sales DESC;


-- ============================================================================
-- BAGIAN B: VERIFIKASI SETELAH RE-UPLOAD KE BIGQUERY SILVER (63.792 BARIS)
-- ============================================================================
/*
SELECT
  title,
  console,
  publisher,
  total_sales,
  release_date
FROM `praktikum-dwh-afkar.silver.fact_game_sales`
WHERE (title = 'Grand Theft Auto V' AND console = 'PS4')
   OR title = 'Nusantara Cyber Quest 2026'
ORDER BY total_sales DESC;
*/
