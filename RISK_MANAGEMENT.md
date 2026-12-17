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
mode is bounded by the same limits. For decisions in 2024 only, Priors.mqh
uses frozen 2022–23 tick results. Require >=100 trades, PF >1.10, positive worst
annual net in both nominal and doubled fee/slip cases, and positive .05/8 bootstrap
net quantile. Other years cannot qualify. All eight observed screens fail.

Even a passing screen requires positive recent aggregate performance, 40 completed
trades in the same direction and regime, spread <=.15 ATR, V <=1.5, and equity at
its peak. For positive mean and nonzero variance, strength is the nonnegative share
of the setup mean remaining after a two-standard-error haircut, clipped at 1.
Both buffers hold the latest 40 returns normalized by planned dollar risk.
Allocation interpolates between conservative and mode ceiling. This is a test rule,
not a calibrated confidence level. Synthetic tests exercise its positive branch.
All actual risk modes in this revision remain bounded by ConservativePct.
Any future change to the priors requires independent tail and acceptance review.

Limit risk to remaining day, week and peak budgets. The EA reserves 5% of each
allowance after the overshoot audit, e.g. it stops initiating at 9.5% peak loss
under defaults. It uses OrderCalcProfit with adverse entry and exit slippage plus
fees, OrderCalcMargin and free margin. Apply margin limits to equity less the risk budget. Floor to volume step. Recalculate both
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
loss bound under gaps or margin shocks. The 2.00 host additionally tracks quote-marked floating equity. The peak model and stop fills remain unverified on MT5.
