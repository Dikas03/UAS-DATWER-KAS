# Proyek UAS Data Warehouse — Arsitektur Medallion, CDC, & BigQuery ML

Repositori ini berisi seluruh skrip SQL (`DDL`, `DML`, `OLAP`, `Data Governance`, dan `BigQuery ML`) untuk implementasi **Cloud Data Warehouse** end-to-end menggunakan dataset penjualan video game global **VGChartz 2024** (`64.016` baris mentah) pada **Google BigQuery Sandbox**, **PostgreSQL (Supabase)**, dan **Looker Studio**.

## Identitas Akademik
- **Mata Kuliah:** Data Warehouse (Pertemuan 9–15)
- **Dosen Pengampu:** Ir. Mochammad Agri Triansyah, S.Kom., M.Kom.
- **Program Studi:** Informatika, Fakultas Teknik, Universitas Jenderal Soedirman
- **Author:** Afkar Aufaa Farros (NIM: H1D024085)

---

## Arsitektur Sistem (Medallion & Hybrid CDC)

```text
CSV Mentah (64.016 baris)
   │
   ▼ [Ingesti Awal]
BigQuery: bronze.raw_vgchartz_2024 (64.016 baris)
   │
   ▼ [01_bronze_to_silver.sql — Cleaning, Deduplikasi ROW_NUMBER, CLUSTER BY]
BigQuery: silver.fact_game_sales (63.791 baris)
   │
   ▼ [02_cdc_merge_postgres.sql — Ekspor CSV -> MERGE INTO di PostgreSQL Supabase -> Re-upload]
BigQuery: silver.fact_game_sales (63.792 baris terbarui)
   │
   ├──► [03_gold_security_olap.sql]
   │      ├── gold.vw_game_sales_intern   (Dynamic Data Masking PII via REGEXP_REPLACE)
   │      ├── gold.olap_sales_rollup      (Agregasi Multidimensi ROLLUP — 14,29 KB scan)
   │      └── gold.top_games_per_console  (Ranking & Market Share via Window Functions)
   │
   └──► [04_bigquery_ml.sql]
          ├── gold.model_prediksi_penjualan (Model Regresi Linear In-Database)
          └── gold.ml_sales_predictions     (Tabel Hasil Prediksi Aktual vs Estimasi)
                 │
                 ▼
          Looker Studio Dashboard (2 Halaman Interaktif)
```

---

## Struktur File Repositori

| Nama File | Deskripsi & Cakupan Materi |
| :--- | :--- |
| `01_bronze_to_silver.sql` | Pembersihan data (`TRIM`, `COALESCE`, `SAFE_CAST`), deduplikasi komposit `(title, console)` dengan `ROW_NUMBER()`, optimasi `CLUSTER BY console, genre, publisher`, serta kueri benchmark Bronze vs Silver (Materi 10 & 11). |
| `02_cdc_merge_postgres.sql` | Skema tabel utama & *staging* di PostgreSQL (Supabase), simulasi pembaruan *Grand Theft Auto V (PS4)* dan penambahan game baru melalui `MERGE INTO`, serta kueri verifikasi hasil sinkronisasi di BigQuery (Materi 9). |
| `03_gold_security_olap.sql` | Implementasi *Dynamic Data Masking* pada `publisher_email` melalui `VIEW`, tabel agregasi multidimensi `ROLLUP`, analisis peringkat & pangsa pasar menggunakan *Window Functions*, serta kueri verifikasi performa (Materi 12 & 13). |
| `04_bigquery_ml.sql` | Pelatihan model regresi linear (`CREATE MODEL`), evaluasi akurasi (`ML.EVALUATE`), penyimpanan tabel prediksi ke lapisan Gold (`ML.PREDICT`), serta simulasi prediksi penjualan rilis game baru (Materi 14). |

---

## Cara Menjalankan Skrip
1. Buat project Google Cloud (misalnya `praktikum-dwh-afkar`) beserta tiga dataset: `bronze`, `silver`, dan `gold` pada lokasi **US**.
2. Unggah dataset mentah VGChartz ke `bronze.raw_vgchartz_2024`.
3. Jalankan `01_bronze_to_silver.sql` di BigQuery Studio untuk membangun tabel bersih dan terklaster di lapisan Silver.
4. Ekspor hasil tabel Silver ke CSV, jalankan `02_cdc_merge_postgres.sql` di SQL Editor PostgreSQL (Supabase), lalu unggah kembali hasilnya ke `silver.fact_game_sales` dengan mode **Overwrite table**.
5. Jalankan `03_gold_security_olap.sql` dan `04_bigquery_ml.sql` secara berurutan di BigQuery Studio.
6. Hubungkan tabel-tabel pada dataset `gold` ke **Looker Studio** untuk visualisasi dashboard interaktif.
