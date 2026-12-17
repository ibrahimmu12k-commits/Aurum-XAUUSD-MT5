# Inputs for 2.00

The checked-in development.npz is a derived CC0 candle subset covering 2015–24.
Run `python scripts/fetch.py` from the checkout root to verify it and fetch
missing 2021–24 quote partitions. The 113 Parquet files are stored under ticks/
and excluded from Git. No all-years archive is needed. See
[provenance](../DATA_SPECIFICATION.md) for licensing and temporal boundaries.
