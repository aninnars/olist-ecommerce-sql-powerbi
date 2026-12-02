# Analisis Performa E-Commerce Olist (PostgreSQL & Power BI)

Proyek analisis data *end-to-end* menggunakan **Brazilian E-Commerce Public Dataset by Olist** (2016–2018) untuk mengevaluasi performa operasional logistik, tingkat retensi pelanggan, struktur beban ongkos kirim, potensi pendapatan yang hilang akibat pembatalan, serta perilaku pembayaran dan cicilan pelanggan.

Seluruh alur pengolahan data dibangun menggunakan **PostgreSQL** (audit kualitas data, eksplorasi bisnis, hingga pembuatan *analytical views* berpola *star schema*) dan divisualisasikan secara interaktif menggunakan **Power BI Desktop**.

---

## Pratinjau Dashboard Power BI

Dashboard dibagi menjadi 2 halaman analitis yang dilengkapi filter global **Tahun** (`Dim_Date`) dan **Provinsi Pelanggan / `customer_state`** (`Dim_Customers`):

### Halaman 1 — Executive & Logistics Performance
*Monitoring pertumbuhan omzet bulanan, tingkat pembatalan pesanan, ketepatan pengiriman, serta evaluasi bottleneck logistik (penjual vs kurir).*

![Halaman 1 - Executive & Logistics Performance](assets/dashboard_page1_executive_logistics.png)

### Halaman 2 — Customer, Freight & Payments
*Analisis retensi pelanggan unik, kategori produk dengan beban ongkos kirim tertinggi, dominasi metode pembayaran, serta dampak tenor cicilan kartu kredit.*

![Halaman 2 - Customer, Freight & Payments](assets/dashboard_page2_customer_freight_payments.png)

---

## Ringkasan Tujuan & Masalah Bisnis

Proyek ini disusun untuk menjawab 5 pertanyaan bisnis utama:

1. **Logistik & Kepuasan Pelanggan:** Seberapa sering pengiriman terlambat dibandingkan estimasi, dan seberapa besar pengaruh keterlambatan terhadap *review score* pelanggan?
2. **Retensi Pembeli:** Berapa proporsi pembeli satu kali (*One-Time Buyer*) dibandingkan pembeli berulang (*Repeat Buyer*) berdasarkan identitas pembeli unik (`customer_unique_id`)?
3. **Beban Ongkir vs Harga Barang:** Kategori produk apa saja yang memiliki rasio ongkos kirim terhadap harga produk tertinggi?
4. **Pembatalan & Bottleneck Operasional:**
   - Berapa proporsi pesanan yang gagal/dibatalkan beserta potensi nilai transaksi yang hilang (*Lost Revenue*)?
   - Pada pesanan yang terlambat, di mana letak hambatan utamanya: proses persiapan penjual (*seller handling*) atau pengiriman oleh kurir (*carrier transit*)?
5. **Metode Pembayaran & Pola Cicilan:** Metode pembayaran apa yang mendominasi nilai transaksi, dan bagaimana pengaruh jumlah cicilan kartu kredit terhadap rata-rata nilai belanja?

---

## Temuan Utama & Rekomendasi Strategis

### Ringkasan Metrik Utama (KPI)

| Kategori | Metrik Utama | Nilai |
|---|---|---|
| **Skala Bisnis** | Total Pesanan (`Total Orders`) | **99.441** pesanan |
| **Pendapatan** | Total Pendapatan Terkirim (`Total Revenue`) | **R\$ 15,42 Juta** (R\$ 15.422.461,77) |
| **Nilai Keranjang** | Rata-Rata Nilai Pesanan (`AOV`) | **R\$ 159,85** |
| **Pembatalan** | Potensi Pendapatan Hilang (`Lost Revenue`) | **R\$ 269.735,11** (1.234 pesanan / 1,24%) |
| **Logistik** | Tingkat Keterlambatan (`% Late Delivery`) | **6,77%** (6.534 dari 96.478 pesanan terkirim) |
| **Kepuasan** | Rata-Rata Rating Keseluruhan (`Avg Review Score`) | **4,16 / 5,00** |
| **Pelanggan** | Pembeli Unik Terkirim & Tingkat Retensi (`% Repeat Buyer`) | **93.358** pembeli (**3,00%** / 2.801 *Repeat Buyers*) |
| **Ongkos Kirim** | Rasio Ongkir terhadap Harga Produk (`% Rasio Ongkir`) | **16,63%** |

### Detail Insight & Rekomendasi Bisnis

1. **Keterlambatan Pengiriman Menurunkan Skor Ulasan secara Drastis**
   - **Temuan:** Sebanyak **93,23%** (**89.936** pesanan) tiba tepat waktu dan memperoleh rata-rata rating tinggi sebesar **4,29**. Sebaliknya, **6,77%** (**6.534** pesanan) yang terlambat mengalami penurunan rata-rata rating secara tajam menjadi **2,27** (anjlok lebih dari **2 poin bintang**).
   - **Rekomendasi:** Kalibrasi ulang buffer estimasi pengiriman pada rute jarak jauh/lintas negara bagian serta terapkan komunikasi proaktif disertai kompensasi otomatis (misalnya *voucher* belanja berikutnya) saat paket terdeteksi melewati batas estimasi.

2. **Bottleneck Utama Pengiriman Terletak pada Kurir (Carrier Transit), Bukan Penjual**
   - **Temuan:** Dari total seluruh pesanan, **97,02%** (**96.478**) berhasil terkirim, **1,74%** (**1.729**) masih dalam proses, dan **1,24%** (**1.234**) gagal/dibatalkan dengan *Lost Revenue* sebesar **R\$ 269.735,11**. Dekomposisi waktu pengiriman menunjukkan pada pesanan tepat waktu rata-rata persiapan penjual hanya **2,65 hari** dan kurir **8,00 hari**. Namun pada pesanan terlambat, waktu proses penjual naik menjadi **5,57 hari**, sedangkan waktu transit kurir melonjak hampir **3,5x lipat** menjadi **27,88 hari**.
   - **Rekomendasi:** Evaluasi ulang SLA mitra kurir (3PL) pada jalur distribusi yang memakan waktu hampir satu bulan, perluas titik *fulfillment* / gudang regional untuk memangkas jarak pengiriman antarnusa, dan perketat batas waktu penyerahan barang oleh penjual ke kurir maksimal 3 hari kerja.

3. **Tingkat Retensi Pelanggan Sangat Rendah (97% One-Time Buyers)**
   - **Temuan:** Dari **93.358** pelanggan unik dengan pesanan terkirim, hanya **2.801** pelanggan (**3,00%**) yang berbelanja lebih dari satu kali, sementara **90.557** pelanggan (**97,00%**) hanya berbelanja satu kali. Pertumbuhan omzet bulanan hingga puncak *Black Friday* (November 2017) dan stabilisasi di atas **R\$ 1 juta/bulan** sepanjang 2018 masih ditopang oleh akuisisi pembeli baru.
   - **Rekomendasi:** Bangun kampanye *Post-Purchase CRM* otomatis (14–30 hari pasca pesanan diterima dengan rating ≥ 4) berupa rekomendasi produk komplementer, program poin loyalitas, atau insentif diskon pembelian kedua untuk mengonversi *One-Time Buyers* menjadi pelanggan berulang.

4. **Beban Ongkos Kirim Tinggi pada Barang Murah & Barang Berdimensi Besar**
   - **Temuan:** Rata-rata rasio ongkir keseluruhan tercatat **16,63%**, tetapi pada kategori dengan minimal 100 item terjual, beban ongkir menembus lebih dari seperempat hingga sepertiga harga barang—tertinggi pada **Christmas Supplies (36,52%)**, **Signaling And Security (30,39%)**, **Electronics (29,46%)**, dan **Food Drink (29,41%)**, disusul kategori furnitur seperti **Furniture Living Room (26,27%)** dan **Furniture Decor (23,65%** dari **8.160 item**).
   - **Rekomendasi:** Terapkan skema *product bundling* dan ambang batas belanja minimum (*minimum order value* untuk subsidi ongkir) pada kategori bernilai satuan rendah seperti *Electronics* (rata-rata harga R\$ 56,81) dan *Food Drink* (R\$ 55,55) agar ukuran keranjang meningkat dan proporsi ongkir menjadi lebih ringan bagi pembeli.

5. **Kartu Kredit Mendominasi Transaksi & Tenor Panjang Mendorong Nilai Belanja hingga 3,76x Lipat**
   - **Temuan:** **Credit Card** menyumbang **78,46%** (**R\$ 12,10 juta**) dari total omzet terkirim, jauh mengungguli **Boleto** (**17,96%** / **R\$ 2,77 juta**), **Voucher** (**2,22%** / **R\$ 0,34 juta**), dan **Debit Card** (**1,35%** / **R\$ 0,21 juta**). Semakin panjang tenor cicilan kartu kredit yang dipilih, semakin tinggi nilai rata-rata pembayarannya: mulai dari **R\$ 95,60** (`1x Bayar Lunas`), **R\$ 133,63** (`2–3x`), **R\$ 180,48** (`4–6x`), **R\$ 330,87** (`7–10x`), hingga **R\$ 359,40** pada kelompok `>10x Cicilan`.
   - **Rekomendasi:** Pertahankan fasilitas cicilan kartu kredit bertenor menengah–panjang khusus untuk pembelian di atas ambang AOV (misalnya ≥ R\$ 250) guna mendorong *upselling* produk bernilai tinggi sembari menjaga efisiensi biaya MDR/bunga cicilan pada transaksi bernominal kecil.

---

## Tech Stack

- **Database & Query Analysis:** PostgreSQL (CTE, Window Functions, `DISTINCT ON`, Analytical Views)
- **Business Intelligence:** Power BI Desktop (*Star Schema Data Modeling*, DAX Measures, Interactive Visuals)
- **Dataset:** Brazilian E-Commerce Public Dataset by Olist (9 tabel CSV)

---

## Struktur Proyek

```text
.
├── .gitignore
├── README.md
├── Olist_Ecommerce_Dashboard.pbix                          # File Power BI lengkap (Data Model, DAX & 2 Halaman Dashboard)
├── assets/
│   ├── dashboard_page1_executive_logistics.png             # Screenshot bersih Halaman 1: Executive & Logistics
│   └── dashboard_page2_customer_freight_payments.png       # Screenshot bersih Halaman 2: Customer, Freight & Payments
└── Project Olist/
    ├── 01_data_audit.sql                                   # Tahap 1: Audit kualitas & keunikan data
    ├── 02_business_analysis.sql                            # Tahap 2: Query eksplorasi & analisis 5 masalah bisnis
    ├── 03_create_views.sql                                 # Tahap 3: Pembuatan 5 analytical views untuk Power BI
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
- Memvalidasi *granularity* tabel: keunikan `order_id`, perbedaan `customer_id` vs `customer_unique_id` (krusial untuk akurasi analisis retensi), dan kemungkinan satu pesanan memiliki lebih dari satu review.
- Mengecek produk yang belum memiliki kategori atau belum memiliki padanan terjemahan Bahasa Inggris.

### 2. Analisis Bisnis (`Project Olist/02_business_analysis.sql`)
- **Bagian A (Masalah 1–3):** Analisis ketepatan pengiriman vs rating rata-rata, segmentasi retensi pembeli unik, serta 10 kategori produk dengan rasio ongkir tertinggi (filter minimal 100 item terjual).
- **Bagian B (Masalah 4–5):** Ringkasan status pesanan & nilai transaksi hilang, dekomposisi durasi penjual vs kurir dengan validasi urutan kronologis timestamp, dominasi metode pembayaran, serta korelasi kelompok tenor cicilan kartu kredit (`1x`, `2-3x`, `4-6x`, `7-10x`, `>10x`) terhadap nilai belanja.

### 3. Pemodelan Analytical Views (`Project Olist/03_create_views.sql`)
Membentuk lapisan *presentation view* yang bersih untuk konsumsi Power BI, lengkap dengan query verifikasi jumlah baris dan keunikan kunci pada setiap view:

| SQL View | Tabel Power BI | Granularity | Ringkasan Transformasi Utama |
|---|---|---|---|
| `vw_orders` | `Fact_Orders` | 1 baris = 1 `order_id` | Validasi kronologi tanggal (`is_durasi_valid`), klasifikasi `ketepatan_kirim`, durasi penjual/kurir/total, agregat `avg_review_score`, dan `total_pembayaran`. |
| `vw_order_items` | `Fact_Order_Items` | 1 baris = 1 item pesanan | Menyajikan harga barang, ongkir, serta kolom turunan `total_item_value`. |
| `vw_payments` | `Fact_Payment` | 1 baris = 1 entri pembayaran | Standardisasi label metode pembayaran, pengelompokan tenor cicilan (`kelompok_cicilan`), kolom bantu pengurutan `urutan_cicilan`, dan filter `payment_type <> 'not_defined'`. |
| `vw_products` | `Dim_Products` | 1 baris = 1 `product_id` | Penggabungan terjemahan kategori Bahasa Inggris (fallback ke Portugis / `Uncategorized`), format judul `INITCAP`, dan dimensi `volume_cm3`. |
| `vw_customers` | `Dim_Customers` | 1 baris = 1 `customer_unique_id` | Profil kota/provinsi terbaru per pembeli unik (`DISTINCT ON`), total order terkirim, dan segmen retensi (`One-Time` vs `Repeat Buyer`). |

### 4. Arsitektur Star Schema & DAX di Power BI (`Olist_Ecommerce_Dashboard.pbix`)
Selain kelima view dari PostgreSQL, model data dilengkapi tabel kalender **`Dim_Date`** untuk analisis deret waktu (*time-intelligence*) serta tabel khusus **`_Measures`** yang menampung seluruh perhitungan DAX:

```mermaid
erDiagram
    Dim_Date ||--o{ Fact_Orders : "order_purchase_date"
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
3. **Buka Dashboard Power BI**
   - Buka `Olist_Ecommerce_Dashboard.pbix` menggunakan **Power BI Desktop** untuk menjelajahi kedua halaman dashboard secara langsung.
   - Sesuaikan kredensial koneksi PostgreSQL lokal Anda bila ingin melakukan *refresh* data langsung dari database.

---

## Status Pengembangan

- [x] Audit kualitas data & validasi kunci tabel (`01_data_audit.sql`)
- [x] Eksplorasi dan analisis 5 masalah bisnis utama (`02_business_analysis.sql`)
- [x] Pembuatan 5 *analytical views* & verifikasi *granularity* (`03_create_views.sql`)
- [x] Pemodelan data *star schema* & tabel kalender di Power BI (`Olist_Ecommerce_Dashboard.pbix`)
- [x] Pembuatan 2 halaman visualisasi interaktif & DAX KPI di Power BI (`Executive & Logistics` dan `Customer, Freight & Payments`)
- [x] Penambahan screenshot dashboard bersih & ringkasan insight beserta rekomendasi bisnis

---

## Sumber Dataset

Dataset publik berasal dari Kaggle: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). Seluruh 9 file CSV mentah disertakan dalam folder `Project Olist/` untuk memudahkan reproduksi lokal.
