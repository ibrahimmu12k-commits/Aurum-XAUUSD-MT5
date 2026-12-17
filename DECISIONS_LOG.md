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
