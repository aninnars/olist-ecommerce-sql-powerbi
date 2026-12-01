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
