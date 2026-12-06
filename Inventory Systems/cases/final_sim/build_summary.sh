#!/usr/bin/env bash
# Rebuild summary.pdf: rerun the three notebooks (they rewrite summary_assets/), then compile.
# location_model.ipynb reuses solves cached in .model_cache/. If location_model.py or the
# demand data changed, delete that folder first so every model is solved again.
set -euo pipefail
cd "$(dirname "$0")"
for nb in demand network location_model; do
  echo "Running $nb.ipynb"
  uv run --with nbconvert --with ipykernel jupyter nbconvert --to notebook --execute --inplace \
    --ExecutePreprocessor.timeout=-1 "$nb.ipynb"
done
typst compile summary.typ
echo "Wrote summary.pdf"
