#!/bin/sh
# Run inside the locked environment, at the project root.
set -eu
python -m pip check
python -m scripts.presets --check
python -m scripts.evidence --check
python -m scripts.fixture --check
python -m unittest discover -s tests -v
python -m scripts.check_host
sha256sum -c configs/reports.sha256
sha256sum -c configs/integration.sha256
