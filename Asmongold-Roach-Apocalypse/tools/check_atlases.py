#!/usr/bin/env python3
"""Check committed atlas contracts without modifying project files."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
CELL = 128
SHEETS = {
    "player": (4, 2),
    "enemy": (4, 4),
    "environment": (8, 8),
}


def check(directory: Path) -> None:
    for name, (cols, rows) in SHEETS.items():
        path = directory / f"{name}_atlas.png"
        with Image.open(path) as image:
            image.load()
            expected = (cols * CELL, rows * CELL)
            if image.format != "PNG" or image.mode != "RGBA" or image.size != expected:
                raise ValueError(f"{path}: expected RGBA PNG {expected}, got "
                                 f"{image.format} {image.mode} {image.size}")
            alpha = image.getchannel("A")
            for row in range(rows):
                for col in range(cols):
                    cell = alpha.crop((col * CELL, row * CELL,
                                       (col + 1) * CELL, (row + 1) * CELL))
                    low, high = cell.getextrema()
                    if high == 0:
                        raise ValueError(f"{path}: empty cell ({col}, {row})")
                    if name in ("player", "enemy") and low != 0:
                        raise ValueError(f"{path}: no transparent pixels in cell ({col}, {row})")
            print(f"OK: {path.name} {expected}, {cols * rows} populated cells")


def check_generator() -> None:
    # Main's Pages job regenerates these assets. Detect drift without changing
    # the checkout, so a PR cannot accidentally ship art that main overwrites.
    with tempfile.TemporaryDirectory() as temp:
        sandbox = Path(temp)
        (sandbox / "tools").mkdir()
        generator = sandbox / "tools" / "build_atlases.py"
        shutil.copyfile(ROOT / "tools" / generator.name, generator)
        subprocess.run([sys.executable, str(generator)], check=True)
        hud = sandbox / "tools" / "build_hud.py"
        shutil.copyfile(ROOT / "tools" / hud.name, hud)
        subprocess.run([sys.executable, str(hud)], check=True)
        for filename in [f"{name}_atlas.png" for name in SHEETS] + ["hud.png"]:
            with Image.open(ROOT / "assets" / filename) as committed, Image.open(
                sandbox / "assets" / filename
            ) as regenerated:
                if (committed.size, committed.mode, committed.tobytes()) != (
                    regenerated.size, regenerated.mode, regenerated.tobytes()
                ):
                    raise ValueError(f"{filename}: generated pixels differ from committed "
                                     "art; update generator and PNGs together")
        print("OK: generator reproduces all committed atlas pixels")


if __name__ == "__main__":
    try:
        check(ROOT / "assets")
        check_generator()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Atlas validation failed: {error}")
