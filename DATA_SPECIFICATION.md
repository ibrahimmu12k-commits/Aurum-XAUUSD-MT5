# Data contract and provenance

## Development candles

[rescoto, Gold Spot XAUUSD 5 Minute OHLC Candles, v1](https://www.kaggle.com/datasets/rescoto/gold-spot-xauusd-5-minute-ohlc-candles)
is marked CC0 on Kaggle. The ZIP SHA-256 is
`fc6e4f31e57a27dd3c00e3359ff39c7b11e59a0b5094efddc15fd5c215a4f124`.
The vendor says UTC open time and supplies no quote-side identification. Treat prices as
a midpoint proxy with synthetic spread. The archive is reverse chronological. Stream only
date prefixes in [2015,2025) into numeric analysis and reverse to ascending order.
The original stage-one download included sealed rows in the compressed archive. No 2025 price
was used for analysis. The original archive header and latest 2026 rows were inspected
for schema, so 2026 is excluded and has no holdout status.

The UTC grid has 1,051,488 rows, 576 missing slots in two gaps in 2018 and 343,077 zero
ranges despite the provider's description. A flat price may be real or padded. Keep
the grid and veto any completed zero-range bar in context. Filtering the current bar
by its eventual high/low would leak the future. Active-session descriptions exclude
zero ranges. Gap counts include ordinary closures. Never forward-fill an executable quote.

## Quotes and attribution

Silva, C. (2026). [XAU/USD Tick Data (May 2021 – May 2026)](https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks).
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Changes include partition selection,
bid aggregation, spread statistics, simulated transactions and derived performance.
Provider describes a reconstructed broker feed. Origin, exact broker and tradability
are unverified. Attribution does not imply endorsement.

Revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`. The 113 SHA-256 hashes in
configs/ticks.json cover May 24, 2021 through December 2024 only. Parquet timestamp
is naive milliseconds interpreted as UTC per the publisher. Require chronological
time, correct year, no nulls and finite ask > bid > 0. Equal milliseconds and duplicate
quotes are counted. Invalid prices are excluded and reported. Use [t,t+300s) bid
OHLC and retain original quote indices. No order-flow inference from indicative sizes.

## Obtaining data and extending to a broker

Release 2.00 ships a derived, ascending development-only structured array in
`data/development.npz`, key bars, fields t (UTC epoch seconds), o, h, l, c (USD).
It was produced with the original loader from commit a4e2a6a and NumPy
savez_compressed. No sealed rows are present. The SHA-256 in scripts/fetch.py
is checked before loading without pickle. Restore this file from Git if needed.
Run `python scripts/fetch.py` to obtain just the 113 authorized quote partitions.
The old all-years ZIP is unnecessary and must stay out of the release. Never
substitute a different vendor version or bypass a failed digest.
The Dukascopy public feed returned HTTP 429. We did not retry around that limit.

For a broker study export M5, H1 and ticks from MT5 Symbols history in a development
profile without account credentials. Preserve broker time, UTC conversion rules by
date, bid, ask, millisecond sequence, flags, tick size/value, stops/freeze levels,
min/step/max volume, leverage tiers, currency, trading calendar, commissions and
rollover. Record export build and SHA-256. Audit crossed markets, missing sessions,
bar construction and daylight-saving transitions before admitting a new adapter.
Do not silently substitute another venue. No broker-specific adapter is validated here.
