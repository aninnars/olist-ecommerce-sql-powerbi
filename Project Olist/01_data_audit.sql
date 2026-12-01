---1 Cek Sebaran Status Pesanan ---
SELECT
    order_status,
    COUNT(*) AS jumlah_order,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM olist_orders_dataset), 2) AS persentase
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY jumlah_order DESC;

---2 Cek Data Kosong (NULL) pada Kolom Tanggal Penting----
SELECT
    order_status,
    COUNT(*) AS total_baris,
    SUM(CASE WHEN order_approved_at IS NULL THEN 1 ELSE 0 END) AS kosong_approved,
    SUM(CASE WHEN order_delivered_carrier_date IS NULL THEN 1 ELSE 0 END) AS kosong_kurir,
    SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS kosong_sampai
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY total_baris DESC;

-- 3A. Cek apakah order_id di tabel orders benar-benar unik (1 baris = 1 order)
SELECT
    COUNT(*) AS total_baris,
    COUNT(DISTINCT order_id) AS order_unik
FROM olist_orders_dataset;

-- 3B. Cek perbedaan customer_id vs customer_unique_id (PENTING untuk analisis retensi!)
SELECT
    COUNT(*) AS total_baris,
    COUNT(DISTINCT customer_id) AS customer_id_unik,
    COUNT(DISTINCT customer_unique_id) AS pembeli_asli_unik
FROM olist_customers_dataset;

-- 3C. Cek apakah 1 order bisa punya lebih dari 1 review
SELECT
    COUNT(*) AS total_baris_review,
    COUNT(DISTINCT review_id) AS review_id_unik,
    COUNT(DISTINCT order_id) AS order_yang_direview
FROM olist_order_reviews_dataset;

---4 Cek Produk yang Belum Punya Kategori / Terjemahan Bahasa Inggris (LEFT JOIN)
SELECT
    p.product_category_name AS kategori_portugis,
    t.product_category_name_english AS kategori_inggris,
    COUNT(*) AS jumlah_produk
FROM olist_products_dataset AS p
LEFT JOIN product_category_name_translation AS t
    ON p.product_category_name = t.product_category_name
WHERE t.product_category_name_english IS NULL
GROUP BY p.product_category_name, t.product_category_name_english
ORDER BY jumlah_produk DESC;
