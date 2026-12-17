# Aurum 2.00 components

The only order-capable entry point is `src/Aurum.mq5`. It requires Strategy Tester.
The similarly named `AurumCheck.mq5` shares the decision code and does not include
execution. All decisions are local. No Python runtime, connection or DLL is needed in MT5.

| Component in src/Aurum | Inputs and responsibility | Main output |
|---|---|---|
| Config.mqh | Platform, contract, parameter envelope, tick and volume grids | Validated tester session |
| Journal.mqh | Optional file handle and structured journal lines | Trace or initialization failure |
| Market.mqh | Shift-one M5 and H1 rates with exact times and OHLC | Snapshot containing 96–107 M5 and eight H1 |
| Regime.mqh | Hourly bodies and ranges with pairwise sums | Signed efficiency, ratio, regime |
| Strategy.mqh | Closed M5 ranges, means and closes, hourly context | Candidates and selected signal |
| News.mqh | Scheduled UTC releases and date coverage | Calendar veto |
| Priors.mqh, Allocation.mqh | Frozen prior years and earlier completed trades | Fraction before cash constraints |
| Safety.mqh | Floating account equity, account margin and UTC boundaries | Day, week and global latches |
| Risk.mqh | Remaining budgets, estimated round trip and symbol margin | Floored lots and planned risk |
| Entry.mqh | Quote side, delay, costs, stops, target and capacity | Plan and machine-readable decision |
| Execution.mqh | Synchronous CTrade, retcodes, ownership and observed state | Verified exposure or emergency |
| Protection.mqh | Fill, current executable price, costs and remaining lots | Monotone SL and optional single partial |
| Exit.mqh | Gap, clock, context, adverse impulse, optional tick supervision | Close, protect or hold |
| Vectors.mqh | Embedded CC0 test candles and Python reference values | Used only in AurumCheck |

## Event lifecycle

Initialization rejects live/demo use, bad settings, an occupied account and incompatible
symbols. OnTick validates quote chronology and time bounds, reconciles exposure and
samples safety before using any strategy result. Entries consume an M5 timestamp once,
including when history or the quote is unusable. The first tick that observes a closure
does not reenter. The EA never adds to exposure. A position is managed before any
new idea is considered. OnTradeTransaction logs deals and latches request failures.
It does not infer state from event order. Emergency actions reselect actual tickets,
cancel matching residuals and close matching exposure. Repeated attempts are rate
limited to one sweep per simulated second while valid quotes arrive.

## Research and verification

research/data.py loads the bounded candle array or verified Parquet partitions.
strategies/signals.py and backtests/ retain the original research reference.
scripts/host.py expands the actual MQL includes and adapts source syntax for G++.
tests/host/platform.hpp supplies deterministic platform functions. driver.hpp feeds
timestamped bars or raw quotes. scripts/compare.py compares Python signals before
trading filters and records complete account simulations separately. Annual and
integration results have independent checksum manifests. See CODE_REVIEW_GUIDE.md.
