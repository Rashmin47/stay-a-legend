#!/usr/bin/env python3
"""Create a placeholder PNG at an asset's FINAL path (CLAUDE.md asset rule).

Usage:
  tools/placeholder.py assets/art/props/prop_rock_01.png 128x128 MOUNTAIN_INDIGO [--shape ellipse|rect]

Draws a flat palette-colored shape with an Outline Ink border on a transparent canvas.
Never overwrites an existing file (real art wins). Add the row to assets/ASSETS.md
with Status "placeholder".
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw

PALETTE = {  # ART_STYLE.md §2
    "SNOW_WHITE": "#F4F8FB", "GLACIER_BLUE": "#BFD8E8", "ICE_SHADOW": "#7FA6C4",
    "MOUNTAIN_INDIGO": "#3A4E6E", "NIGHT_BLUE": "#1B2A41", "TEAHOUSE_AMBER": "#FFB347",
    "PRAYER_FLAG_RED": "#D64545", "MOUNTAIN_GOLD": "#E8B84A", "PINE_GREEN": "#3F6B5A",
    "YETI_FUR": "#E6E9EC", "OUTLINE_INK": "#2B2F3A",
}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("path")
    parser.add_argument("size", help="WIDTHxHEIGHT, e.g. 128x96")
    parser.add_argument("color", choices=sorted(PALETTE))
    parser.add_argument("--shape", choices=["ellipse", "rect"], default="ellipse")
    args = parser.parse_args()

    if os.path.exists(args.path):
        sys.exit(f"placeholder.py: {args.path} exists, not overwriting")
    width, height = (int(v) for v in args.size.lower().split("x"))
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    box = (2, 2, width - 3, height - 3)
    outline_width = max(2, min(width, height) // 32)
    if args.shape == "ellipse":
        draw.ellipse(box, fill=PALETTE[args.color], outline=PALETTE["OUTLINE_INK"], width=outline_width)
    else:
        draw.rounded_rectangle(box, radius=min(width, height) // 8, fill=PALETTE[args.color],
                               outline=PALETTE["OUTLINE_INK"], width=outline_width)
    os.makedirs(os.path.dirname(args.path) or ".", exist_ok=True)
    img.save(args.path, optimize=True)
    print(f"{args.path}: {width}x{height} {args.color} {args.shape} placeholder")


if __name__ == "__main__":
    main()
