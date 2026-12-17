# Capital and execution controls

USD account, one compatible symbol, one isolated EA, zero other orders or positions.
The single exposure rule bounds simultaneous planned risk to one trade. Position size
is never increased after a loss. Closing or trailing cannot open a reverse position.
No code in this release is authorized for a brokerage account.

| Control | Default | Hard envelope in the EA |
|---|---:|---:|
| Conservative / balanced / aggressive risk ceilings | 0.25 / 0.35 / 0.50% | same maxima |
| Daily / weekly / peak equity loss | 1.5 / 3 / 10% | 2 / 4 / 10% |
| Margin utilization | 25% | <=25%, >=350% margin level |
| Concurrent / daily entries | 1 / 3 | 1 / 3 |
| Lots | computed | <=5, broker limits can lower this |
| Spread / initial quote delay | 0.60 USD / 15 s | also <=30% of ATR |

## Sizing

Start with min(balance,equity) × risk fraction. Halve at half the peak drawdown
allowance. EA also halves after a negative rolling 40 completed trades. Every higher
mode is bounded by the same limits. Evidence returns zero until a reviewed signal and
regime calibration exists. Consequently balanced and aggressive currently cannot
increase exposure. Even a future nonzero score must pass recent-performance, spread
and volatility checks. Derive a future score only from earlier net outcomes with
uncertainty and tail limits. A profitable streak alone cannot unlock it.

Limit risk to remaining day, week and peak budgets. The EA reserves 5% of each
allowance after the overshoot audit, e.g. it stops initiating at 9.5% peak loss
under defaults. It uses OrderCalcProfit with adverse entry and exit slippage plus
fees, OrderCalcMargin and free margin. Floor to volume step. Recalculate both
at that size and reject below minimum. Rounding stop outward to the tick grid occurs
before sizing. No widening after entry. The historical simulator uses simpler
fixed USD contract math, no extra reserve, closed equity and no rolling haircut.
It is a baseline and cannot validate the updated EA sizing.

## Cost protection and failure

A long opens at ask and closes on bid. A short opens at bid and closes on ask.
Break-even starts at actual entry, adds signed estimated round-trip commission
and adverse swap converted via cash per tick, then adds signed exit slip and
rounds in the profitable direction. Spread is already embedded by executable sides.
For partial positions the remaining leg is protected on its own. Positive carry is
ignored. Exact realized break-even depends on the broker's actual fees and fill.
In MT5 configure the tester fee model separately. The EA input estimates costs for
risk and stop placement and cannot charge commission to the test account.

Orders request both protective SL and TP immediately. Quotes crossing a stop may fill
worse. Test retcodes, reselect the ticket, verify the protective levels, halt and
attempt liquidation on mismatch. Reject invalid trade mode, symbol, currency, time,
stop or volume. A daily/weekly latch resets at the next UTC boundary. A global
halt persists until reinitialization. KillSwitch is an independent input. There is no
remote kill service. Missing ticks cannot trigger client code and a disconnected
EA cannot liquidate. Broker-side protection is requested but no live server, restart
recovery or disconnected execution was verified. The tester never trades externally.

See reports/breaches.csv for 15 overrun events. The maximum closed-equity drawdown
was 10.0041713%. Reserves mitigate small overshoots and cannot guarantee an absolute
loss bound under gaps or margin shocks. Track floating equity separately in phase 2.
