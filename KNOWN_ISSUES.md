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

## 2.00 residuals for independent review

- The host uses a different compiler. It does not verify MQL overloads, implicit
  conversions, Standard Library versions, fixed-array CopyRates, native enum input
  loading, tester file sandbox, terminal scheduling or native trade permissions.
  The six SET files and the two experts require a native import and compiler pass.
- The host assembles H1 from the same source M5 candles. Exact broker H1 checks
  can skip trades or exit a managed trade on slight feed inconsistencies. A first
  history read that is still loading skips that entry. There is no intra-bar retry.
- CTrade requests are synchronous. Confirmation requires DONE and a deal ID for
  executions. An asynchronous venue could report a late fill or close. The next
  valid tick checks all tickets and attempts cleanup on a halt. Emergency sweep
  retries are throttled to one per second. If no valid quote follows, the EA
  cannot verify final liquidation. OnDeinit reports outstanding state. It cannot
  reconstruct earlier losses or externally closed positions after a full restart.
- The account is assumed exclusive. Net is measured as the change in balance
  from before entry to the first observation after exit. Deposits, other EAs,
  same-magic collisions or delayed fee booking invalidate the rolling estimates.
  Netting accounts can merge unrelated deals, so do not share the test account.
- Commission is an input estimate per lot. A flat per-order minimum, spread
  widening on exit, swap or rejected stop modifications can defeat the lock.
  Freeze restrictions can delay both tightening and partial reduction. A tight
  tick trail can generate many changes. The historical host imposes no broker
  request-rate limit. At a gap the actual executable exit can exceed budget.
- Sizing uses a minimum-lot estimate followed by an actual-volume recalculation.
  Nonlinear tiers can cause a skip rather than a search for smaller volume.
  The five-percent reserve is a policy choice. It does not bound insolvency.
- The positive aggressive branch is tested with synthetic outcomes only. No
  prior passed. Setup quality is a conservative screening heuristic and can be
  biased by dependence, overlapping exposures across experiments and small samples.
- The trace writes only synchronized decision opportunities when flat and in
  session. It omits active-position ticks and failed histories. It can overwrite
  an earlier run's file. Trace verification does not certify actual fills.
- Shell integration uses little-endian LP64 Linux and temporary binary arrays.
  Full replay needs disk for one additional annual tick file. External package
  versions and the platform must be reviewed before repeating on a new target.
