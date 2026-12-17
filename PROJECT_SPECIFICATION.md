# Integrated development release 2.00

Develop falsifiable, self-contained XAUUSD research for MetaTrader 5. Maximize sustainable
net returns subject to capital preservation. Flat is a valid result. All execution is
limited to Strategy Tester. No credentials, live orders, grids, loss chasing or additions
to losing positions. No external model call at decision time.

| Requirement | Implemented surface | Verification boundary |
|---|---|---|
| H1 context, M5 timing, buy and sell | Market, Regime, Strategy, strategies/signals.py | cross-language host parity, native test pending |
| Adaptive risk and exits | Risk.mqh, Exit.mqh, backtests/ | quote-path replay of defined subset |
| Data and execution | research/data.py, Execution.mqh | historical proxy, no broker attestation |
| Selection and validation | backtests/evaluate.py, research/run.py | annual folds, sealed 2025 |
| Diagnostics | reports/, MQL journal, tests/ | failures remain visible |

The engineering deliverable is a reproducible negative study, a testing framework and
an integrated MQ5 expert, separate check expert, input sets and an offline replay harness. Performance acceptance is a separate decision. An aggressive
allocation needs independent cost-adjusted evidence, operational verification and a
tail-risk bound. This release supplies none of those approvals. No optimization target
overrides the hard risk limits.
