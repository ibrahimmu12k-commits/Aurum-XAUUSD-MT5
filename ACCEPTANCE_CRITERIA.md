# Gates and outcome

| Gate | Minimum | Current decision |
|---|---|---|
| Reproduction | 25 Python tests, 39 host scenarios, 13 study and 3 integration hashes match | Passed on Linux with cached inputs |
| Causality | No incomplete H1 or current candle values in entry signal, sealed year excluded | Host parity passed. Native MT5 parity pending |
| Prior-year selector | >=100 trades, PF >1.10, median annual net return >0, peak drawdown <10%, positive net | Failed. Flat in all folds |
| Robustness | Positive validation and forward aggregate after costs, positive family-adjusted lower bound, nonempty profitable execution stress | Failed |
| Risk | No unresolved threshold breach, no duplicate or unprotected execution | Original overshoots preserved. No 10% breach in the new replay. MT5 unverified |
| Deployment | Zero compiler errors, audited warnings, broker tick parity, costs, gaps, rollover, margin and emergency tests | Pending |
| Final data | Preapproval, locked candidate and one independent test | Closed |

Proposed phase 2 thresholds before opening the holdout include at least 100 forward
trades across at least two profitable years, net profit factor >1.10, positive
expected payoff after fee stress and no material concentration in one event.
For risk expansion require a justified account-level model with margin calls,
resampled dependent shocks and gap tails. Proposed maximum upper 95% confidence
bound for annual 50% equity impairment is 0.1%. These are proposed decision
thresholds, not empirical promises. A missing estimate fails the gate.
No validation outcome in this repository authorizes orders outside the tester.
