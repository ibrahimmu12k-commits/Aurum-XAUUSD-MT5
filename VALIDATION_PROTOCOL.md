# Validation runbook

1. Verify the source revision and local hashes. Run the Linux commands in README.
   Record any digest mismatch before investigating. Never update a hash to hide drift.
2. Inspect quality.csv, feeds.csv and the event source links. Reject duplicate or
   misaligned times, inverted OHLC, nonpositive prices and future-dependent features.
   Check inclusion of hour-boundary, weekend, stale-bar and next-open cases.
3. Compare base, stress, tick and fee_stress rows separately. Validate annual totals
   against trades.csv.gz, grouping by model, system and year. Do not average profit
   factors. Inspect losses, excursions, calendar concentration and near-halt censoring.
4. Use MetaEditor on a licensed MT5 installation. Record terminal build, compiler
   log, test currency, broker contract export and server/UTC offsets. Copy src as
   described in README. Require zero errors and resolve warnings. Run only Strategy
   Tester on M5 with H1 history loaded and true tick modeling. Use a hedging test
   account for Partial. Avoid dates with offset changes within an unsplit test.
5. Verify Flat, invalid symbol, stale quote, insufficient margin, missing stop,
   attempted duplicate, locked risk modes, disabled fill, emergency close, kill and
   halt resets. Reconcile transaction logs. Test loss of quotes while a stop exists.
   Run one development month, then each supported year. BlockFOMC defaults on for
   2021–24. For parity with the frozen research only, disable it in the tester,
   leave TickProtection off and isolate sizing differences. No pass claimed.
6. Before using any further data, freeze a new hypothesis budget and an independently
   reviewed broker-specific execution configuration. Purge overlapping outcomes
   near splits and leave at least eight hours of context plus one-hour horizon.
   Preserve fold-level decisions even when flat. Require positive selection gates.
7. Keep 2025 closed throughout integration and review. Once all gates pass, hash the model and
   protocol first, have a separate reviewer run the sealed year once, archive the
   report and prohibit tuning on that period. A failed final run retires the
   candidate. Obtain new untouched data for any successor.

## Native regression and trace comparison

Compile AurumCheck and Aurum with the same local build and source directory.
Run AurumCheck separately with default parameters in a development tester period.
It contains no trading library. Its initialization must print
`AurumCheck PASS rows=240 signals=1920`. Any FAIL row indexes Vectors.mqh from
zero. Default server offset for this embedded UTC test must be zero.

For Aurum load the appropriate configs/tester SET, select a fresh local agent
and disable optimization. Use account USD, target 1:30 for the reference, and
January 2024 first. Treat the tester contract and actual commission schedule as
inputs to record. Only the terminal can determine actual fees. Do not rely on
the sizing input to charge them. Run separately for each server offset.

TraceDecisions writes `Aurum_7510517_7.csv` for default magic and Managed into
the agent's MQL5/Files sandbox. Preserve each run before restarting. Export
matching Bid M5 history as a chronological comma-delimited CSV with header
`utc,open,high,low,close`. utc is integer Unix seconds at bar open. Include
eight hours of warm-up, use identical broker bars, no future labels, and only
2015–24. From the project root run

```bash
python -m scripts.verify_trace Aurum_7510517_7.csv broker_m5.csv 7
```

This fails on duplicate rows, off-grid or incompatible history, regime, normal
flag, ATR, delta, efficiency, ratio or signal disagreement. It checks basic plan
bounds. Compare logs, actual fills, SL/TP changes, margins, fees and all missing
evaluation opportunities separately. Do not treat the trace as a trade report.
