ALTER TABLE rates ADD COLUMN IF NOT EXISTS first_s INT NOT NULL DEFAULT 1;
INSERT IGNORE INTO rates (prefix, destination, price_per_min, increment_s, first_s)
VALUES ('0043','Rakousko (60+1)',2.0000,1,60);

CREATE TABLE IF NOT EXISTS prepaid_ledger (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  uniqueid VARCHAR(150) NOT NULL UNIQUE,
  account VARCHAR(20) NOT NULL,
  dst VARCHAR(80),
  destination VARCHAR(60),
  billsec INT,
  billed_s INT,
  cost DECIMAL(10,4),
  balance_after DECIMAL(10,4),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

DROP PROCEDURE IF EXISTS prepaid_charge;
DELIMITER //
CREATE PROCEDURE prepaid_charge(IN p_acc VARCHAR(20), IN p_uid VARCHAR(150), IN p_billsec INT, IN p_dst VARCHAR(80))
BEGIN
  DECLARE v_prefix VARCHAR(20);
  DECLARE v_dest VARCHAR(60);
  DECLARE v_price DECIMAL(8,4);
  DECLARE v_first INT;
  DECLARE v_inc INT;
  DECLARE v_billed INT;
  DECLARE v_cost DECIMAL(10,4);
  DECLARE v_bal DECIMAL(10,4);
  IF p_billsec > 0 AND NOT EXISTS (SELECT 1 FROM prepaid_ledger WHERE uniqueid = p_uid) THEN
    SELECT prefix, destination, price_per_min, first_s, increment_s
      INTO v_prefix, v_dest, v_price, v_first, v_inc
      FROM rates WHERE p_dst LIKE CONCAT(prefix,'%')
      ORDER BY LENGTH(prefix) DESC LIMIT 1;
    IF v_prefix IS NOT NULL THEN
      SET v_billed = IF(p_billsec <= v_first, v_first, v_first + CEIL((p_billsec - v_first) / v_inc) * v_inc);
      SET v_cost = ROUND(v_billed / 60 * v_price, 4);
      START TRANSACTION;
      UPDATE accounts SET balance = balance - v_cost WHERE extension = p_acc AND model = 'prepaid';
      SELECT balance INTO v_bal FROM accounts WHERE extension = p_acc;
      INSERT INTO prepaid_ledger (uniqueid, account, dst, destination, billsec, billed_s, cost, balance_after)
        VALUES (p_uid, p_acc, p_dst, v_dest, p_billsec, v_billed, v_cost, v_bal);
      COMMIT;
    END IF;
  END IF;
END//
DELIMITER ;

CREATE OR REPLACE VIEW prepaid_report AS
SELECT account AS klapka, created_at AS cas, dst AS cislo, destination AS destinace,
       billsec AS sekund_hovoru, billed_s AS sekund_uctovano, cost AS cena, balance_after AS zustatek_po
FROM prepaid_ledger ORDER BY id;
