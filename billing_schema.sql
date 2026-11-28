CREATE TABLE IF NOT EXISTS accounts (
  id INT AUTO_INCREMENT PRIMARY KEY,
  extension VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(80) NOT NULL DEFAULT '',
  model ENUM('prepaid','postpaid') NOT NULL DEFAULT 'postpaid',
  balance DECIMAL(10,4) NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS rates (
  prefix VARCHAR(20) PRIMARY KEY,
  destination VARCHAR(60) NOT NULL,
  price_per_min DECIMAL(8,4) NOT NULL,
  increment_s INT NOT NULL DEFAULT 1
);

INSERT IGNORE INTO accounts (extension, name, model, balance) VALUES
  ('1001', 'Ucet 1001', 'prepaid', 100.00),
  ('1002', 'Ucet 1002', 'postpaid', 0);

INSERT IGNORE INTO rates (prefix, destination, price_per_min, increment_s) VALUES
  ('100',   'Interni hovory',   0.00, 1),
  ('00420', 'Ceska republika',  1.50, 1),
  ('0049',  'Nemecko',          2.00, 1),
  ('001',   'USA',              2.50, 1),
  ('00',    'Ostatni zahranici', 5.00, 1);
