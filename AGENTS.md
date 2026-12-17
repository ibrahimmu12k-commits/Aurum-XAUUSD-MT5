# Guidance for contributors

- Keep M5 execution, fully closed H1 context and XAUUSD. Preserve both the tester guard and default Flat.
- Never obtain trading credentials or submit live or demo orders. No external executable downloads, external signal services or DLLs.
- Reserve 2025. No data-derived tuning, charts or strategy P&L from that partition. Never regenerate the frozen study in place to disguise a changed assumption.
- Run the commands in README.md at the root. Preserve configs/reports.sha256 as an audit baseline. Version new studies with new manifests and predeclared criteria.
- Test time boundaries, transaction costs, adverse execution, stop monotonicity, lot floors, broker rejections and duplicates. Distinguish static checks from compilation.
- Keep raw feeds, credentials, terminal profiles, local caches and account identifiers outside Git. Attribute data transformations and record any new dependency review.
- Update DECISIONS_LOG.md, KNOWN_ISSUES.md, TEST_RESULTS.md and HANDOVER.md with evidence and exact reproduction instructions for material changes.

## Aurum 2.00 review boundary

- Read CODE_REVIEW_GUIDE.md first. Preserve the two separate MQ5 programs.
- Keep all confirmation and emergency paths behind Laboratory(). Use one dedicated Strategy Tester pass. Preserve the 2015–24 UTC boundary and news coverage.
- Run sh scripts/verify.sh before a commit and sh scripts/reproduce.sh for behavioral changes. Require zero signal mismatches. Keep the two manifests independent.
- Edit generators for Priors, Vectors or tester sets. Rebuild with python -m scripts.evidence, scripts.fixture or scripts.presets respectively. Review cutoff dates and evidence independently before changing any allocation input.
- Never interpret a host run as a native MetaEditor compilation. Preserve the rejection of all current strategies. Do not include data/ticks, wheel caches, local ZIPs or unredacted terminal logs in Git.
