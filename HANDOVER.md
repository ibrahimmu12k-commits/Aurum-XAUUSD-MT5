# Aurum 2.00 independent handover

**الحالة الحالية** — المشروع البحثي قابل لإعادة التشغيل. قرار التداول هو الامتناع. لم يتم تجميع الخبير أو تشغيله داخل MT5. لا يسمح هذا التسليم بالتداول على أي حساب. عام 2025 مغلق للاختبار النهائي.

## Integrated delivery

Begin with [the review guide](CODE_REVIEW_GUIDE.md) and [current verification](TEST_RESULTS.md).
This revision integrates the MQL5 trading loop, sizing and account latches,
transaction diagnostics, protective levels and exit rules. It includes a second
no-order regression expert and six tester parameter files. The default remains
Flat. The previous evidence function has been replaced by a dated statistical
screen plus completed-trade sampling. All observed screens fail.

**The first independent task is native compilation and parity, not new strategy
tuning.** No EX5, MetaEditor log or native tester result exists in this delivery.
No live or demo terminal is required for the offline work. The host test is useful
because it exercises the expert's own code, but a substituted runtime cannot
establish native correctness. Follow the steps in VALIDATION_PROTOCOL.md.

## Objective and current recommendation

Build a cost-aware standalone MQL5 XAUUSD system with H1 context, M5 timing, both
sides, controlled dynamic size and early exits. Preserve capital first. The EA is
deliberately tester-only. Its selected model is Flat. Do not raise lot ceilings,
remove safety gates or open the holdout to improve a negative result.

The research proposal combined trend-aligned channel breaks and mean recrosses
with range failure fades, skipping weak direction and abnormal volatility. It
offered an auditable way to examine regime dependence against simple baselines.
Clock, momentum, breakout, fade, pullback, switch, managed and partial variants
all lost money in aggregate in the forward window. A smaller loss is insufficient
evidence for adopting pullback. Predictive ML, extensive optimization and order-flow
models remain unsubstantiated. See [strategy rules](STRATEGY_SPECIFICATION.md) and
[selection protocol](BACKTESTING_PROTOCOL.md).

## Evidence to preserve

- Commit 1fafad8 records the original hypotheses and rejection rule. Development
  years were 2015–19, validation 2020–21 and annual forward folds 2022–24. All
  2025 prices were excluded from analysis. No final test has run.
- The candle archive and 113 quote shards were fetched, checked and transformed.
  175,147,149 reconstructed quotes allow spread and stop-crossing replay from
  May 2021 through December 2024. Cross-source timing correlates strongly.
  Treat them as overlapping observations, not independent markets.
- Check [research](RESEARCH_REPORT.md), [market](MARKET_ANALYSIS.md) and
  [verification](TEST_RESULTS.md). The least negative quote strategy averaged
  −6.67% across reset calendar years with PF 0.654. The strongest PF was 0.787.
  The selector took no trades. There was no authorized or attempted brokerage order.
- Over 972 fixed entries, weakness alone improved average net by 0.01285R but
  still lost 0.18301R per entry. Closer range targets and partial closing hurt
  this paired comparison. The full path model changes the set of later entries.
- 15 annual rows crossed 10% closed-equity drawdown at stop execution. The worst
  reached 10.0041713%. The EA reserve has only host-simulation evidence. No estimate of
  broker ruin probability can be inferred from the bootstrap proxy.

## Where to work

| Path | Contract |
|---|---|
| src/Aurum.mq5 and src/Aurum/ | configuration, H1 consistency, sizing, account latches, execution, news and exits |
| research/data.py, configs/ticks.json, scripts/fetch.py | UTC ingestion, input hashes, development whitelist |
| strategies/signals.py | signals at row i use only bars through i−1 and current timestamp |
| backtests/risk.py, execution.py, evaluate.py | size, path, realized equity, selection and uncertainty |
| research/run.py, market.py | pipeline, sessions, FOMC and descriptive continuation |
| research/exits.py, crosscheck.py | exploratory paired outcomes, alignment and loss audits |
| configs/study.json, reports/, configs/reports.sha256 | experiment assumptions, outputs and immutable baseline |
| tests/test_core.py, tests/test_integration.py | invariants, ledger, time boundaries, generator and trace checks |
| src/AurumCheck.mq5, src/Aurum/Vectors.mqh | native regression test using two CC0 development sessions |
| configs/tester/ | flat, pullback, switch, managed, tick and partial test inputs |
| scripts/host.py, tests/host/ | compatibility build and deterministic platform stand-ins |
| scripts/compare.py, scripts/check_host.py | historical parity and isolated safety simulation |
| scripts/verify_trace.py | compare native decision CSV with the same broker M5 history |
| reports/integration/, configs/integration.sha256 | replay, prior statistics and numerical parity |

## Reproduce without this conversation

Start from a clean checkout. Use Linux x86-64, CPython 3.12, curl, G++ 14, 8 GB RAM or more,
and at least 5 GB available disk, plus 2 GB if building the offline ZIP. No account or API key is required. Use the exact
[commands in README](README.md). After installing the lock, run
`sh scripts/verify.sh` for the short path. Run
`sh scripts/reproduce.sh` for the full path. The latter fetches missing inputs,
replays simulations, runs diagnostics and checks 13 original and 3 integration output hashes.
Use [DATA_SPECIFICATION.md](DATA_SPECIFICATION.md) for licensing and recovery if a
URL changes. Keep raw data out of Git. The cache can be copied intact from another
verified machine. Do not disable the hash checks.

The simulation uses assumed USD contract, leverage, spread, fees, fills and annual
resets documented in BACKTESTING_PROTOCOL.md. No swap occurred by design in the
short intraday horizon. See KNOWN_ISSUES.md for remaining discrepancies.
Actual MT5 terminal behavior, trading costs and time zones are unvalidated.

## Packaging and offline recovery

The Git checkout contains the complete source, presets, derived candle data, small
regression fixture, tests, manifests and reports. The raw development quote files
and Linux wheels stay outside Git. A local archive built with scripts/pack.py
adds those files plus a REVISION marker. From a clean Git checkout with the
locked environment active and quotes cached, use

```bash
python -m pip download --only-binary=:all: --require-hashes -r requirements.lock --dest ../wheels
python -m scripts.pack ../wheels
(cd dist && sha256sum -c Aurum-2.00-offline.zip.sha256)
```

Extract the offline package and run from its Aurum folder on a compatible host

```bash
python3.12 -m venv .venv
. .venv/bin/activate
python -m pip install --no-index --find-links=wheels --only-binary=:all: --require-hashes -r requirements.lock
sh scripts/reproduce.sh
```

The verified cache avoids network transfers. The archive does not redistribute
MetaQuotes software, a compiler, system packages or the original all-years ZIP.
The standard Trade library comes from the installed MT5 distribution. Preserve
the CC BY attribution and licenses in DATA_SPECIFICATION.md and the wheels.

## Integration evidence

The compatibility build matched 10,462,664 signal cells against the frozen
reference on two overlapping sources. The 24 annual execution simulations used
146,424,684 quote records across three development years. The worst floating
drawdown was 9.499957%. Every active scenario lost money. Aggressive and
conservative Managed with tick protection produced the same outcome. This
confirms the current veto in the host only. See the new sections at the end of
TEST_RESULTS.md, RESEARCH_REPORT.md and KNOWN_ISSUES.md for scope.

## Independent phase sequence

1. Reproduce the baseline and archive logs. Load the EA in MetaEditor, record build
   and diagnostics, and fix compile issues without weakening tester-only guards.
   Verify Flat and rejected configurations first. Use VALIDATION_PROTOCOL.md.
2. Obtain an authorized broker history export for development years only. Record UTC
   offsets, tradable schedules, spreads, stop levels, commissions, leverage tiers,
   min lot, partial mode, tick size and trading costs. Build a versioned adapter.
3. Export decision traces in the tester. Compare the same symbol's H1 and M5 OHLC,
   eligibility, side, stop, target, cost and order timestamps row by row. Resolve
   differences before comparing P&L. Replay real ticks including stale data, skipped
   quotes and freeze levels, receipt delays, rejected and partial fills.
4. Validate the new floating-equity risk checks, ticket reconciliation and lockouts
   against MT5. Investigate restart persistence and deferred execution. Stress adverse gap
   tails, delayed stop changes, commissions and margin calls. Audit the reserve and
   rolling haircut separately. Keep the higher-risk calibration at zero.
5. Pre-register a small new hypothesis family. Investigate whether conditional
   post-entry movement can clear actual costs before optimizing exits. Test the
   weakness rule out of sample against the same entries. Add source-verified CPI
   and payroll windows. Only use depth features if licensed market depth exists.
6. Use expanding, purged time folds with multiple-testing adjustment, alternate
   venues and non-overlapping outcomes. Quantify dependence and tail uncertainty.
   A new hypothesis needs fresh evaluation because 2022–24 are now observed.
7. Require every [acceptance gate](ACCEPTANCE_CRITERIA.md). Freeze a qualifying
   model before a single independent 2025 evaluation. If no candidate qualifies,
   keep Flat and do not spend the holdout. No transition to real trading is in scope.
