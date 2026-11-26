USE hobbies_nm_db;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS practicas;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE practicas (
    practica_id INT AUTO_INCREMENT,
    user_id INT NOT NULL,
    hobby_id INT NOT NULL,
    nivel ENUM('PRINCIPIANTE', 'INTERMEDIO', 'EXPERTO') NOT NULL,
    horas_semana TINYINT NOT NULL,
    PRIMARY KEY (practica_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (hobby_id) REFERENCES hobbies(hobby_id) ON DELETE CASCADE,
    CONSTRAINT uq_practicas_rn03 UNIQUE (user_id, hobby_id),
    CONSTRAINT ck_practicas_ra01_horas CHECK (horas_semana BETWEEN 1 AND 20),
    CONSTRAINT ck_practicas_ra02_experto CHECK (nivel != 'EXPERTO' OR horas_semana >= 5)
);

DELIMITER //
CREATE OR REPLACE TRIGGER tg_practicas_ra03_ra04_bi
BEFORE INSERT ON practicas
FOR EACH ROW
BEGIN
    DECLARE v_total_horas INT DEFAULT 0;
    DECLARE v_expertos INT DEFAULT 0;

    SELECT IFNULL(SUM(horas_semana), 0) INTO v_total_horas
    FROM practicas
    WHERE user_id = NEW.user_id;

    IF (v_total_horas + NEW.horas_semana) > 30 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RA03: Un usuario no dedica mas de 30 horas a la semana';
    END IF;

    IF NEW.nivel = 'EXPERTO' THEN
        SELECT COUNT(*) INTO v_expertos
        FROM practicas
        WHERE user_id = NEW.user_id AND nivel = 'EXPERTO';

        IF v_expertos >= 2 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RA04: Un usuario no es EXPERTO en mas de dos aficiones';
        END IF;
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE TRIGGER tg_practicas_ra03_ra04_bu
BEFORE UPDATE ON practicas
FOR EACH ROW
BEGIN
    DECLARE v_total_horas INT DEFAULT 0;
    DECLARE v_expertos INT DEFAULT 0;

    SELECT IFNULL(SUM(horas_semana), 0) INTO v_total_horas
    FROM practicas
    WHERE user_id = NEW.user_id AND practica_id != OLD.practica_id;

    IF (v_total_horas + NEW.horas_semana) > 30 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RA03: Un usuario no dedica mas de 30 horas a la semana';
    END IF;

    IF NEW.nivel = 'EXPERTO' THEN
        SELECT COUNT(*) INTO v_expertos
        FROM practicas
        WHERE user_id = NEW.user_id AND nivel = 'EXPERTO' AND practica_id != OLD.practica_id;

        IF v_expertos >= 2 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RA04: Un usuario no es EXPERTO en mas de dos aficiones';
        END IF;
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_populate_practicas()
BEGIN
    DELETE FROM practicas;
    ALTER TABLE practicas AUTO_INCREMENT = 1;

    INSERT INTO practicas (user_id, hobby_id, nivel, horas_semana) VALUES
        (1, 3, 'PRINCIPIANTE', 12),
        (1, 4, 'INTERMEDIO', 15),
        (2, 3, 'EXPERTO', 6),
        (2, 1, 'EXPERTO', 5),
        (2, 2, 'INTERMEDIO', 5),
        (4, 4, 'INTERMEDIO', 6),
        (4, 2, 'PRINCIPIANTE', 4),
        (4, 1, 'EXPERTO', 8),
        (5, 3, 'PRINCIPIANTE', 3),
        (6, 2, 'INTERMEDIO', 10),
        (8, 3, 'PRINCIPIANTE', 2),
        (8, 4, 'INTERMEDIO', 4),
        (8, 1, 'PRINCIPIANTE', 2),
        (8, 2, 'EXPERTO', 10),
        (8, 5, 'EXPERTO', 6),
        (9, 3, 'EXPERTO', 8),
        (9, 1, 'PRINCIPIANTE', 3),
        (9, 2, 'INTERMEDIO', 6),
        (10, 4, 'PRINCIPIANTE', 4),
        (11, 5, 'INTERMEDIO', 12);
END //
DELIMITER ;

CALL p_populate_practicas();

DELIMITER //
CREATE OR REPLACE PROCEDURE p_test_ra01_hours()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        CALL p_log_test('RA01', 'RA01: Una practica ocupa entre 1 y 20 horas', 'PASS');

    CALL p_populate_practicas();
    INSERT INTO practicas (user_id, hobby_id, nivel, horas_semana) VALUES (1, 1, 'PRINCIPIANTE', 25);
    CALL p_log_test('RA01', 'ERROR: Se permitieron horas fuera de rango', 'FAIL');
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_test_ra02_expert()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        CALL p_log_test('RA02', 'RA02: Solo se es EXPERTO con al menos 5 horas', 'PASS');

    CALL p_populate_practicas();
    INSERT INTO practicas (user_id, hobby_id, nivel, horas_semana) VALUES (1, 1, 'EXPERTO', 3);
    CALL p_log_test('RA02', 'ERROR: Se permitio EXPERTO con menos de 5 horas', 'FAIL');
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_test_ra03_total_hours()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        CALL p_log_test('RA03', 'RA03: Maximo 30 horas semanales en total', 'PASS');

    CALL p_populate_practicas();
    INSERT INTO practicas (user_id, hobby_id, nivel, horas_semana) VALUES (1, 1, 'INTERMEDIO', 5);
    CALL p_log_test('RA03', 'ERROR: Se permitio superar 30 horas en total', 'FAIL');
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_test_ra04_two_experts()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        CALL p_log_test('RA04', 'RA04: Maximo dos aficiones como EXPERTO', 'PASS');

    CALL p_populate_practicas();
    INSERT INTO practicas (user_id, hobby_id, nivel, horas_semana) VALUES (2, 4, 'EXPERTO', 5);
    CALL p_log_test('RA04', 'ERROR: Se permitio mas de dos aficiones como EXPERTO', 'FAIL');
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_run_practicas_tests()
BEGIN
    DELETE FROM test_results;
    CALL p_test_ra01_hours();
    CALL p_test_ra02_expert();
    CALL p_test_ra03_total_hours();
    CALL p_test_ra04_two_experts();
    SELECT * FROM test_results ORDER BY execution_time, test_id;
    SELECT test_status, COUNT(*) AS total FROM test_results GROUP BY test_status;
END //
DELIMITER ;

CALL p_run_practicas_tests();
