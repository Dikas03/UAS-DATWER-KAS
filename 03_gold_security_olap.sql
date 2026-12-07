-- ============================================================================
-- TAHAP 4: TATA KELOLA KEAMANAN DATA (DATA MASKING) & LAPISAN GOLD OLAP
-- Platform: Google BigQuery (Standard SQL)
-- Dataset Tujuan: praktikum-dwh-afkar.gold
-- ============================================================================

-- 1. Dynamic Data Masking untuk Perlindungan Email Mitra (PII) via VIEW
CREATE OR REPLACE VIEW `praktikum-dwh-afkar.gold.vw_game_sales_intern` AS
SELECT
  title,
  console,
  genre,
  publisher,
  critic_score,
  total_sales,
  na_sales,
  jp_sales,
  pal_sales,
  other_sales,
  release_date,
  REGEXP_REPLACE(
    publisher_email,
    r'(^.{2})[^@]*(@.{3}).*$',
    r'\1***\2***.com'
  ) AS masked_publisher_email
FROM `praktikum-dwh-afkar.silver.fact_game_sales`;

-- 2. Tabel Agregasi Multidimensi OLAP menggunakan Operator ROLLUP
CREATE OR REPLACE TABLE `praktikum-dwh-afkar.gold.olap_sales_rollup` AS
SELECT
  COALESCE(console, 'ALL CONSOLES') AS console,
  COALESCE(genre, 'ALL GENRES') AS genre,
  COUNT(title) AS total_games,
  ROUND(SUM(total_sales), 2) AS total_global_sales,
  ROUND(AVG(critic_score), 2) AS avg_critic_score
FROM `praktikum-dwh-afkar.silver.fact_game_sales`
WHERE total_sales > 0
GROUP BY ROLLUP(console, genre);

-- 3. Tabel Peringkat Top 10 Game per Konsol & Pangsa Pasar (Window Functions)
CREATE OR REPLACE TABLE `praktikum-dwh-afkar.gold.top_games_per_console` AS
SELECT
  console,
  title,
  genre,
  publisher,
  total_sales,
  RANK() OVER (PARTITION BY console ORDER BY total_sales DESC) AS rank_in_console,
  ROUND(
    total_sales / NULLIF(SUM(total_sales) OVER (PARTITION BY console), 0) * 100,
    2
  ) AS pct_share_in_console
FROM `praktikum-dwh-afkar.silver.fact_game_sales`
WHERE total_sales > 0
QUALIFY rank_in_console <= 10;

-- 4. Verifikasi Hasil Data Masking
SELECT title, publisher, masked_publisher_email, total_sales
FROM `praktikum-dwh-afkar.gold.vw_game_sales_intern`
ORDER BY total_sales DESC
LIMIT 5;

-- 5. Verifikasi Efisiensi Pemindaian Tabel OLAP Gold (~14,29 KB)
SELECT console, genre, total_games, total_global_sales, avg_critic_score
FROM `praktikum-dwh-afkar.gold.olap_sales_rollup`
ORDER BY total_global_sales DESC
LIMIT 15;
