CREATE OR REPLACE VIEW invoice_summary AS
SELECT ch.account,
       DATE_FORMAT(c.calldate, '%Y-%m') AS period,
       ch.destination,
       COUNT(*) AS calls,
       SUM(ch.billsec) AS seconds,
       SUM(ch.cost) AS total
FROM charges ch
JOIN cdr c ON c.id = ch.cdr_id
GROUP BY ch.account, period, ch.destination;
