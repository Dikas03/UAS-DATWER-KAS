-- ============================================================================
-- TAHAP 1 & 2: TRANSFORMASI BRONZE KE SILVER, DEDUPLIKASI & CLUSTERING
-- Platform: Google BigQuery (Standard SQL)
-- Dataset Sumber: praktikum-dwh-afkar.bronze.raw_vgchartz_2024 (64.016 baris)
-- Dataset Tujuan: praktikum-dwh-afkar.silver.fact_game_sales (63.791 baris)
-- ============================================================================

-- 1. Pembuatan Tabel Fakta Bersih dengan Optimasi Clustering
CREATE OR REPLACE TABLE `praktikum-dwh-afkar.silver.fact_game_sales`
CLUSTER BY console, genre, publisher AS
SELECT
  title,
  console,
  genre,
  publisher,
  developer,
  critic_score,
  total_sales,
  na_sales,
  jp_sales,
  pal_sales,
  other_sales,
  release_date,
  DATE_TRUNC(release_date, YEAR) AS release_year_date,
  CONCAT(
    LOWER(REGEXP_REPLACE(publisher, r'[^a-zA-Z0-9]', '')),
    '@publisher-partner.com'
  ) AS publisher_email
FROM (
  SELECT
    TRIM(title) AS title,
    TRIM(console) AS console,
    COALESCE(NULLIF(TRIM(genre), ''), 'Unknown') AS genre,
    COALESCE(NULLIF(TRIM(publisher), ''), 'Unknown') AS publisher,
    COALESCE(NULLIF(TRIM(developer), ''), 'Unknown') AS developer,
    CAST(critic_score AS FLOAT64) AS critic_score,
    COALESCE(CAST(total_sales AS FLOAT64), 0.0) AS total_sales,
    COALESCE(CAST(na_sales AS FLOAT64), 0.0) AS na_sales,
    COALESCE(CAST(jp_sales AS FLOAT64), 0.0) AS jp_sales,
    COALESCE(CAST(pal_sales AS FLOAT64), 0.0) AS pal_sales,
    COALESCE(CAST(other_sales AS FLOAT64), 0.0) AS other_sales,
    SAFE_CAST(release_date AS DATE) AS release_date,
    ROW_NUMBER() OVER (
      PARTITION BY TRIM(title), TRIM(console)
      ORDER BY COALESCE(CAST(total_sales AS FLOAT64), 0.0) DESC
    ) AS rn
  FROM `praktikum-dwh-afkar.bronze.raw_vgchartz_2024`
  WHERE title IS NOT NULL AND TRIM(title) != ''
    AND console IS NOT NULL AND TRIM(console) != ''
)
WHERE rn = 1;

-- 2. Kueri Benchmark Performa: Agregasi pada Lapisan Bronze (Sebelum Optimasi)
SELECT
  TRIM(console) AS console,
  COALESCE(NULLIF(TRIM(genre), ''), 'Unknown') AS genre,
  COUNT(*) AS jumlah_game,
  ROUND(SUM(COALESCE(total_sales, 0.0)), 2) AS total_penjualan
FROM `praktikum-dwh-afkar.bronze.raw_vgchartz_2024`
WHERE title IS NOT NULL AND console IS NOT NULL
GROUP BY 1, 2
ORDER BY total_penjualan DESC;

-- 3. Kueri Benchmark Performa: Agregasi pada Lapisan Silver (Sesudah Cleaning & Clustering)
SELECT
  console,
  genre,
  COUNT(*) AS jumlah_game,
  ROUND(SUM(total_sales), 2) AS total_penjualan
FROM `praktikum-dwh-afkar.silver.fact_game_sales`
GROUP BY console, genre
ORDER BY total_penjualan DESC;
