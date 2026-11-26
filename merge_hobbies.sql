USE hobbies_nm_db;

DELIMITER //
CREATE OR REPLACE FUNCTION f_hobby_users(
    p_hobby_id INT
) RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*) INTO v_count
    FROM users_hobbies
    WHERE hobby_id = p_hobby_id;

    RETURN v_count;
END //
DELIMITER ;

DELIMITER //
CREATE OR REPLACE PROCEDURE p_merge_hobbies(
    IN p_src_hobby_id INT,
    IN p_dst_hobby_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM hobbies WHERE hobby_id = p_src_hobby_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'ERROR: La aficion de origen no existe';
        END IF;

        IF NOT EXISTS (SELECT 1 FROM hobbies WHERE hobby_id = p_dst_hobby_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'ERROR: La aficion de destino no existe';
        END IF;

        IF p_src_hobby_id = p_dst_hobby_id THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'ERROR: Las aficiones de origen y destino deben ser distintas';
        END IF;

        DELETE uh1
        FROM users_hobbies uh1
        JOIN users_hobbies uh2 ON uh1.user_id = uh2.user_id
        WHERE uh1.hobby_id = p_src_hobby_id
          AND uh2.hobby_id = p_dst_hobby_id;

        UPDATE users_hobbies
        SET hobby_id = p_dst_hobby_id
        WHERE hobby_id = p_src_hobby_id;

        DELETE FROM hobbies
        WHERE hobby_id = p_src_hobby_id;

    COMMIT;
END //
DELIMITER ;
