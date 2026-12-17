-- Which vendors supply the most products?
-- Purpose: Identify supplier concentration and potential dependency on individual vendors
SELECT
    v.vendor_ID,
    v.vendor_name,
    COUNT(p.product_ID) AS total_products
FROM dbo.Vendors AS v
LEFT JOIN dbo.Products AS p
    ON v.vendor_ID = p.vendor_ID
GROUP BY
    v.vendor_ID,
    v.vendor_name
ORDER BY total_products DESC;

-- Which product categories have the highest average gross margin?
-- Purpose: Identify product categories with stronger potential profitabiliy based on listed prices and costs
SELECT
    category,
    COUNT(*) AS total_products,
    AVG(unit_cost) AS average_unit_cost,
    AVG(unit_price) AS average_unit_price,

    AVG(
        (unit_price - unit_cost)
        / NULLIF(unit_price, 0) * 100.0
    ) AS average_margin_percentage

FROM dbo.Products
GROUP BY category
ORDER BY average_margin_percentage DESC;

-- Which vendors have the longest standard lead times?
-- Purpose: Identify suppliers whose standard lead times may contribute to replenishment risks
SELECT TOP (5)
    v.vendor_ID,
    v.vendor_name,
    v.standard_lead_time,
    COUNT(p.product_ID) AS total_products
FROM dbo.Vendors AS v
LEFT JOIN dbo.Products AS p
    ON v.vendor_ID = p.vendor_ID
GROUP BY
    v.vendor_ID,
    v.vendor_name,
    v.standard_lead_time
ORDER BY
    v.standard_lead_time DESC,
    total_products DESC;