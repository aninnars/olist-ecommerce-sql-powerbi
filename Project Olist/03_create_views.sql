-- 1. VIEW FAKTA PUSAT: vw_orders (1 baris = 1 order_id)
CREATE OR REPLACE VIEW vw_orders AS
WITH review_per_order AS (
    SELECT
        order_id,
        ROUND(AVG(review_score), 2) AS avg_review_score,
        COUNT(*) AS jumlah_review
    FROM olist_order_reviews_dataset
    GROUP BY order_id
),
pembayaran_per_order AS (
    SELECT
        order_id,
        ROUND(SUM(payment_value), 2) AS total_pembayaran
    FROM olist_order_payments_dataset
    GROUP BY order_id
),
validasi_tanggal AS (
    SELECT
        o.*,
        (
            o.order_status = 'delivered'
            AND o.order_purchase_timestamp IS NOT NULL
            AND o.order_approved_at IS NOT NULL
            AND o.order_delivered_carrier_date IS NOT NULL
            AND o.order_delivered_customer_date IS NOT NULL
            AND o.order_estimated_delivery_date IS NOT NULL
            AND o.order_approved_at >= o.order_purchase_timestamp
            AND o.order_delivered_carrier_date >= o.order_approved_at
            AND o.order_delivered_customer_date >= o.order_delivered_carrier_date
        ) AS is_durasi_valid
    FROM olist_orders_dataset AS o
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    o.order_status,
    CASE
        WHEN o.order_status = 'delivered' THEN 'Berhasil Terkirim'
        WHEN o.order_status IN ('canceled', 'unavailable') THEN 'Gagal / Dibatalkan'
        ELSE 'Masih Dalam Proses'
    END AS kategori_status,
    o.order_purchase_timestamp,
    o.order_purchase_timestamp::date AS order_purchase_date,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL
         AND o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
        THEN 'Terlambat'
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL
        THEN 'Tepat Waktu'
        ELSE NULL
    END AS ketepatan_kirim,
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL
        THEN (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date)
        ELSE NULL
    END AS selisih_hari_estimasi,
    CASE
        WHEN o.is_durasi_valid
        THEN ROUND((EXTRACT(EPOCH FROM (o.order_delivered_carrier_date - o.order_approved_at)) / 86400.0)::numeric, 2)
        ELSE NULL
    END AS hari_proses_penjual,
    CASE
        WHEN o.is_durasi_valid
        THEN ROUND((EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_delivered_carrier_date)) / 86400.0)::numeric, 2)
        ELSE NULL
    END AS hari_kirim_kurir,
    CASE
        WHEN o.is_durasi_valid
        THEN ROUND((EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0)::numeric, 2)
        ELSE NULL
    END AS total_hari_sampai,
    r.avg_review_score,
    COALESCE(r.jumlah_review, 0) AS jumlah_review,
    COALESCE(p.total_pembayaran, 0) AS total_pembayaran
FROM validasi_tanggal AS o
LEFT JOIN olist_customers_dataset AS c
    ON o.customer_id = c.customer_id
LEFT JOIN review_per_order AS r
    ON o.order_id = r.order_id
LEFT JOIN pembayaran_per_order AS p
    ON o.order_id = p.order_id;

-- 2. VIEW FAKTA DETAIL BARANG: vw_order_items (1 baris = 1 item dalam order)
CREATE OR REPLACE VIEW vw_order_items AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.shipping_limit_date,
    oi.price,
    oi.freight_value,
    (oi.price + oi.freight_value) AS total_item_value
FROM olist_order_items_dataset AS oi;


-- 3. VIEW FAKTA PEMBAYARAN: vw_payments (1 baris = 1 baris pembayaran dalam order)
CREATE OR REPLACE VIEW vw_payments AS
SELECT
    p.order_id,
    p.payment_sequential,
    p.payment_type,
    CASE
        WHEN p.payment_type = 'credit_card' THEN 'Credit Card'
        WHEN p.payment_type = 'boleto' THEN 'Boleto'
        WHEN p.payment_type = 'voucher' THEN 'Voucher'
        WHEN p.payment_type = 'debit_card' THEN 'Debit Card'
        ELSE INITCAP(REPLACE(p.payment_type, '_', ' '))
    END AS metode_bayar_label,
    p.payment_installments,
    CASE
        WHEN p.payment_type <> 'credit_card' THEN 'Non-Cicilan (Bukan Kartu Kredit)'
        WHEN p.payment_installments = 1 THEN '1x (Bayar Lunas)'
        WHEN p.payment_installments BETWEEN 2 AND 3 THEN '2-3x Cicilan'
        WHEN p.payment_installments BETWEEN 4 AND 6 THEN '4-6x Cicilan'
        WHEN p.payment_installments BETWEEN 7 AND 10 THEN '7-10x Cicilan'
        WHEN p.payment_installments > 10 THEN '>10x Cicilan'
        ELSE 'Tidak Valid (0x)'
    END AS kelompok_cicilan,
    CASE
        WHEN p.payment_type <> 'credit_card' THEN 0
        WHEN p.payment_installments = 1 THEN 1
        WHEN p.payment_installments BETWEEN 2 AND 3 THEN 2
        WHEN p.payment_installments BETWEEN 4 AND 6 THEN 3
        WHEN p.payment_installments BETWEEN 7 AND 10 THEN 4
        WHEN p.payment_installments > 10 THEN 5
        ELSE 99
    END AS urutan_cicilan,
    p.payment_value
FROM olist_order_payments_dataset AS p
WHERE p.payment_type <> 'not_defined';


-- 4. VIEW DIMENSI PRODUK: vw_products (1 baris = 1 product_id)
CREATE OR REPLACE VIEW vw_products AS
SELECT
    p.product_id,
    COALESCE(
        t.product_category_name_english,
        p.product_category_name,
        'uncategorized'
    ) AS kategori_kode,
    INITCAP(
        REPLACE(
            COALESCE(
                t.product_category_name_english,
                p.product_category_name,
                'uncategorized'
            ),
            '_',
            ' '
        )
    ) AS kategori_produk,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,
    (p.product_length_cm * p.product_height_cm * p.product_width_cm) AS volume_cm3,
    p.product_photos_qty
FROM olist_products_dataset AS p
LEFT JOIN product_category_name_translation AS t
    ON p.product_category_name = t.product_category_name;


-- 5. VIEW DIMENSI PEMBELI: vw_customers (1 baris = 1 pembeli asli / customer_unique_id)
CREATE OR REPLACE VIEW vw_customers AS
WITH profil_terakhir AS (
    SELECT DISTINCT ON (c.customer_unique_id)
        c.customer_unique_id,
        c.customer_zip_code_prefix,
        INITCAP(c.customer_city) AS customer_city,
        UPPER(c.customer_state) AS customer_state
    FROM olist_customers_dataset AS c
    INNER JOIN olist_orders_dataset AS o
        ON c.customer_id = o.customer_id
    ORDER BY c.customer_unique_id, o.order_purchase_timestamp DESC, o.order_id DESC
),
ringkasan_order AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_semua_order,
        COUNT(DISTINCT CASE WHEN o.order_status = 'delivered' THEN o.order_id END) AS total_order_terkirim
    FROM olist_customers_dataset AS c
    INNER JOIN olist_orders_dataset AS o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    p.customer_unique_id,
    p.customer_zip_code_prefix,
    p.customer_city,
    p.customer_state,
    r.total_semua_order,
    r.total_order_terkirim,
    CASE
        WHEN r.total_order_terkirim = 0 THEN 'Belum Ada Order Terkirim'
        WHEN r.total_order_terkirim = 1 THEN '1x Beli (One-Time)'
        ELSE 'Lebih dari 1x (Repeat Buyer)'
    END AS segmen_pembeli
FROM profil_terakhir AS p
INNER JOIN ringkasan_order AS r
    ON p.customer_unique_id = r.customer_unique_id;


-- Verifikasi: Cek jumlah baris & keunikan kunci di kelima VIEW
SELECT 'vw_orders' AS nama_view, COUNT(*) AS jumlah_baris, COUNT(DISTINCT order_id) AS kunci_unik FROM vw_orders
UNION ALL
SELECT 'vw_order_items', COUNT(*), COUNT(DISTINCT order_id || '-' || order_item_id::text) FROM vw_order_items
UNION ALL
SELECT 'vw_payments', COUNT(*), COUNT(DISTINCT order_id || '-' || payment_sequential::text) FROM vw_payments
UNION ALL
SELECT 'vw_products', COUNT(*), COUNT(DISTINCT product_id) FROM vw_products
UNION ALL
SELECT 'vw_customers', COUNT(*), COUNT(DISTINCT customer_unique_id) FROM vw_customers;