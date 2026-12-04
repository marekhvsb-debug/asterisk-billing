CREATE TABLE IF NOT EXISTS charges (
  cdr_id BIGINT PRIMARY KEY,
  account VARCHAR(20) NOT NULL,
  prefix VARCHAR(20),
  destination VARCHAR(60),
  billsec INT,
  cost DECIMAL(10,4),
  applied TINYINT NOT NULL DEFAULT 0,
  charged_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

START TRANSACTION;

INSERT INTO charges (cdr_id, account, prefix, destination, billsec, cost, applied)
SELECT c.id, c.src, r.prefix, r.destination, c.billsec,
       ROUND(IF(c.billsec <= r.first_s, r.first_s,
                r.first_s + CEIL((c.billsec - r.first_s) / r.increment_s) * r.increment_s) / 60 * r.price_per_min, 4),
       IF(l.uniqueid IS NULL, 0, 1)
FROM cdr c
JOIN rates r ON r.prefix = (
    SELECT prefix FROM rates
    WHERE c.dst LIKE CONCAT(prefix, '%')
    ORDER BY LENGTH(prefix) DESC LIMIT 1)
LEFT JOIN prepaid_ledger l ON l.uniqueid = c.uniqueid
WHERE c.disposition = 'ANSWERED' AND c.billsec > 0
  AND c.id NOT IN (SELECT cdr_id FROM charges);

UPDATE accounts a
JOIN (SELECT account, SUM(cost) AS total FROM charges WHERE applied = 0 GROUP BY account) x
  ON x.account = a.extension
SET a.balance = a.balance - x.total
WHERE a.model = 'prepaid';

UPDATE charges SET applied = 1 WHERE applied = 0;

COMMIT;
