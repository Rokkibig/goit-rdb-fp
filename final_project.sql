/* =========================================================
   ФІНАЛЬНИЙ ПРОЄКТ — СУБД MySQL (ВИПРАВЛЕНО)
   Тема: Аналіз пандемій та нормалізація даних (3NF)
   ========================================================= */

-- ---------------------------------------------------------
-- КРОК 1: ПІДГОТОВКА (Очищення та створення схеми)
-- ---------------------------------------------------------

-- 1.1. Видаляємо таблиці в ПРАВИЛЬНОМУ порядку (спочатку дочірні)
-- Це виправляє помилку Error Code: 3730
DROP TABLE IF EXISTS infectious_cases_fact;
DROP TABLE IF EXISTS entity_dim;

-- 1.2. Створюємо та використовуємо схему
CREATE SCHEMA IF NOT EXISTS pandemic;
USE pandemic;

-- ПЕРЕВІРКА: Переконайся, що ти вже імпортував дані через Wizard у таблицю infectious_cases
SELECT COUNT(*) AS total_raw_records FROM infectious_cases;


-- ---------------------------------------------------------
-- КРОК 2: НОРМАЛІЗАЦІЯ (Завдання 2)
-- ---------------------------------------------------------

-- 2.1. Створюємо таблицю-довідник для країн
CREATE TABLE entity_dim (
    entity_id INT AUTO_INCREMENT PRIMARY KEY,
    entity_name VARCHAR(255) NOT NULL,
    entity_code VARCHAR(50),
    UNIQUE KEY uq_entity_code (entity_name, entity_code)
);

-- 2.2. Наповнюємо довідник унікальними даними
INSERT INTO entity_dim (entity_name, entity_code)
SELECT DISTINCT Entity, Code 
FROM infectious_cases;

-- 2.3. Створюємо нормалізовану факт-таблицю
CREATE TABLE infectious_cases_fact (
    fact_id INT AUTO_INCREMENT PRIMARY KEY,
    entity_id INT NOT NULL,
    year INT NOT NULL,
    number_rabies VARCHAR(50),
    CONSTRAINT fk_entity FOREIGN KEY (entity_id) REFERENCES entity_dim(entity_id)
);

-- 2.4. Переносимо дані у факт-таблицю через JOIN
INSERT INTO infectious_cases_fact (entity_id, year, number_rabies)
SELECT 
    e.entity_id, 
    ic.Year, 
    ic.Number_rabies
FROM infectious_cases ic
JOIN entity_dim e ON ic.Entity = e.entity_name 
    AND (e.entity_code = ic.Code OR (e.entity_code IS NULL AND ic.Code IS NULL));

-- 2.5. Контрольна перевірка (має бути 7271 рядків)
SELECT COUNT(*) AS total_normalized_records FROM infectious_cases_fact;


-- ---------------------------------------------------------
-- КРОК 3: АНАЛІЗ ДАНИХ (Завдання 3)
-- ---------------------------------------------------------
SELECT 
    entity_id, 
    AVG(CAST(NULLIF(number_rabies, '') AS DECIMAL(18,2))) AS avg_rabies, 
    MIN(CAST(NULLIF(number_rabies, '') AS DECIMAL(18,2))) AS min_rabies, 
    MAX(CAST(NULLIF(number_rabies, '') AS DECIMAL(18,2))) AS max_rabies, 
    SUM(CAST(NULLIF(number_rabies, '') AS DECIMAL(18,2))) AS sum_rabies
FROM 
    infectious_cases_fact
WHERE 
    number_rabies <> '' AND number_rabies IS NOT NULL
GROUP BY 
    entity_id
ORDER BY 
    avg_rabies DESC
LIMIT 10;


-- ---------------------------------------------------------
-- КРОК 4: РОБОТА З ДАТАМИ (Завдання 4)
-- ---------------------------------------------------------
SELECT 
    year,
    STR_TO_DATE(CONCAT(year, '-01-01'), '%Y-%m-%d') AS first_jan_date,
    CURDATE() AS today_date,
    TIMESTAMPDIFF(YEAR, STR_TO_DATE(CONCAT(year, '-01-01'), '%Y-%m-%d'), CURDATE()) AS year_diff
FROM 
    infectious_cases_fact;


-- ---------------------------------------------------------
-- КРОК 5: ВЛАСНА ФУНКЦІЯ (Завдання 5)
-- ---------------------------------------------------------
DROP FUNCTION IF EXISTS GetYearDiff;

DELIMITER //

CREATE FUNCTION GetYearDiff(year_val INT) 
RETURNS INT
DETERMINISTIC
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, STR_TO_DATE(CONCAT(year_val, '-01-01'), '%Y-%m-%d'), CURDATE());
END //

DELIMITER ;

-- Використання функції
SELECT 
    year, 
    GetYearDiff(year) AS calculated_diff
FROM 
    infectious_cases_fact;