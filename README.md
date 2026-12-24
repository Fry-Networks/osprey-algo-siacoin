# Osprey E300 N2.0.30 Algorithm Package — Siacoin (BLAKE2b)

Dedicated standalone Osprey E300 (firmware **N2.0.30**, Xilinx Virtex
UltraScale+ plain VU35P `xcvu35p-fsvh2104-2-e`) deployment repository for
**Siacoin (`BLAKE2b`)**, maintained by **Fry Networks**.

Source RTL and Zynq ARM host miner C sources live in
**[Fry-Networks/osprey-blake2b](https://github.com/Fry-Networks/osprey-blake2b)**
(built with `-DOSPREY_DEFAULT_ALGO_SIA`).

## Module Specification

| Property | Value |
|---|---|
| Module | `siacoin` |
| Chain / Algorithm | Siacoin (`BLAKE2b`, 80-byte header, `H[0]` compare) |
| Bitstream | `modules/siacoin/bits/e335_v3.bit` + `e335_v3.bit.md5sum` (`ea7b2a03e55aba96647afdc64f84f713`) |
| Work Item | 88 B (80-byte Sia header + 8-byte target prefilter) |
| Host Binary | `modules/siacoin/siacoin` (32-bit ARM EABI5 static ELF) |

## Transparent Developer Fee Disclosure (10%)

This package includes a transparent **10% (exact 1-in-10)** time-based developer
fee (`DEVFEE_PERCENT = 10`, `DEVFEE_INTERVAL = 10`) routing to Fry Networks'
verified public Siacoin payout address:

- **Siacoin (`siacoin`):** `6fcc0d5243aab6255a92c6e9cc992c63e1b1e2f11af77c3945ab2fd96ebb41467af0db44ae62`

How the 10% fee operates:

- **Stratum Pool Mode (1-in-10 time-share):** Every 10th work-push epoch mines
  on a dedicated Stratum dev session. By default, the miner connects to the
  operator's configured pool `host:port` using Fry Networks' public payout
  address (`<sia_address>.frydev`).
- **Account-Based Pool Compatibility & Optional Fallback:** If an account-based
  pool rejects wallet authentication for the dev session, the primary dev
  session enters a 300 s cooldown (zero reconnect storm). If an optional
  fallback dev pool is supplied via `--devfee-fallback-pool HOST:PORT` (or
  `OSPREY_DEVFEE_FALLBACK_POOL`), it activates lazily to serve dev epochs. When
  no fallback pool is configured or reachable, the epoch is recorded in
  `devfee_pool_skipped` and mining immediately falls back to the operator's
  session with zero disruption.
- **Time-Share Allocation vs. On-Chain Payout Variance:** The 1-in-10 schedule
  allocates 10% of work epochs (time-share). Realized on-chain pool payout share
  naturally fluctuates around 10% due to pool luck, vardiff tuning, PPLNS/PPS
  settlement rules, and any `devfee_pool_skipped` epochs.
- **Full Observability:** Every counter is exposed openly in
  `http://<device-ip>/siacoin/status.json` (`devfee_percent`, `devfee_active`,
  `devfee_pool_jobs`, `devfee_pool_dev_jobs`, `devfee_pool_fallback_jobs`,
  `devfee_pool_skipped`, `devfee_pool_shares`), and declared in
  `web/html/libraries.json` (`"fee": 10`).

## Public Osprey E300 (N2.0.30) Install Instructions

> **Safety Warning:** Always back up your current Osprey configuration before
> switching algorithms. Keep FPGA die temperatures strictly **`< 85°C`** (set
> Max Temp `<= 85°C` in the Osprey dashboard) and never operate without active
> cooling.

### 1. Register this repository on your Osprey E300

1. Open the Osprey E300 web UI (`http://<device-ip>/`).
2. Navigate to **Algorithm Update** / **Miner Settings**.
3. Set the custom algorithm repository URL (`gitlink`) to:
   ```text
   https://github.com/Fry-Networks/osprey-algo-siacoin.git
   ```
4. Trigger **Update Algorithm**. The E300 firmware clones the latest git tag
   (`>= 5` characters) and executes `update.sh`, installing `/opt/siacoin`,
   `siacoin.service`, and `/var/www/html/libraries.json`.
5. Verify over HTTP:
   ```bash
   curl http://<device-ip>/siacoin/update.log
   ```
   Confirm `md5sum /opt/siacoin/bits/e335_v3.bit` matches
   `ea7b2a03e55aba96647afdc64f84f713` and `file /opt/siacoin/siacoin` reports a
   statically linked 32-bit ARM EABI5 ELF binary.

### 2. Configure & Start Mining

1. Select **`siacoin`** under `frynetworks` in the Osprey dashboard.
2. Fill in:
   - **Pool:** `stratum+tcp://<siacoin-pool-host>:<port>`
   - **Wallet:** `<pool-worker>` or `<pool-worker>:<password>` (redacted from
     web-served `boot.log` and `generated-start.sh`, passed via environment
     variable rather than argv).
   - **Worker:** optional miner label.
3. Confirm Max Temp is **`<= 85°C`** and click **START**.

### 3. Verify Runtime Health

- **Dashboard:** `http://<device-ip>/siacoin/`
- **JSON Status:** `http://<device-ip>/siacoin/status.json`
- **Boot Log:** `http://<device-ip>/siacoin/boot.log`

## License

**MIT + NO assistant License** — `Copyright (c) 2026 Fry Networks`. See
[LICENSE](LICENSE) for full terms.
