# Locked discovery design

The first commit fixes these decisions before generating any strategy P&L. No parameter sweep.
Use calendar UTC years, 2015–19 training, 2020–21 validation and 2022, 2023, 2024
successive annual forward folds. Select on earlier years only. Restart each standalone
year at USD 100k. Reconstructed quote replays from May 2021 are execution sensitivity
checks on overlapping dates, never independent confirmation. Reserve **all of 2025**.
Do not read prices into analysis for that year. Later partial data are outside the study.

At 08:00–17:55 UTC require 8 consecutive complete H1 bars, latest closed M5 and a
fresh next open. 12-bar average true range (ATR). Define trend by absolute 8h
displacement divided by sum of absolute hourly bodies >= .55, range <= .30.
Volatility ratio = average range of last two hours / average range of preceding six.
Veto ratio outside [.5,2], last M5 range > 3 ATR, spread > .60 or .30 ATR.
No calendar filtering in primary research. Separately describe FOMC event risk.

Fixed family (both sides except clock) with stop distance D = 2 ATR, target 2D,
timeout 12 bars. Clock buys on the hour. Momentum takes the sign of 3-bar change
above 1 ATR in magnitude. Breakout follows a close past the previous 12-bar
channel. Fade trades failed channel breaks in ranges. Pullback follows a trend after
recrossing the prior 12-close mean. Switch combines trend-aligned breakouts or
pullbacks with range fades. Managed adds regime/weakness exits, 1R cost protection,
1.5R trailing and range target 1.25R. Partial adds half off at 1R if feasible.
Management at completed bars, protective orders intrabar. Count a collision as stop
first on OHLC. Use first observed crossing on quote paths. No pyramiding.

For each next year rank eligible systems by median annual return minus worst annual
drawdown, requiring positive aggregate net, profit factor >1.1, positive median
year, worst drawdown <10%, and >=100 trades in prior years. Otherwise remain flat.
Compare all eight including failures. Apply a family-wise one-sided 5% Bonferroni
bound from weekly block resampling to forward results. Test doubled friction on
M5. No promotion unless validation, forward, stress, execution and safety gates pass.

## Implementation details and later diagnostics

Use USD 100,000 initial capital, 100 oz/lot, 1:30 simplified margin, 0.01 lot step,
5 lots maximum. Charge USD 7 round trip per lot, USD .05/oz slip on each side and
USD .35/oz spread on OHLC. The quotes engine uses actual bid/ask. No overnight
carry in the observed trades. Costs are assumptions. Limit up to three entries per
UTC day and one trade at a time. Do not reenter on a consumed exit bar. In an
observed gap, first honor crossed levels, otherwise exit at the next executable
open. Limit target fills to the target before exit slip. OHLC exit timestamps for
intrabar hits use bar end. OHLC excursions are path approximations.

annual.csv contains closed-trade drawdown from peak, daily Sharpe and downside
Sortino at zero hurdle scaled by sqrt(252), geometric annualization / drawdown
for Calmar, net / initial capital divided by fractional drawdown for recovery,
and mean worst ceil(5% × days) daily return for expected shortfall. Days are
observed weekdays with nonflat bars, including zero-P&L days. The first quote year
is partial. Blank ratios have zero denominator. MAE/MFE in initial D units use
executable prices before exit charges. Margin is the initial estimated fraction.
loss is the sum of absolute net losing trades. Dollar totals across reset years
are not compounded account paths.

For each model and system pool 2022–24 calendar-week P&L, include zero weeks and
sample 158 weeks with replacement 10,000 times using NumPy seed 517. Use additive
P&L divided by initial capital. Report the .05/8 quantile of total P&L, path
frequency of 10% drawdown, 95th percentile drawdown and frequency of 50% loss from
start. This is an empirical multiple-testing sensitivity, not a formal guarantee
of coverage or a calibrated insolvency model. Regimes, inactive weeks, trends and
account halts break exchangeability. No p-value is used to salvage a failed model.

Added after the locked comparison: fee_stress doubles slip and commission only,
matched exits use the original switch entries, feeds.csv checks time alignment and
breaches.csv reconciles excess loss. Do not use these diagnostics for promotion.

## 2.00 integration study

Treat this as retrospective engineering verification. The historical results
above remain untouched. Check every signal against Python on the ten calendar
years plus four quote-derived series. Replay 2022, 2023 and 2024 independently.
For each run use the same starting capital and cost assumptions, observed
bid/ask, .001 price tick, .01 lot step, zero freeze and stop distance restrictions,
immediate full fills with adverse slippage, modeled server SL/TP and fees charged
half on each side. No connection, latency, rejection or partial fills occur in
historical runs. Faults are deterministic tests in a separate process.

Use Flat, Pullback, SwitchModel, Managed, Managed with tick management in two
risk modes, Partial with tick management and Managed without the calendar filter.
The EA checks floating risk, an additional 5% budget reserve, rolling loss
haircut and risk using the requested stop from the pre-slip quote. These changes
alter future trade eligibility. The host's account curve is marked at observed
quotes and after decisions. Aggregate testing counts include reused observations.
No revised performance estimate is an untouched forecast.
