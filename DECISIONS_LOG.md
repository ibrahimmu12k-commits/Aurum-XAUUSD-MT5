# Decision record

| Stage | Observation | Decision |
|---|---|---|
| 1fafad8 | Changing hypotheses after viewing returns would bias selection | Freeze strategy family, years, controls, costs, selector, seed and abstention rule |
| Data audit | Daily feed returned HTTP 429, long candle archive contains flat slots | Use hashed CC0 archive and separately attributed CC BY quote reconstruction, veto stale context |
| 5101785 | Stops, partial exits and gaps depend on event order | Process quote crossings in original order, conservative OHLC collisions and no interpolation |
| c8280fb | No candidate qualified. Doubled synthetic spread stopped every entry | Preserve Flat. Add an explicitly exploratory fee and slippage stress on observed quotes |
| e5cb626 | Closed-equity stops crossed budget in 15 runs | Preserve historical evidence. Reserve 5% of each allowance in EA sizing for future tests |
| e5cb626 | Different exit schedules alter later entries | Add matched replay of 972 entries. Reconstruct full-precision prices from quotes to avoid rounded ledger boundary errors |
| Review | Faster exits and smaller losses in some comparisons did not establish positive expectancy | Reject deployment and all aggressive uplift. Leave 2025 sealed |
| Reproduction | All 13 report hashes matched a clean source checkout using the verified cache | Package the negative research result, tests and follow-up plan |

## Integrated release 2.00

| Review finding | Change | Verification |
|---|---|---|
| The old downloader requested an all-years archive | Ship only 2015–24 numeric arrays, remove that request and hash the new container | All original output hashes preserved |
| Earlier sizing used a constant evidence return | Generate priors from 2022–23 for 2024 only, combine with rolling net risk returns | No observed model passes. Positive branch tested on isolated fixtures |
| One-lot quote could violate minimum or maximum contract conditions | Estimate at broker minimum, floor, recalculate, leave stressed equity headroom | Multiple lot steps, low margin and size limits tested |
| Initial ticket selection could lose track of late or partial fills | Verify stable ID, ticket and protection, sweep matching residuals after a halt | Lost acknowledgment, partial, changed stop, delayed fill and retry scenarios |
| Per-term divisions could shift decisions at floating thresholds | Use matched summation order for 8 and 12 terms | 10,462,664 matching signal comparisons |
| Ambiguous gold symbol substrings and incomplete quote checks | Check base, quote, chart mode, market flags and full millisecond delay | Reject misleading symbol, stale/reversed time and late quotes |
| Test platform unavailable | Keep native deterministic check and CSV verifier, use local compatibility harness for current evidence | Record native compilation and fill parity as open gates |
| Public source and local reproduction have different size needs | Maintain a local offline archive builder and verified public manifests | No original all-years archive, terminal profile, trading secrets or binary EA in the package |
