# Analisis Performa E-Commerce Olist (PostgreSQL & Power BI)

Proyek analisis data *end-to-end* menggunakan **Brazilian E-Commerce Public Dataset by Olist** untuk mengevaluasi performa operasional logistik, tingkat retensi pelanggan, struktur beban ongkos kirim, potensi pendapatan yang hilang akibat pembatalan, serta perilaku pembayaran dan cicilan pelanggan.

Seluruh proses pengolahan data dibangun menggunakan **PostgreSQL** (mulai dari audit kualitas data, analisis bisnis, hingga pembuatan *analytical views* berpola *star schema*) yang terintegrasi dengan model data di **Power BI Desktop**.

---

## Ringkasan Tujuan & Masalah Bisnis

Proyek ini disusun untuk menjawab 5 pertanyaan bisnis utama:

1. **Logistik & Kepuasan Pelanggan:** Seberapa sering pengiriman terlambat dibandingkan estimasi, dan seberapa besar pengaruh keterlambatan terhadap *review score* pelanggan?
2. **Retensi Pembeli:** Berapa proporsi pembeli satu kali (*One-Time Buyer*) dibandingkan pembeli berulang (*Repeat Buyer*) berdasarkan identitas pembeli unik (`customer_unique_id`)?
3. **Beban Ongkir vs Harga Barang:** Kategori produk apa saja yang memiliki rasio ongkos kirim terhadap harga produk tertinggi?
4. **Pembatalan & Bottleneck Operasional:**
   - Berapa proporsi pesanan yang gagal/dibatalkan beserta potensi nilai transaksi yang hilang?
   - Pada pesanan yang terlambat, di mana letak hambatan utamanya: proses persiapan penjual (*seller handling*) atau pengiriman oleh kurir (*carrier transit*)?
5. **Metode Pembayaran & Pola Cicilan:** Metode pembayaran apa yang mendominasi nilai transaksi, dan bagaimana pengaruh jumlah cicilan kartu kredit terhadap rata-rata nilai belanja?

---

## Tech Stack

- **Database & Query Analysis:** PostgreSQL (CTE, Window Functions, `DISTINCT ON`, Analytical Views)
- **Business Intelligence:** Power BI Desktop (*Star Schema Data Modeling*)
- **Dataset:** Brazilian E-Commerce Public Dataset by Olist (9 tabel CSV)

---

## Struktur Proyek

```text
.
├── .gitignore
├── README.md
├── Olist_Ecommerce_Dashboard.pbix          # File Power BI (Star Schema Data Model)
└── Project Olist/
    ├── 01_data_audit.sql                   # Tahap 1: Audit kualitas & keunikan data
    ├── 02_business_analysis.sql            # Tahap 2: Query eksplorasi & analisis 5 masalah bisnis
    ├── 03_create_views.sql                 # Tahap 3: Pembuatan 5 analytical views untuk Power BI
    ├── olist_customers_dataset.csv
    ├── olist_geolocation_dataset.csv
    ├── olist_order_items_dataset.csv
    ├── olist_order_payments_dataset.csv
    ├── olist_order_reviews_dataset.csv
    ├── olist_orders_dataset.csv
    ├── olist_products_dataset.csv
    ├── olist_sellers_dataset.csv
    └── product_category_name_translation.csv
```

---

## Alur Pengerjaan Teknis

### 1. Audit Kualitas Data (`Project Olist/01_data_audit.sql`)
- Memeriksa distribusi status pesanan (`order_status`).
- Mengidentifikasi nilai `NULL` pada kolom tanggal kritis (`order_approved_at`, `order_delivered_carrier_date`, `order_delivered_customer_date`).
- Memvalidasi *granularity* tabel: keunikan `order_id`, perbedaan `customer_id` vs `customer_unique_id` (penting agar perhitungan retensi akurat), dan kemungkinan satu pesanan memiliki lebih dari satu review.
- Mengecek produk yang belum memiliki kategori atau belum memiliki padanan terjemahan Bahasa Inggris.

### 2. Analisis Bisnis (`Project Olist/02_business_analysis.sql`)
- **Bagian A (Masalah 1–3):** Analisis ketepatan pengiriman vs rating rata-rata, segmentasi retensi pembeli, serta 10 kategori produk dengan rasio ongkir tertinggi (filter minimal 100 item terjual).
- **Bagian B (Masalah 4–5):** Ringkasan status pesanan & nilai transaksi hilang, dekomposisi durasi penjual vs kurir dengan validasi urutan kronologis timestamp, dominasi metode pembayaran, serta korelasi kelompok tenor cicilan kartu kredit (`1x`, `2-3x`, `4-6x`, `7-10x`, `>10x`) terhadap nilai belanja.

### 3. Pemodelan Analytical Views (`Project Olist/03_create_views.sql`)
Membentuk lapisan *presentation view* yang bersih untuk konsumsi Power BI, lengkap dengan query verifikasi jumlah baris dan keunikan kunci pada setiap view:

| SQL View | Tabel Power BI | Granularity | Ringkasan Transformasi Utama |
|---|---|---|---|
| `vw_orders` | `Fact_Orders` | 1 baris = 1 `order_id` | Validasi kronologi tanggal (`is_durasi_valid`), klasifikasi `ketepatan_kirim`, durasi penjual/kurir/total, agregat `avg_review_score`, dan `total_pembayaran`. |
| `vw_order_items` | `Fact_Order_Items` | 1 baris = 1 item pesanan | Menyajikan harga barang, ongkir, serta kolom turunan `total_item_value`. |
| `vw_payments` | `Fact_Payment` | 1 baris = 1 entri pembayaran | Standardisasi label metode pembayaran, pengelompokan tenor cicilan (`kelompok_cicilan`), kolom bantu `urutan_cicilan`, dan filter `payment_type <> 'not_defined'`. |
| `vw_products` | `Dim_Products` | 1 baris = 1 `product_id` | Penggabungan terjemahan kategori Bahasa Inggris (fallback ke Portugis / `Uncategorized`), format judul `INITCAP`, dan dimensi `volume_cm3`. |
| `vw_customers` | `Dim_Customers` | 1 baris = 1 `customer_unique_id` | Profil kota/provinsi terbaru per pembeli unik (`DISTINCT ON`), total order terkirim, dan segmen retensi (`One-Time` vs `Repeat Buyer`). |

### Arsitektur Star Schema (Power BI)

```mermaid
erDiagram
    Dim_Customers ||--o{ Fact_Orders : "customer_unique_id"
    Fact_Orders ||--o{ Fact_Order_Items : "order_id"
    Fact_Orders ||--o{ Fact_Payment : "order_id"
    Dim_Products ||--o{ Fact_Order_Items : "product_id"
```

---

## Cara Menjalankan Ulang Proyek

1. **Siapkan Database PostgreSQL**
   - Buat database baru di PostgreSQL (misalnya `olist_ecommerce`).
   - Impor seluruh file CSV yang berada di folder `Project Olist/` ke tabel dengan nama yang sama dengan nama file (tanpa ekstensi `.csv`).
2. **Jalankan Skrip SQL Secara Berurutan**
   - `Project Olist/01_data_audit.sql` untuk memeriksa kondisi awal dataset.
   - `Project Olist/02_business_analysis.sql` untuk menjalankan seluruh query analisis bisnis.
   - `Project Olist/03_create_views.sql` untuk membuat 5 *analytical views* dan memverifikasi keunikan kuncinya.
3. **Buka Model Data Power BI**
   - Buka `Olist_Ecommerce_Dashboard.pbix` menggunakan **Power BI Desktop**.
   - Sesuaikan kredensial koneksi PostgreSQL lokal Anda bila ingin melakukan *refresh* data langsung dari database.

---

## Status Pengembangan

- [x] Audit kualitas data & validasi kunci tabel (`01_data_audit.sql`)
- [x] Eksplorasi dan analisis 5 masalah bisnis utama (`02_business_analysis.sql`)
- [x] Pembuatan 5 *analytical views* & verifikasi *granularity* (`03_create_views.sql`)
- [x] Pemodelan data *star schema* di Power BI (`Olist_Ecommerce_Dashboard.pbix`)
- [ ] Pembuatan halaman visualisasi interaktif & KPI di Power BI *(On Progress)*
- [ ] Penambahan screenshot dashboard & ringkasan insight bisnis utama

---

## Sumber Dataset

Dataset publik berasal dari Kaggle: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). Seluruh 9 file CSV mentah disertakan dalam folder `Project Olist/` untuk memudahkan reproduksi lokal.
