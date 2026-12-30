"""Export FastAPI OpenAPI schema deterministically to ../contracts/openapi.json.

Usage (from server/):
    uv run python scripts/export_openapi.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

SERVER_ROOT = Path(__file__).resolve().parents[1]
REPO_ROOT = SERVER_ROOT.parent
OUTPUT_PATH = REPO_ROOT / "contracts" / "openapi.json"


def main() -> int:
    sys.path.insert(0, str(SERVER_ROOT))
    try:
        from app.main import app  # type: ignore[import-not-found]
    except ModuleNotFoundError as exc:
        print(
            "ERROR: Could not import `app.main:app`. "
            "Scaffold `server/app/main.py` first before exporting OpenAPI.",
            file=sys.stderr,
        )
        print(f"Details: {exc}", file=sys.stderr)
        return 1

    schema = app.openapi()
    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_text(
        json.dumps(schema, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    print(f"Exported OpenAPI schema to {OUTPUT_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
