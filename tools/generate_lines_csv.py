#!/usr/bin/env python3
"""Generate game/text/lines.csv from docs/script.md (single source of truth).

Usage:
    python3 tools/generate_lines_csv.py
    python3 tools/generate_lines_csv.py --check
"""

from __future__ import annotations

import argparse
import csv
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT_MD = ROOT / "docs" / "script.md"
LINES_CSV = ROOT / "game" / "text" / "lines.csv"

LINE_ID_PATTERN = re.compile(r"^[a-z0-9]+_[a-z0-9_]+_\d{2}$")
FORBIDDEN_TERMS = ("dab tsog",)


def parse_script_md(md_path: Path) -> list[tuple[str, str]]:
    """Extract (line_id, text) rows from Markdown tables in docs/script.md."""
    entries: list[tuple[str, str]] = []
    seen_ids: set[str] = set()
    in_table = False
    headers: list[str] = []

    for lineno, raw_line in enumerate(md_path.read_text(encoding="utf-8").splitlines(), start=1):
        line = raw_line.strip()
        if not line.startswith("|"):
            in_table = False
            headers = []
            continue

        cells = [cell.strip() for cell in line.strip("|").split("|")]
        if not in_table:
            headers = [h.lower() for h in cells]
            in_table = True
            continue

        # Skip separator row (|---|---|...)
        if all(set(cell) <= {"-", ":", " "} for cell in cells):
            continue

        if "id" not in headers or "text" not in headers:
            continue

        id_idx = headers.index("id")
        text_idx = headers.index("text")
        if id_idx >= len(cells) or text_idx >= len(cells):
            continue

        line_id = cells[id_idx].strip("` ")
        text = cells[text_idx].strip()

        if not LINE_ID_PATTERN.match(line_id):
            raise ValueError(
                f"{md_path}:{lineno}: invalid line id '{line_id}' "
                "(expected <speaker>_<place>_NN)"
            )

        if line_id in seen_ids:
            raise ValueError(f"{md_path}:{lineno}: duplicate line id '{line_id}'")

        lowered = text.lower()
        for forbidden in FORBIDDEN_TERMS:
            if forbidden in lowered:
                raise ValueError(
                    f"{md_path}:{lineno}: forbidden term '{forbidden}' found in '{line_id}'"
                )

        seen_ids.add(line_id)
        entries.append((line_id, text))

    return entries


def format_csv(entries: list[tuple[str, str]]) -> str:
    """Format entries as Godot-compatible CSV (keys,en)."""
    from io import StringIO

    buf = StringIO()
    writer = csv.writer(buf, lineterminator="\n")
    writer.writerow(["keys", "en"])
    for line_id, text in entries:
        writer.writerow([line_id, text])
    return buf.getvalue()


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate game/text/lines.csv from docs/script.md")
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify game/text/lines.csv is up to date without modifying it.",
    )
    args = parser.parse_args()

    entries = parse_script_md(SCRIPT_MD)
    if not entries:
        print("ERROR: No dialogue entries found in docs/script.md", file=sys.stderr)
        return 1

    rendered = format_csv(entries)

    if args.check:
        if not LINES_CSV.exists():
            print(f"ERROR: {LINES_CSV} does not exist.", file=sys.stderr)
            return 1
        current = LINES_CSV.read_text(encoding="utf-8")
        if current != rendered:
            print(f"ERROR: {LINES_CSV} is out of date with {SCRIPT_MD}.", file=sys.stderr)
            return 1
        print(f"OK: {LINES_CSV} matches {SCRIPT_MD} ({len(entries)} entries).")
        return 0

    LINES_CSV.parent.mkdir(parents=True, exist_ok=True)
    LINES_CSV.write_text(rendered, encoding="utf-8")
    print(f"Generated {LINES_CSV} with {len(entries)} entries from {SCRIPT_MD}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
