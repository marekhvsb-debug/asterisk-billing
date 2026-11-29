#!/bin/bash
echo "== ucty a zustatky (pred) =="
sudo mysql -t asterisk_billing -e "SELECT extension, model, balance FROM accounts;"
echo "== zauctovani hovoru =="
cat ~/asterisk-billing/sql/billing_run.sql | sudo mysql asterisk_billing
sudo mysql -t asterisk_billing -e "SELECT cdr_id, account, destination, billsec, cost FROM charges ORDER BY cdr_id DESC LIMIT 5;"
echo "== ucty a zustatky (po) =="
sudo mysql -t asterisk_billing -e "SELECT extension, model, balance FROM accounts;"
