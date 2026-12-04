CREATE TABLE IF NOT EXISTS prepaid_topups (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  account VARCHAR(20) NOT NULL,
  amount DECIMAL(10,4) NOT NULL,
  balance_after DECIMAL(10,4),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

DROP PROCEDURE IF EXISTS prepaid_topup;
DELIMITER //
CREATE PROCEDURE prepaid_topup(IN p_acc VARCHAR(20), IN p_amount DECIMAL(10,4))
BEGIN
  DECLARE v_bal DECIMAL(10,4);
  IF p_amount > 0 THEN
    START TRANSACTION;
    UPDATE accounts SET balance = balance + p_amount WHERE extension = p_acc AND model = 'prepaid';
    SELECT balance INTO v_bal FROM accounts WHERE extension = p_acc;
    INSERT INTO prepaid_topups (account, amount, balance_after) VALUES (p_acc, p_amount, v_bal);
    COMMIT;
  END IF;
END//
DELIMITER ;

CREATE OR REPLACE VIEW prepaid_statement AS
SELECT created_at AS cas, account AS klapka, 'dobiti' AS typ, amount AS castka, balance_after AS zustatek_po FROM prepaid_topups
UNION ALL
SELECT created_at, account, CONCAT('hovor ', dst), -cost, balance_after FROM prepaid_ledger;
