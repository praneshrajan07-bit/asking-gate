CREATE SEQUENCE mlt_seq START WITH 1143 NOCACHE;
CREATE TABLE mlt_kratiseis (id INT AUTO_INCREMENT PRIMARY KEY, kodikos VARCHAR(20) UNIQUE, onoma VARCHAR(120) NOT NULL, room VARCHAR(20) NOT NULL, afixi DATE NOT NULL, nyxtes INT NOT NULL, paidia INT NOT NULL DEFAULT 0, timi DECIMAL(10,2) NOT NULL, pigi VARCHAR(10), sxolia TEXT) DEFAULT CHARSET=utf8mb4;
CREATE TABLE mlt_eleythera (room VARCHAR(20), minas CHAR(7), kratiseis INT, PRIMARY KEY(room, minas)) DEFAULT CHARSET=utf8mb4;
DELIMITER //
CREATE TRIGGER mlt_kodikos BEFORE INSERT ON mlt_kratiseis FOR EACH ROW
BEGIN IF NEW.kodikos IS NULL THEN SET NEW.kodikos = CONCAT('MLT-', YEAR(NEW.afixi), '-', LPAD(NEXTVAL(mlt_seq), 5, '0')); END IF; END//
CREATE PROCEDURE foros_mina(IN p CHAR(7)) READS SQL DATA
BEGIN SELECT room, SUM(nyxtes) FROM mlt_kratiseis WHERE DATE_FORMAT(afixi, '%Y-%m') = p GROUP BY room ORDER BY room; END//
CREATE EVENT mlt_ananeosi ON SCHEDULE EVERY 10 SECOND DO
  REPLACE INTO mlt_eleythera SELECT room, DATE_FORMAT(afixi, '%Y-%m'), COUNT(*) FROM mlt_kratiseis GROUP BY room, DATE_FORMAT(afixi, '%Y-%m')//
DELIMITER ;
INSERT INTO mlt_kratiseis (onoma, room, afixi, nyxtes, timi, pigi) VALUES ('Γιώργος Παπαδάκης','diklino','2025-11-04',3,180,'web'),('Anneliese Köhler','studio','2025-12-27',4,440,'web'),('Δέσποινα Ρήγα','triklino','2025-12-05',2,142.5,'phone');
