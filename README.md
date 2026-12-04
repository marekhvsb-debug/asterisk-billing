# asterisk-billing

Semestrální projekt z předmětu VoIP I (FEI VŠB-TU Ostrava, ZS 2026/2027), téma 5: Asterisk billing.

Prototyp účtování hovorů nad Asteriskem 20: CDR se zapisují do MariaDB, cena se počítá podle prefixu cílového čísla a účty mohou být předplacené (limit délky hovoru z kreditu a odečet ihned po hovoru) nebo postpaid (vyúčtování za období).

**Web s dokumentací:** https://marekhvsb-debug.github.io/asterisk-billing/
**Demo video:** https://www.youtube.com/watch?v=TfU4O8MkyEg

Autor: Marek Halama, hal0266

## Co projekt dělá

| Model | Chování |
|---|---|
| Sazby podle destinace | cena z účtované doby a sazby podle nejdelšího shodného prefixu z tabulky `rates`; tarif `first_s` + `increment_s` (Rakousko 60+1, ostatní 1+1) |
| Předplacený kredit (účet 1001) | před hovorem se z kreditu spočítá maximální délka (`ODBC_MAXSEC`), hovor se po ní ukončí, když kredit nevystačí ani na minimální úsek, nespojí se (SIP 503); po hovoru se v extenzi `h` kredit ihned odečte (`prepaid_charge`) |
| Postpaid (účet 1002) | bez limitu, hovory se sčítají do faktury podle destinace |

## Prostředí

VirtualBox, Ubuntu Server 24.04, Asterisk 20 (PJSIP), MariaDB 10.11, ODBC, softphony Zoiper (1001) a Linphone (1002).

## Soubory v repozitáři

| Soubor | Obsah |
|---|---|
| `pjsip.conf`, `extensions.conf`, `modules.conf` | konfigurace Asterisku a dialplan (limit před hovorem, odečet po hovoru v `h`) |
| `res_odbc.conf`, `cdr_adaptive_odbc.conf`, `func_odbc.conf`, `odbc.ini` | ODBC spojení, zápis CDR a funkce `MAXSEC`, `CHARGE` nad databází |
| `schema.sql`, `billing_schema.sql`, `rates_data.sql` | struktura databáze, tabulky `accounts` a `rates`, ceník |
| `realtime.sql` | sloupec `first_s`, tarif Rakousko 60+1, tabulka `prepaid_ledger`, procedura `prepaid_charge`, pohled `prepaid_report` |
| `topup.sql` | dobíjení (`prepaid_topup`), tabulka `prepaid_topups`, pohled `prepaid_statement` |
| `billing_run.sql` | zaúčtování hovorů do `charges`; u prepaid hovorů už odečtených procedurou jen označí `applied`, záloha při nevykonané extenzi `h` |
| `postpaid_invoice.sql` | pohled `invoice_summary` pro postpaid fakturu |
| `asterisk-billing` | cron úloha, která každou minutu spouští `billing_run.sql` |
| `realtime_log.txt`, `prepaid_report.txt`, `prepaid_statement.txt` | log limitu a odečtu po hovoru, výpisy předplaceného účtu |
| `cdr_all.txt`, `tiered_rates.txt`, `rounding_comparison.txt`, `final_run.txt`, `charges_accounts.txt` | výpisy z databáze (první verze) |
| `prepaid_log.txt`, `prepaid_timeout_log.txt`, `sip_summary.txt` | logy limitu kreditu a souhrn SIP (první verze) |

Hesla v konfiguracích jsou nahrazena textem `CHANGE_ME`.

## Spuštění

1. V MariaDB vytvořte databázi `asterisk_billing` a uživatele. Importujte SQL v tomto pořadí (`cat soubor | sudo mysql asterisk_billing`): `schema.sql`, `billing_schema.sql`, `rates_data.sql`, `realtime.sql`, `topup.sql`, `postpaid_invoice.sql`.
2. Nastavte ODBC (`odbc.ini`, `res_odbc.conf`, `cdr_adaptive_odbc.conf`, `func_odbc.conf`) a zkopírujte konfigurace Asterisku do `/etc/asterisk/`.
3. Předplacený kredit se odečítá sám po každém hovoru. Dobití a výpisy:

   ```bash
   sudo mysql asterisk_billing -e "CALL prepaid_topup('1001', 50);"
   sudo mysql -t asterisk_billing -e "SELECT * FROM prepaid_statement ORDER BY cas DESC LIMIT 5;"
   ```

4. Postpaid hovory zaúčtuje `billing_run.sql` (cron po minutě), fakturu vypíše pohled `invoice_summary`:

   ```bash
   sudo mysql -t asterisk_billing -e "SELECT COALESCE(destination,'CELKEM') AS polozka, SUM(calls) AS hovory, SUM(seconds) AS sekundy, ROUND(SUM(total),2) AS castka FROM invoice_summary WHERE account='1002' AND period='2026-12' GROUP BY destination WITH ROLLUP;"
   ```

## Omezení

Kredit se dobíjí jen ručně (`prepaid_topup`). Limit hovoru se počítá při navázání a kredit se odečte po jeho skončení, takže souběžné hovory ze stejného účtu mohou kredit překročit. Produkční systém by kredit rezervoval při navázání hovoru.
