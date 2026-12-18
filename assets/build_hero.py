#!/usr/bin/env python3
"""Build a minimal light/dark ASCII Hero SVG pair and social preview for make-smith."""

from __future__ import annotations

import os
import sys
from pathlib import Path


def _find_scripts_dir() -> Path:
    candidates = []
    if os.environ.get("HANDCRAFT_README_DIR"):
        candidates.append(Path(os.environ["HANDCRAFT_README_DIR"]) / "scripts")
    candidates.extend(
        [
            Path.home() / ".agents/skills/handcraft-readme/scripts",
            Path.home() / ".claude/skills/handcraft-readme/scripts",
            Path(__file__).resolve().parents[2] / "handcraft-readme/scripts",
        ]
    )
    for cand in candidates:
        if (cand / "ascii_hero.py").is_file():
            return cand
    raise FileNotFoundError(
        "Could not find handcraft-readme/scripts/ascii_hero.py. "
        "Set HANDCRAFT_README_DIR or install handcraft-readme globally."
    )


sys.path.insert(0, str(_find_scripts_dir()))

from ascii_hero import AsciiCanvas, make_palettes  # noqa: E402


def build() -> None:
    cols, rows = 57, 8
    canvas = AsciiCanvas(cols, rows)

    canvas.draw_wordmark(
        "MAKE-SMITH",
        style="ansi_shadow",
        role="ink",
        shadow_role="accent",
    )

    palettes = make_palettes(
        accent="#059669",
        dark_accent="#34d399",
    )

    out_dir = Path(__file__).resolve().parent
    light_path, dark_path, social_path = canvas.write_pair(
        out_dir=out_dir,
        prefix="hero",
        light_palette=palettes["light"],
        dark_palette=palettes["dark"],
        width=840,
        cell_ratio=1.8,
        pad_x=28.0,
        pad_y=18.0,
        label="make-smith",
        social_out=out_dir / "social-preview.svg",
        social_bg="#f6f5f2",
    )
    print(f"Wrote {light_path} ({light_path.stat().st_size} B)")
    print(f"Wrote {dark_path} ({dark_path.stat().st_size} B)")
    if social_path:
        print(f"Wrote {social_path} ({social_path.stat().st_size} B)")


if __name__ == "__main__":
    build()
