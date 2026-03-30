CREATE DATABASE Customers_transactions;
UPDATE customer SET Gender = NULL WHERE Gender = '';
UPDATE customer SET Age = NULL WHERE Age = '';
Alter TABLE customer modify Age INT NULL;

SELECT * FROM customer;

CREATE TABLE transactions 
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));

select * from transactions;
WITH monthly AS (
    SELECT
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS ym
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY ID_client, DATE_FORMAT(date_new, '%Y-%m')
),
good_clients AS (
    SELECT ID_client
    FROM monthly
    GROUP BY ID_client
    HAVING COUNT(*) = 12
)
SELECT
    t.ID_client,
    ROUND(AVG(t.Sum_payment), 2) AS avg_check,
    ROUND(SUM(t.Sum_payment)/12, 2) AS avg_month_sum,
    COUNT(DISTINCT t.Id_check) AS total_operations
FROM transactions t
JOIN good_clients g ON t.ID_client = g.ID_client
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY t.ID_client;

SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    ROUND(AVG(Sum_payment), 2) AS avg_check,
    ROUND(COUNT(DISTINCT Id_check)/COUNT(DISTINCT ID_client), 2) AS avg_operations,
    COUNT(DISTINCT ID_client) AS clients_cnt,
    ROUND(COUNT(DISTINCT Id_check)*100.0 /
        (SELECT COUNT(DISTINCT Id_check) FROM transactions 
         WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'), 2) AS ops_share,
    ROUND(SUM(Sum_payment)*100.0 /
        (SELECT SUM(Sum_payment) FROM transactions 
         WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'), 2) AS sum_share
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY month;


-- долю от общего количества операций за год и долю в месяц от общей суммы операций
WITH base AS (
    SELECT
        DATE_FORMAT(date_new, '%Y-%m-01') AS month_start,
        Id_check,
        ID_client,
        Sum_payment
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
),
checks AS (
    SELECT
        month_start,
        Id_check,
        ID_client,
        SUM(Sum_payment) AS check_sum
    FROM base
    GROUP BY month_start, Id_check, ID_client
),
monthly AS (
    SELECT
        month_start,
        COUNT(*) AS operations_cnt,
        SUM(check_sum) AS month_sum
    FROM checks
    GROUP BY month_start
)
SELECT
    month_start,
    operations_cnt,
    ROUND(operations_cnt * 100.0 / SUM(operations_cnt) OVER (), 2) AS operations_share_year_pct,
    ROUND(month_sum, 2) AS month_sum,
    ROUND(month_sum * 100.0 / SUM(month_sum) OVER (), 2) AS month_sum_share_year_pct
FROM monthly
ORDER BY month_start;

-- вывести % соотношение M/F/NA в каждом месяце с их долей затрат

SELECT
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    COALESCE(c.Gender, 'NA') AS Gender,
    COUNT(DISTINCT t.ID_client) AS clients_cnt,
    ROUND(SUM(t.Sum_payment), 2) AS total_sum
FROM transactions t
LEFT JOIN customer c 
    ON t.ID_client = c.Id_client
WHERE t.date_new >= '2015-06-01'
  AND t.date_new < '2016-06-01'
GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'), COALESCE(c.Gender, 'NA')
ORDER BY month, Gender;

-- 3 возрастные группы клиентов с шагом 10 лет
SELECT
    CASE
        WHEN c.Age IS NULL THEN 'NA'
        WHEN c.Age < 10 THEN '0-9'
        ELSE CONCAT(FLOOR(c.Age/10)*10, '-', FLOOR(c.Age/10)*10 + 9)
    END AS age_group,
    COUNT(DISTINCT t.Id_check) AS operations_cnt,
    ROUND(SUM(t.Sum_payment), 2) AS total_sum
FROM transactions t
LEFT JOIN customer c ON t.ID_client = c.Id_client
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY age_group
ORDER BY age_group;

-- 3 поквартально - средние показатели и %
SELECT
    CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter_,
    CASE
        WHEN c.Age IS NULL THEN 'NA'
        WHEN c.Age < 10 THEN '0-9'
        ELSE CONCAT(FLOOR(c.Age/10)*10, '-', FLOOR(c.Age/10)*10 + 9)
    END AS age_group,
    COUNT(DISTINCT t.Id_check) AS operations_cnt,
    ROUND(SUM(t.Sum_payment), 2) AS total_sum,
    ROUND(AVG(t.Sum_payment), 2) AS avg_check
FROM transactions t
LEFT JOIN customer c ON t.ID_client = c.Id_client
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY quarter_, age_group
ORDER BY quarter_, age_group;

  

