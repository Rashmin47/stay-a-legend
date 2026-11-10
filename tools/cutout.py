#!/usr/bin/env python3
"""Cut out #FF00FF backgrounds, trim, and scale a family of poses (ART_PROMPTS.md §7).

Usage:
  tools/cutout.py --height 192 --out assets/art/characters SRC_idle.png SRC_sneak.png ...

- The FIRST file is the reference pose: it is scaled so its content is --height px tall
  (minus padding). Every other file gets the SAME scale, so poses keep relative size.
- Output keeps the source file name, RGBA, tight crop with --pad px padding,
  content anchored bottom-center (feet at the bottom).
- Background removal: "magenta-ness" m = min(R, B) - G. Palette colors all have m <= 0,
  so m >= --hi becomes transparent, m between --lo and --hi becomes partly transparent
  and is un-blended from magenta (removes pink fringe).
  Caveat: strong pinks inside a sprite (m > --lo) would also fade. Raise --lo if needed.
Keep originals outside the project (e.g. ../stay-a-legend-art_source/).
"""
import argparse
import os
import sys

from PIL import Image

KEY = (255, 0, 255)


def key_out(img: Image.Image, lo: int, hi: int) -> Image.Image:
    src = img.convert("RGBA")  # Keeps any transparency the source already has.
    out = Image.new("RGBA", src.size)
    pixels_in = src.load()
    pixels_out = out.load()
    width, height = src.size
    span = float(hi - lo)
    for y in range(height):
        for x in range(width):
            r, g, b, a0 = pixels_in[x, y]
            if a0 == 0:
                pixels_out[x, y] = (0, 0, 0, 0)
                continue
            m = min(r, b) - g
            if m <= lo:
                pixels_out[x, y] = (r, g, b, a0)
                continue
            if m >= hi:
                pixels_out[x, y] = (0, 0, 0, 0)
                continue
            a = 1.0 - (m - lo) / span
            # Un-blend: pixel = a * color + (1 - a) * KEY  ->  color = (pixel - (1 - a) * KEY) / a
            rr = (r - (1.0 - a) * KEY[0]) / a
            gg = (g - (1.0 - a) * KEY[1]) / a
            bb = (b - (1.0 - a) * KEY[2]) / a
            pixels_out[x, y] = (
                max(0, min(255, int(rr))),
                max(0, min(255, int(gg))),
                max(0, min(255, int(bb))),
                int(a * a0),
            )
    return out


def content_box(img: Image.Image) -> tuple:
    alpha = img.getchannel("A").point(lambda v: 255 if v > 8 else 0)
    box = alpha.getbbox()
    if box is None:
        sys.exit("cutout.py: image is empty after keying (wrong background color?)")
    return box


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+")
    parser.add_argument("--height", type=int, required=True, help="output height of the reference pose, px")
    parser.add_argument("--out", required=True, help="output folder inside the project")
    parser.add_argument("--pad", type=int, default=2)
    parser.add_argument("--lo", type=int, default=60)
    parser.add_argument("--hi", type=int, default=180)
    args = parser.parse_args()

    os.makedirs(args.out, exist_ok=True)
    scale = None
    for path in args.files:
        keyed = key_out(Image.open(path), args.lo, args.hi)
        box = content_box(keyed)
        cropped = keyed.crop(box)
        if scale is None:
            scale = (args.height - 2 * args.pad) / cropped.height
        size = (max(1, round(cropped.width * scale)), max(1, round(cropped.height * scale)))
        # Resize premultiplied ("RGBa") so transparent edges don't go dark.
        small = cropped.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        canvas = Image.new("RGBA", (size[0] + 2 * args.pad, size[1] + 2 * args.pad), (0, 0, 0, 0))
        canvas.paste(small, (args.pad, args.pad))
        target = os.path.join(args.out, os.path.basename(path))
        canvas.save(target, optimize=True)
        print(f"{target}: content {cropped.width}x{cropped.height} src px -> {canvas.width}x{canvas.height} "
              f"(scale {scale:.4f}), {os.path.getsize(target) // 1024} KB")


if __name__ == "__main__":
    main()
