# Components and boundaries

| Responsibility | MQL5 in src/ | Python at project root |
|---|---|---|
| Config, time, validation, diagnostics | Aurum/Config.mqh | configs/, scripts/fetch.py |
| Bars, synchronization, regimes, signals | Aurum/Market.mqh | research/data.py, strategies/signals.py |
| Session and news | Window, Aurum/News.mqh | research/market.py, configs/fomc_utc.csv |
| Sizing, limits, emergency latch | Aurum/Risk.mqh | backtests/risk.py |
| Protected orders and reconciliation | Aurum/Execution.mqh | backtests/execution.py |
| Exit control | Aurum/Exit.mqh | deal, path, research/exits.py |
| Selection, robustness and diagnostics | tester journal | backtests/evaluate.py, research/run.py, research/crosscheck.py |

Aurum.mq5 handles each tick. It validates the quote and clock, reconciles closed
exposure, checks account safety, manages a position and only then considers entry.
Consumed bar timestamps prevent repeated submissions. A dedicated account, one
instance, one symbol and synchronous fills are assumed. A retcode mismatch latches a
halt. Flatten targets only the recorded own ticket. No other positions are modified.

The offline pipeline hashes sources, builds aligned features, simulates independent
annual paths, scores prior years, reports bootstrap uncertainty, replays matched
entries and reconciles actual stop overruns. Event labels and future continuation
labels flow only to descriptive files. Shares no state or account access with MT5.
The frozen finite candidate selector is the optimization framework. Any replacement
must preserve temporal boundaries, ledger schema and a flat fallback.
