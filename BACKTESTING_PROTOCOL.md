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
