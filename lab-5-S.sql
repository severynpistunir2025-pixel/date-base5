USE sixt_rentals;

-- Очищення об'єктів при повторному запуску
DROP TABLE IF EXISTS car_reviews;
DROP TABLE IF EXISTS car_rates_audit;
DROP PROCEDURE IF EXISTS AddCarBrand;
DROP PROCEDURE IF EXISTS AddCarModelByNames;
DROP PROCEDURE IF EXISTS GenerateTestBrands;
DROP FUNCTION IF EXISTS GetMaxDailyRate;
DROP PROCEDURE IF EXISTS ShowMaxDailyRate;
DROP PROCEDURE IF EXISTS SplitCarsRandomly;
DROP TRIGGER IF EXISTS trg_prevent_location_delete;
DROP TRIGGER IF EXISTS trg_log_rate_update;
DROP TRIGGER IF EXISTS trg_check_location_city;

-- =========================================================================
-- 1. Додаткова таблиця (зв'язок 1:M з cars) + цілісність через ТРИГЕРИ
-- =========================================================================
CREATE TABLE car_reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    car_id INT NOT NULL, -- Фізичний FOREIGN KEY спеціально відсутній
    rating INT NOT NULL,
    comment VARCHAR(255)
) ENGINE = INNODB;

DELIMITER //

CREATE TRIGGER trg_chk_car_id_insert
BEFORE INSERT ON car_reviews
FOR EACH ROW
BEGIN
    DECLARE car_exists INT;
    SELECT COUNT(*) INTO car_exists FROM cars WHERE id = NEW.car_id;
    IF car_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Помилка: Автомобіля з таким car_id не існує!';
    END IF;
END //

CREATE TRIGGER trg_chk_car_id_update
BEFORE UPDATE ON car_reviews
FOR EACH ROW
BEGIN
    DECLARE car_exists INT;
    SELECT COUNT(*) INTO car_exists FROM cars WHERE id = NEW.car_id;
    IF car_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Помилка: Автомобіля з таким car_id не існує!';
    END IF;
END //

-- =========================================================================
-- 2. Збережені процедури
-- =========================================================================

-- 2.1 Параметризована вставка нових значень у таблицю car_brands
CREATE PROCEDURE AddCarBrand(IN p_brand_name VARCHAR(50))
BEGIN
    INSERT INTO car_brands (brand_name) VALUES (p_brand_name);
END //

-- 2.2 Реалізація зв'язку M:M (car_brands <-> car_classes через стикувальну car_models)
-- Вставка за реально існуючими назвами бренду та класу
CREATE PROCEDURE AddCarModelByNames(
    IN p_brand_name VARCHAR(50),
    IN p_class_name VARCHAR(50),
    IN p_model_name VARCHAR(100),
    IN p_year YEAR
)
BEGIN
    DECLARE v_brand_id INT;
    DECLARE v_class_id INT;

    SELECT id INTO v_brand_id FROM car_brands WHERE brand_name = p_brand_name LIMIT 1;
    SELECT id INTO v_class_id FROM car_classes WHERE class_name = p_class_name LIMIT 1;

    IF v_brand_id IS NOT NULL AND v_class_id IS NOT NULL THEN
        INSERT INTO car_models (brand_id, class_id, model_name, manufacture_year)
        VALUES (v_brand_id, v_class_id, p_model_name, p_year);
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Помилка: Вказаний бренд або клас авто не знайдено!';
    END IF;
END //

-- 2.3 Пакетна вставка 10 стрічок у форматі <Noname+№>
CREATE PROCEDURE GenerateTestBrands()
BEGIN
    DECLARE i INT DEFAULT 1;
    WHILE i <= 10 DO
        INSERT INTO car_brands (brand_name) VALUES (CONCAT('Noname', i));
        SET i = i + 1;
    END WHILE;
END //

-- =========================================================================
-- 3. Користувацька функція (MAX тариф) та процедура для її виклику у SELECT
-- =========================================================================
CREATE FUNCTION GetMaxDailyRate() RETURNS DECIMAL(10,2) DETERMINISTIC
BEGIN
    DECLARE max_rate DECIMAL(10,2);
    SELECT MAX(base_daily_rate) INTO max_rate FROM car_classes;
    RETURN IFNULL(max_rate, 0.00);
END //

CREATE PROCEDURE ShowMaxDailyRate()
BEGIN
    SELECT GetMaxDailyRate() AS absolute_max_daily_rate;
END //

-- =========================================================================
-- 4. Процедура з курсором (Динамічне створення 2 таблиць зі штампом часу
-- та випадковий розподіл рядків з батьківської таблиці cars)
-- =========================================================================
CREATE PROCEDURE SplitCarsRandomly()
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_car_id INT;
    DECLARE tbl_1 VARCHAR(100);
    DECLARE tbl_2 VARCHAR(100);

    DECLARE cur CURSOR FOR SELECT id FROM cars;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    SET tbl_1 = CONCAT('cars_A_', DATE_FORMAT(NOW(), '%Y%m%d%H%i%s'));
    SET tbl_2 = CONCAT('cars_B_', DATE_FORMAT(NOW(), '%Y%m%d%H%i%s'));

    SET @sql1 = CONCAT('CREATE TABLE ', tbl_1, ' LIKE cars');
    PREPARE stmt1 FROM @sql1; EXECUTE stmt1; DEALLOCATE PREPARE stmt1;

    SET @sql2 = CONCAT('CREATE TABLE ', tbl_2, ' LIKE cars');
    PREPARE stmt2 FROM @sql2; EXECUTE stmt2; DEALLOCATE PREPARE stmt2;

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_car_id;
        IF done THEN
            LEAVE read_loop;
        END IF;

        IF RAND() > 0.5 THEN
            SET @insert_sql = CONCAT('INSERT INTO ', tbl_1, ' SELECT * FROM cars WHERE id = ', v_car_id);
        ELSE
            SET @insert_sql = CONCAT('INSERT INTO ', tbl_2, ' SELECT * FROM cars WHERE id = ', v_car_id);
        END IF;

        PREPARE insert_stmt FROM @insert_sql;
        EXECUTE insert_stmt;
        DEALLOCATE PREPARE insert_stmt;
    END LOOP;
    CLOSE cur;
END //

-- =========================================================================
-- 5. Три тригери для таблиць поточної БД
-- =========================================================================

-- Тригер 1: Заборонити видалення стрічок з таблиці locations
CREATE TRIGGER trg_prevent_location_delete
BEFORE DELETE ON locations
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Видалення локацій стоянок суворо заборонено!';
END //

-- Тригер 2: Таблиця-журнал для логування змін тарифів (car_classes) зі штампом часу
CREATE TABLE car_rates_audit (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    class_id INT,
    old_rate DECIMAL(10,2),
    new_rate DECIMAL(10,2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE = INNODB //

CREATE TRIGGER trg_log_rate_update
AFTER UPDATE ON car_classes
FOR EACH ROW
BEGIN
    IF OLD.base_daily_rate != NEW.base_daily_rate THEN
        INSERT INTO car_rates_audit (class_id, old_rate, new_rate)
        VALUES (OLD.id, OLD.base_daily_rate, NEW.base_daily_rate);
    END IF;
END //

-- Тригер 3: Допускається ввід лише конкретних міст у таблицю locations
CREATE TRIGGER trg_check_location_city
BEFORE INSERT ON locations
FOR EACH ROW
BEGIN
    IF NEW.city NOT IN ('Kyiv', 'Lviv', 'Odesa', 'Dnipro', 'Kharkiv', 'Ivano-Frankivsk', 'Vinnytsia', 'Uzhhorod') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недопустиме місто! Дозволені лише обласні центри покриття Sixt.';
    END IF;
END //

DELIMITER ;