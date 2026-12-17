#!/bin/sh
# Run from project root inside the locked Python environment.
set -eu
python -m pip check
python scripts/fetch.py
python -m research.run
python -m research.exits
python -m research.crosscheck
python -m unittest discover -s tests -v
sha256sum -c configs/reports.sha256
python -m scripts.compare
sh scripts/verify.sh
