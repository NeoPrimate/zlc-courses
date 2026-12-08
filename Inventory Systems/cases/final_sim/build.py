"""Rebuild everything: run the seven notebooks (they rewrite assets/), then compile the documents in docs/.

    uv run build.py              # notebooks + PDFs
    uv run build.py --docs-only  # PDFs only, from the assets already in assets/

The notebooks read solved models from analysis/model_cache/, so no Gurobi licence is needed.
Delete that folder only if you change location_model.py or the data (re-solving needs a full
Gurobi licence: the model has about 41,000 variables).
"""

import sys
import time
from pathlib import Path

import nbformat
import typst
from nbclient import NotebookClient

ROOT = Path(__file__).resolve().parent
NOTEBOOKS = ["demand", "operations", "network", "plan_sim", "roll_sim", "location_model", "reconstruction", "report"]  # in this order: each writes its part of assets/
DOCS = ["summary", "reconstruction", "lessons_report", "milp_model", "actions_compare", "SCG_autopsy"]


def run_notebook(name: str) -> None:
    path = ROOT / "analysis" / f"{name}.ipynb"
    nb = nbformat.read(path, as_version=4)
    client = NotebookClient(nb, timeout=None, kernel_name="python3",
                            resources={"metadata": {"path": str(path.parent)}})  # run inside analysis/
    client.execute()
    nbformat.write(nb, path)


def compile_doc(name: str) -> None:
    src = ROOT / "docs" / f"{name}.typ"
    typst.compile(str(src), output=str(src.with_suffix(".pdf")), root=str(ROOT))


def main() -> None:
    steps = [] if "--docs-only" in sys.argv else [(f"notebook analysis/{n}.ipynb", run_notebook, n) for n in NOTEBOOKS]
    steps += [(f"document docs/{d}.pdf", compile_doc, d) for d in DOCS]
    for label, fn, arg in steps:
        t = time.time()
        print(f"{label} ...", end=" ", flush=True)
        fn(arg)
        print(f"done ({time.time() - t:.0f} s)")


if __name__ == "__main__":
    main()
