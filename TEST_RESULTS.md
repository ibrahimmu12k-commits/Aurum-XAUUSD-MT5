# Verification record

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
