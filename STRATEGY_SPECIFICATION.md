# Decision rules

At the first quote in M5 interval t, let j be the M5 bar ending at t. Use the eight
hours ending on or before t rounded down to the hour. Verify every preceding slot.
The EA checks each H1 OHLC against its twelve M5 bars. Python constructs the H1 bars
from those same closed M5 bars. Intra-hour observations never change that hour's
context. Require 08:00 <= UTC time < 18:00 on weekdays. No overnight target.

- E equals displacement from first H1 open to last H1 close divided by sum of absolute
  hourly bodies with a tiny floor. Gaps between bodies can make |E| exceed one.
  E >= .55 implies up, E <= -.55 down, |E| <= .30 range, otherwise weak.
  Codes are 1, -1, 2 and 0 respectively. E is a direction score, not a probability.
- V equals mean high-low of latest two H1 divided by mean of preceding six.
  Exclude V below .5 or above 2. ATR is a simple 12-bar mean of M5 true ranges through j.
  Skip j range > 3 ATR. Skip delayed first quotes >15s or spread > min(.60,.30 ATR).
- Channel and mean use the 12 candles immediately before j. Clock buys only at :00.
  Momentum follows close[j] minus close[j-3] when magnitude exceeds ATR.
  Breakout requires strict outside close. Fade requires a range and a sweep of one
  extreme followed by an inside close. Two-sided sweeps cancel. Pullback follows
  the H1 trend when close crosses the prior mean from the opposite side.
- Switch uses the trend-aligned breakout, otherwise pullback in trends, fade in
  ranges and no trade in weak regimes. Managed and Partial share its signal.
  Hourly extremes are structural context only. No liquidity or stop clusters are assumed.

All models use D = 2 ATR and a one-hour timeout. Target 2D, reduced to 1.25D for
managed range trades. Exit on invalid context, regime transition or adverse three-bar
move > ATR while gain < .5D in managed models. At +D protect estimated fees and
exit slip. At +1.5D trail .75D behind price. Never retreat. Partial reduces by the
largest permitted step <= half once at +D if the remainder is tradable. The research
engine checks those decisions at M5 opens. Hard levels use quote order when available.
See research/exits.py for within-bar protection diagnostics on fixed entries.

All thresholds are hypotheses. The measured evidence rejects activation. Do not
interpret high efficiency as calibrated confidence. The selected strategy is Flat.

## Integrated models and timing

Model numbers 0 through 8 are Flat, ClockLong, Momentum, Breakout, Fade, Pullback,
SwitchModel, Managed and Partial. Risk mode 0 is conservative, 1 balanced and 2
aggressive. Manual selection in the tester is an experiment. There is no live
activation switch. Only a first eligible quote within 15,000 ms of the bar may enter.
A gap longer than five minutes or a missing M5 interval exits existing exposure
on the next valid quote. The timeout runs from the entry bar open. TickProtection
extends cost lock, trail and partial supervision between bar opens. It leaves
regime and weakness checks at new M5 boundaries. The delay, calendar, volume
and broker checks apply after the signal comparison in parity.csv.
