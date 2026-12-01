----- Bagian A Menjawab Masalah 1 sampai 3 -----
--- Masalah 1: Logistik — "Seberapa Sering Paket Telat & Sejauh Apa Pengaruhnya ke Rating?"
WITH review_per_order AS (
    SELECT
        order_id,
        AVG(review_score) AS avg_review_score
    FROM olist_order_reviews_dataset
    GROUP BY order_id
),
status_pengiriman AS (
    SELECT
        o.order_id,
        CASE
            WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
            THEN 'Terlambat'
            ELSE 'Tepat Waktu'
        END AS ketepatan_kirim,
        (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS selisih_hari,
        r.avg_review_score
    FROM olist_orders_dataset AS o
    LEFT JOIN review_per_order AS r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
SELECT
    ketepatan_kirim,
    COUNT(*) AS jumlah_order,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS persentase_order,
    ROUND(AVG(selisih_hari), 1) AS rata_selisih_hari,
    ROUND(AVG(avg_review_score), 2) AS rata_rating
FROM status_pengiriman
GROUP BY ketepatan_kirim;


-- Masalah 2: Retensi Pembeli — "Berapa Persen Pembeli yang Benar-Benar Belanja Ulang?"
WITH order_per_pembeli AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_transaksi
    FROM olist_orders_dataset AS o
    INNER JOIN olist_customers_dataset AS c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    CASE
        WHEN total_transaksi = 1 THEN '1x Beli (One-Time)'
        ELSE 'Lebih dari 1x (Repeat Buyer)'
    END AS segmen_pembeli,
    COUNT(*) AS jumlah_pembeli,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS persentase
FROM order_per_pembeli
GROUP BY segmen_pembeli;

-- Masalah 3: Ongkir vs Harga Barang — "Kategori Apa yang Ongkirnya Paling Membebani Harga Produk?"
SELECT
    COALESCE(
        t.product_category_name_english,
        p.product_category_name,
        'Uncategorized'
    ) AS kategori_produk,
    COUNT(*) AS jumlah_item_terjual,
    ROUND(AVG(oi.price), 2) AS rata_harga_barang,
    ROUND(AVG(oi.freight_value), 2) AS rata_ongkir,
    ROUND(SUM(oi.freight_value) * 100.0 / NULLIF(SUM(oi.price), 0), 2) AS rasio_ongkir_persen
FROM olist_order_items_dataset AS oi
INNER JOIN olist_orders_dataset AS o
    ON oi.order_id = o.order_id
INNER JOIN olist_products_dataset AS p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation AS t
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY kategori_produk
HAVING COUNT(*) >= 100
ORDER BY rasio_ongkir_persen DESC
LIMIT 10;

-- BAGIAN B --
-- Masalah 4A: Tingkat Pembatalan & Potensi Omzet yang Hilang 
----- Bagian B: Menjawab Masalah 4 & 5 -----

-- Masalah 4A: Ringkasan Status Order & Potensi Omzet Hilang
WITH pembayaran_per_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_bayar
    FROM olist_order_payments_dataset
    GROUP BY order_id
)
SELECT
    CASE
        WHEN o.order_status = 'delivered' THEN 'Berhasil Terkirim'
        WHEN o.order_status IN ('canceled', 'unavailable') THEN 'Gagal / Dibatalkan'
        ELSE 'Masih Dalam Proses'
    END AS kategori_status,
    COUNT(*) AS jumlah_order,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS persentase_order,
    ROUND(COALESCE(SUM(p.total_bayar), 0), 2) AS total_nilai_transaksi
FROM olist_orders_dataset AS o
LEFT JOIN pembayaran_per_order AS p
    ON o.order_id = p.order_id
GROUP BY kategori_status
ORDER BY jumlah_order DESC;

-- Masalah 4B: Bottleneck Proses — Macetnya di Penjual atau di Kurir?
-- Masalah 4B: Perbandingan Durasi Proses Penjual vs Kurir (Tepat Waktu vs Terlambat)
WITH durasi_proses AS (
    SELECT
        order_id,
        CASE
            WHEN order_delivered_customer_date::date > order_estimated_delivery_date::date
            THEN 'Terlambat'
            ELSE 'Tepat Waktu'
        END AS ketepatan_kirim,
        EXTRACT(EPOCH FROM (order_delivered_carrier_date - order_approved_at)) / 86400.0 AS hari_proses_penjual,
        EXTRACT(EPOCH FROM (order_delivered_customer_date - order_delivered_carrier_date)) / 86400.0 AS hari_kirim_kurir,
        EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0 AS total_hari_sampai
    FROM olist_orders_dataset
    WHERE order_status = 'delivered'
      AND order_approved_at IS NOT NULL
      AND order_delivered_carrier_date IS NOT NULL
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
      AND order_approved_at >= order_purchase_timestamp
      AND order_delivered_carrier_date >= order_approved_at
      AND order_delivered_customer_date >= order_delivered_carrier_date
)
SELECT
    ketepatan_kirim,
    COUNT(*) AS jumlah_order,
    ROUND(AVG(hari_proses_penjual)::numeric, 2) AS rata_hari_penjual,
    ROUND(AVG(hari_kirim_kurir)::numeric, 2) AS rata_hari_kurir,
    ROUND(AVG(total_hari_sampai)::numeric, 2) AS rata_total_hari
FROM durasi_proses
GROUP BY ketepatan_kirim;

-- Masalah 5A: Metode Pembayaran yang Paling Mendominasi
-- Masalah 5A: Dominasi Metode Pembayaran (Order Berhasil Terkirim)
SELECT
    p.payment_type AS metode_bayar,
    COUNT(DISTINCT p.order_id) AS jumlah_order,
    ROUND(SUM(p.payment_value), 2) AS total_nilai_bayar,
    ROUND(SUM(p.payment_value) * 100.0 / SUM(SUM(p.payment_value)) OVER(), 2) AS persentase_nilai,
    ROUND(AVG(p.payment_value), 2) AS rata_per_pembayaran
FROM olist_order_payments_dataset AS p
INNER JOIN olist_orders_dataset AS o
    ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY total_nilai_bayar DESC;

-- Masalah 5B: Pengaruh Cicilan terhadap Rata-Rata Nilai Belanja
-- Masalah 5B: Pola Cicilan Kartu Kredit vs Rata-Rata Nilai Belanja
SELECT
    CASE
        WHEN p.payment_installments = 1 THEN '1x (Bayar Lunas)'
        WHEN p.payment_installments BETWEEN 2 AND 3 THEN '2-3x Cicilan'
        WHEN p.payment_installments BETWEEN 4 AND 6 THEN '4-6x Cicilan'
        WHEN p.payment_installments BETWEEN 7 AND 10 THEN '7-10x Cicilan'
        ELSE '>10x Cicilan'
    END AS kelompok_cicilan,
    COUNT(*) AS jumlah_transaksi,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS persentase_transaksi,
    ROUND(AVG(p.payment_value), 2) AS rata_nilai_bayar,
    ROUND(SUM(p.payment_value), 2) AS total_nilai_bayar
FROM olist_order_payments_dataset AS p
INNER JOIN olist_orders_dataset AS o
    ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND p.payment_type = 'credit_card'
  AND p.payment_installments >= 1
GROUP BY kelompok_cicilan
ORDER BY MIN(p.payment_installments);