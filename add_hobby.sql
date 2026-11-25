USE hobbies_nm_db;

DELIMITER //
CREATE OR REPLACE FUNCTION f_get_hobby_id(
    p_hobby_name VARCHAR(128)
) RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_hobby_id INT DEFAULT NULL;

    SELECT hobby_id INTO v_hobby_id
    FROM hobbies
    WHERE hobby_name = p_hobby_name
    LIMIT 1;

    RETURN v_hobby_id;
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_add_hobby_to_user(
    IN p_user_id INT,
    IN p_hobby_name VARCHAR(128)
)
BEGIN
    DECLARE v_hobby_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        
        IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'ERROR: El usuario indicado no existe';
        END IF;

        
        SET v_hobby_id = f_get_hobby_id(p_hobby_name);

        IF v_hobby_id IS NULL THEN
            INSERT INTO hobbies (hobby_name) VALUES (p_hobby_name);
            SET v_hobby_id = LAST_INSERT_ID();
        END IF;

        IF EXISTS (SELECT 1 FROM users_hobbies WHERE user_id = p_user_id AND hobby_id = v_hobby_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN03: El usuario ya tiene asignada esa afición';
        END IF;

        INSERT INTO users_hobbies (user_id, hobby_id) VALUES (p_user_id, v_hobby_id);

    COMMIT;
END //
DELIMITER ;
