# Independent code review guide

Review from the input boundary to position closure. Preserve the frozen analytical
baseline. The new engine is a test candidate. A successful build alone cannot
qualify the model.

## 1. Establish the baseline

Run `sh scripts/verify.sh` from the root using README's environment. Check
`configs/reports.sha256` and `configs/integration.sha256` separately. Do not
regenerate a manifest to clear a failure. Record compiler, architecture, platform
build, source commit and exact broker specifications. Then follow the independent
MT5 procedure in VALIDATION_PROTOCOL.md. Preserve logs in a new revision-specific
directory with account identifiers removed.

## 2. Walk the expert

1. **Boundary.** Inspect OnInit and Laboratory in Config. Verify the tester guard
   also exists on every route capable of sending, changing or closing a trade.
   Verify quote currency and deposit currency are USD, chart prices are bid, market
   orders, SL and TP are available, volume and tick grids are nonzero, and a clean
   dedicated account is required. Test real symbol suffixes and misleading aliases.
2. **Clocks.** Follow OnTick through QuoteValid, Development, Safe, Window and
   Blocked. Test duplicate milliseconds, reversed time, a 15.001 second delay,
   missing M5, DST changes, Sunday evening and Monday rollover. UTC is calculated
   using one explicit whole-hour offset. Confirm the tester agent clock. Keep any
   sealed year out of terminal input entirely. A program guard cannot prevent the
   terminal itself from loading an incorrectly selected period.
3. **Information set.** In Market check shift 1, oldest-first order and the two
   CopyRates counts. The latest H1 ends at the floor of the decision hour. Every
   closed M5 in the tail must be present. Replace H1 close or timestamp independently
   and demand rejection. Mutating the current or later OHLC must not change decisions.
   Check the native fixed-array copy behavior with 96, 97 and 107 requested bars.
4. **Signals.** In Regime and Strategy compare ATR, efficiency, range ratio, channel
   and prior mean against strategies/signals.py. Inspect equality near .30, .55, .5
   and 2. A two-sided sweep cancels. The signal hour uses the current timestamp
   only. The decision excludes the newly opened candle's final range. Compare all
   eight outputs, including zero decisions and direction. AurumCheck has 240
   timestamped rows and intentionally corrupts H1 alignment after each good check.
5. **Sizing.** Trace Priors → Allocation → Risk. The screen used in 2024 is derived
   only from 2022–23. It fails for all eight. Confirm no prior-year leakage and
   no size difference between risk modes for equal inputs here. Perturb the test-only
   sample to exercise positive and negative paths. Check the 40-outcome circular
   buffers, same side/regime index, net accounting, min(balance,equity), day/week
   locks, peak drawdown, nominal and stressed margin, lot cap and floor. Reproduce
   planned cash loss independently from actual contract costs. Recheck nonlinear
   margin tiers and invalid tick grids. Neither leverage nor a loss is a multiplier.
6. **Order plan.** Prepare applies cash, spread, calendar, time and level filters.
   It estimates entry and adverse exit slippage. A ready trace describes intent,
   not a fill. Verify no duplicate submissions after a stale bar, rejection or an
   immediate close. Check the very first tick after initialization separately.
7. **Broker reconciliation.** Check Enter, Confirm, Selected, Intact and Reconcile.
   A boolean CTrade success is inadequate. Inspect retcode, deal ID where required,
   position count, symbol, magic, ticket, stable identifier, side, volume, SL and TP.
   Simulate a delayed or partial fill, a missing acknowledgment and a foreign ticket.
   Every uncertain path should latch risk and prevent another entry. Verify Emergency
   can discover positions missing from local state and never closes unrelated ones.
   Reject any release that modifies external exposure or leaves a residual unnoticed.
8. **Exits.** Server levels exist from entry. Inspect gap and timeout precedence,
   regime transitions, weakness below half D and the optional per-tick checks.
   Confirm break-even uses actual entry and the executable opposite side. Include
   estimated round-trip commission, adverse swap and slip only once. Exercise both
   long and short with non-cent tick sizes. A tighter level must be tradable and
   must never widen. Partial requires hedging, a valid remaining step and unchanged
   protection. Audit timing when freeze levels temporarily block a change.
9. **Failure handling.** Trace missing quotes, service interruptions, repeated failed
   cancellation, invalid prices, global kill, low margin, and end-of-pass exposure.
   No client logic can act while no tick arrives. Inspect the in-memory nature of
   locks and the interval between transaction receipt and the next quote. Test agent
   restarts and terminal reconciliation independently. Do not assume persistence.
10. **Observability.** Match plan, journal result, deal and close events. Trace CSV
    covers synchronized evaluation opportunities only. The verifier checks emitted
    rows. It cannot detect every omitted bar or prove fee, order or fill parity.
    Save each file before starting another run with the same magic/model.

## 3. Review the validation tooling

- scripts/host.py expands include paths, removes property and input directives and
  replaces datetime literals. It uses a different compiler and a CTrade substitute.
  Validate MQL semantics separately, especially initialization, overload selection,
  timestamps, array references and file I/O. No automatic translation rewrites a
  trading rule. The C++ build uses GCC warnings as errors and disables FP contraction.
- tests/host/checks.hpp exercises deterministic situations in isolated processes
  under AddressSanitizer and UndefinedBehaviorSanitizer. Its scenarios do not
  establish platform safety. The platform substitute assumes linear gold P&L,
  friction, synchronous fills and a single position. The account exposure is
  marked on quotes before and after the client decision. Replay observes the first
  stop crossing and caps favorable target execution.
- scripts/compare.py reads a bounded M5 array and annual quote partitions. It never
  includes current OHLC in CopyRates. Its host H1 is reconstructed from M5, so an
  independently sourced H1 mismatch still needs a real platform test. Check raw
  numerical identity and eligibility before reasoning about different trades.
- The paired exit file in reports/ uses fixed entries. The new replay takes fresh
  decisions and changes later entry timing. Do not combine their performance metrics
  or optimize the system on reported comparisons.

## 4. Required independent deliverables

Return the two native compiler logs, original and reduced failing cases, traces and
matching bar exports, symbol contract snapshot, stop and margin audit, and a change
log distinguishing repairs from new hypotheses. Any failed execution, risk or
causality invariant blocks promotion. Keep the 2025 partition closed until a separate
reviewer approves every acceptance criterion. A new release must re-establish
positive evidence before considering an allocation increase.
