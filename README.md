# asterisk-billing

Semestrální projekt z předmětu VoIP I (FEI VŠB-TU Ostrava, ZS 2026/2027), téma 5: Asterisk billing.

Prototyp účtování hovorů nad Asteriskem 20: CDR se zapisují do MariaDB, cena se počítá podle prefixu cílového čísla a účty mohou být předplacené (kredit s limitem délky hovoru) nebo postpaid (vyúčtování za období).

**Web s dokumentací:** https://marekhvsb-debug.github.io/asterisk-billing/
**Demo video:** https://www.youtube.com/watch?v=4VMIG72XIzM

Autor: Marek Halama, hal0266

## Co projekt dělá

| Model | Chování |
|---|---|
| Sazby podle destinace | cena = `billsec / 60 × sazba`, sazba podle nejdelšího shodného prefixu z tabulky `rates` |
| Předplacený kredit (účet 1001) | před hovorem se z kreditu spočítá maximální délka, hovor se po ní ukončí, při nulovém kreditu se nespojí (SIP 503) |
| Postpaid (účet 1002) | bez limitu, hovory se sčítají do faktury podle destinace |

## Prostředí

VirtualBox, Ubuntu Server 24.04, Asterisk 20 (PJSIP), MariaDB 10.11, ODBC, softphony Zoiper (1001) a Linphone (1002).

## Soubory v repozitáři

| Soubor | Obsah |
|---|---|
| `pjsip.conf`, `extensions.conf`, `modules.conf` | konfigurace Asterisku a dialplan s kontrolou kreditu |
| `res_odbc.conf`, `cdr_adaptive_odbc.conf`, `func_odbc.conf`, `odbc.ini` | ODBC spojení, zápis CDR a funkce nad databází |
| `schema.sql`, `billing_schema.sql`, `rates_data.sql` | struktura databáze, tabulky `accounts` a `rates`, ceník |
| `billing_run.sql` | zaúčtování hovorů do `charges` a odečet kreditu předplacených účtů |
| `postpaid_invoice.sql` | pohled `invoice_summary` pro postpaid fakturu |
| `demo.sh` | ukázkový skript: zaúčtuje hovory a vypíše zůstatky před a po |
| `asterisk-billing` | cron úloha, která každou minutu spouští účtování |
| `cdr_all.txt`, `tiered_rates.txt`, `rounding_comparison.txt`, `final_run.txt`, `charges_accounts.txt` | výpisy z databáze |
| `prepaid_log.txt`, `prepaid_timeout_log.txt`, `sip_summary.txt` | logy limitu kreditu a souhrn SIP |
| `asterisk-billing.mp4` | demo video (kopie videa z YouTube) |

Hesla v konfiguracích jsou nahrazena textem `CHANGE_ME`.

## Spuštění

1. V MariaDB vytvořte databázi `asterisk_billing` a uživatele, naimportujte `schema.sql`, `billing_schema.sql` a `rates_data.sql`.
2. Nastavte ODBC (`odbc.ini`, `res_odbc.conf`, `cdr_adaptive_odbc.conf`, `func_odbc.conf`) a zkopírujte konfigurace Asterisku do `/etc/asterisk/`.
3. Po hovoru spusťte účtování (v ukázce ručně přes `demo.sh`, jinak cronem po minutě):

   ```bash
   cat billing_run.sql | sudo mysql asterisk_billing
   sudo mysql -t asterisk_billing -e "SELECT extension, model, balance FROM accounts;"
   ```

4. Pohled `invoice_summary` pro postpaid fakturu vytvoří `postpaid_invoice.sql`:

   ```bash
   cat postpaid_invoice.sql | sudo mysql asterisk_billing
   ```

## Omezení

Kredit se po hovoru neodečte automaticky, ale až spuštěním `billing_run.sql`, takže dva hovory těsně po sobě mohou projít, i když kredit už došel. Produkční systém by kredit rezervoval při navázání hovoru.
