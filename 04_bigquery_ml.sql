-- ============================================================================
-- TAHAP 5: ADVANCED ANALYTICS IN-DATABASE DENGAN BIGQUERY ML
-- Platform: Google BigQuery ML (LINEAR_REG)
-- Tujuan: Prediksi angka penjualan global (total_sales) & integrasi Looker Studio
-- ============================================================================

-- 1. Melatih Model Regresi Linear langsung di dalam BigQuery
CREATE OR REPLACE MODEL `praktikum-dwh-afkar.gold.model_prediksi_penjualan`
OPTIONS(
  model_type = 'LINEAR_REG',
  input_label_cols = ['total_sales']
) AS
SELECT
  console,
  genre,
  publisher,
  critic_score,
  EXTRACT(YEAR FROM release_date) AS release_year,
  total_sales
FROM `praktikum-dwh-afkar.silver.fact_game_sales`
WHERE total_sales > 0
  AND critic_score IS NOT NULL
  AND release_date IS NOT NULL;

-- 2. Evaluasi Performa Model (MAE, MSE, R2 Score)
SELECT *
FROM ML.EVALUATE(
  MODEL `praktikum-dwh-afkar.gold.model_prediksi_penjualan`
);

-- 3. Menyimpan Hasil Prediksi Aktual vs Estimasi ke Tabel Gold (Sumber Looker Studio)
CREATE OR REPLACE TABLE `praktikum-dwh-afkar.gold.ml_sales_predictions` AS
SELECT
  title,
  console,
  genre,
  publisher,
  critic_score,
  total_sales AS actual_sales,
  ROUND(predicted_total_sales, 2) AS predicted_sales,
  ROUND(total_sales - predicted_total_sales, 2) AS selisih_prediksi
FROM ML.PREDICT(
  MODEL `praktikum-dwh-afkar.gold.model_prediksi_penjualan`,
  (
    SELECT
      title,
      console,
      genre,
      publisher,
      critic_score,
      EXTRACT(YEAR FROM release_date) AS release_year,
      total_sales
    FROM `praktikum-dwh-afkar.silver.fact_game_sales`
    WHERE total_sales > 0
      AND critic_score IS NOT NULL
      AND release_date IS NOT NULL
  )
);

-- 4. Simulasi Prediksi Potensi Penjualan Game Baru (Demo Presentasi)
SELECT
  skenario_game,
  console,
  genre,
  critic_score,
  ROUND(predicted_total_sales, 2) AS estimasi_penjualan_juta
FROM ML.PREDICT(
  MODEL `praktikum-dwh-afkar.gold.model_prediksi_penjualan`,
  (
    SELECT
      'Game Action AAA (Skor Tinggi)' AS skenario_game,
      'PS4' AS console,
      'Action' AS genre,
      'Rockstar Games' AS publisher,
      9.5 AS critic_score,
      2026 AS release_year
    UNION ALL
    SELECT
      'Game Indie Simulasi (Skor Sedang)' AS skenario_game,
      'PC' AS console,
      'Simulation' AS genre,
      'Unsoed Interactive' AS publisher,
      7.2 AS critic_score,
      2026 AS release_year
  )
);
