# Verification record

## Archived baseline before integration

The complete Python pipeline was replayed in a separate local clone of e5cb626,
reusing the SHA-checked input cache and locked Python environment. The entire
`sh scripts/reproduce.sh` workflow finished successfully. All 13 output digests
matched configs/reports.sha256, including the deterministic compressed ledger.

| Check | Observed |
|---|---|
| Python dependencies | pip check passed |
| Unit and integration suite | 18 passed, zero failures |
| Candle data | 1,051,488 rows in 2015–24, 343,077 zero ranges |
| Quote partitions | 113, totaling 175,147,149 observations, 0 crossed or invalid rows, 0 equal timestamps |
| Annual experiment rows | 224 including inactive spread stress |
| Simulated trades across overlapping experiments | 41,778, ledger totals reconciled per row |
| Repeated forward decisions | Flat in 2022, 2023 and 2024 |
| Matched-entry diagnostics | 972 baseline outcomes reproduced to within 0.000001R |
| Risk audit | 15 annual simulation rows above 10% drawdown, all stop overruns |
| Official news schedule | 32 release times checked, 28 complete event pairs |
| MQL5 | static guard checks only. No compile, terminal run or EX5 |

`tests/test_core.py` covers chronology, sealed dates, missing and stale candles,
future perturbation, H1 alignment, lot and margin floors, loss locks, intrabar
ordering, gap prices, both sides' costs, entry throttling, partials, selection,
empty paths, static source guards and the ledger. Synthetic unit fixtures are
not market observations. No synthetic data entered reported strategy performance.

Inspect [annual results](reports/annual.csv), [trades](reports/trades.csv.gz),
[budget overruns](reports/breaches.csv) and [walk-forward decisions](reports/walk_forward.csv).
A reproducible calculation can still reject the trading hypothesis.

## Integrated release 2.00

A separate clean clone of b40d35f used a new venv installed from the two locked
local wheels. `sh scripts/reproduce.sh` completed using verified cached quote
shards. The original 13 reports and the 3 integration reports matched both
manifests. The previous 18 tests are part of the new 25, not additional tests.

| Verification | Result |
|---|---|
| Python unit, ledger and integration tests | 25 passed |
| Host fault and control scenarios | 39 passed under GCC ASan and UBSan |
| Native-check source executed through host | 240 rows, 1,920 signals matched. Corrupted expected value detected |
| Source-level decision parity | 1,307,833 bars, 627,604 synchronized rows, 10,462,664 comparisons, 348,938 nonzero signals, zero mismatches |
| Numeric parity on synchronized rows | Maximum absolute difference 0 on this host for ATR, delta, efficiency, ratio and regime |
| Quote playback | 146,424,684 distinct source rows in 2022–24, each reused across eight scenarios |
| Account scenarios | 24 complete annual runs, 10,872 simulated trades including overlapping scenarios, no residual position or order |
| Managed decision traces | 28,377 / 28,049 / 27,757 evaluated rows in 2022 / 2023 / 2024, all matched |
| Largest modeled floating drawdown | 9.499957%, Partial in 2024 |
| MT5 native tests and MetaEditor warnings | Unavailable, no native result claimed |

[Parity](reports/integration/parity.csv) records each feed/year separately.
[Replay](reports/integration/replay.csv) uses model and mode IDs in
STRATEGY_SPECIFICATION.md. tick and news are boolean switches. max_dd is a
fraction of peak equity. [Prior statistics](reports/integration/prior.json) are
quoted in USD except for counts and PF. All eight lower bounds are negative.
No exposure uplift qualified. Host results cannot certify a broker connection,
actual queue ordering or MQL5 compilation.

The 39 cases in scripts/check_host.py include guard failures, time synchronization,
market validity, duplicate entries, fill failure, external exposure, tampering,
daily/weekly locks, volatility and reversal checks, long and short protection,
partial size, delayed fills, emergency retry and gap losses. These use synthetic
fixtures separate from performance measurement. The tabulated quote results use
the reconstructed historical feed. No trading account was connected.
