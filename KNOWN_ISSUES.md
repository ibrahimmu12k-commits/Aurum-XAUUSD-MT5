# Limitations by priority

1. **No qualified signal.** Negative returns, spread sensitivity and stop-budget overruns
   preclude deployment. No estimated probability of real account survival.
2. **EA is source only.** This Linux environment has no MetaEditor or MT5 tester.
   MQL compilation, trade permissions, filling policies, hedging partials, protection,
   freezes, outages, timer gaps, repeated rejection and reconnect recovery are unverified.
   Synchronous success is assumed. Delayed fills, pending leftovers and restart state
   need transaction-level recovery before broader use. The halt state is in memory.
3. **Different execution engines.** Python risk uses realized balance, annual resets,
   synthetic margin, continuous price levels, estimated fees and no enforced tick grid.
   The EA uses floating equity, real symbol restrictions, rolling loss haircut, extra
   allowance reserve, cost inputs and optional event and tick guards. Broker parity is
   unproven. A stop does not guarantee a fill price. Slip and swap require calibration.
4. **Data quality.** Generic candles have padding and unknown quote side. For exits the
   original bar stream can include stale values. Quotes are reconstructed, not certified
   MT5 ticks. No depth or queue model, broker-specific latency or actual fills. Very
   high agreement suggests shared provenance. The first quote year is partial.
5. **News and clocks.** Only 2021–24 scheduled FOMC covered. When enabled the EA blocks
   entries outside coverage. It is a static historical filter with no surprise detection.
   Server offset must be whole hours and constant per run. Test DST boundaries separately.
6. **Statistical uncertainty.** Calendar resets and halt censoring affect rankings.
   Weekly bootstrap repeats weeks independently without replaying margin or stops.
   Descriptive breakout labels overlap. The paired exit experiment is retrospective.
   No independent final test or verified long-term broker liquidity was obtained.
7. **Reproducibility boundary.** Wheel hashes target a particular Linux architecture.
   Remote availability and future security advisories are outside project control.
   A new dataset version or package refresh needs a new study and explicit manifest.
