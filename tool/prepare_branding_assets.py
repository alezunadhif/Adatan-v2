#!/usr/bin/env python3
"""Derive the launcher-icon, splash and in-app brand assets from a master logo.

    python3 tool/prepare_branding_assets.py [source.png]

Reads  assets/images/logo_arab.png   (opaque artwork on a light background)
Writes assets/images/logo_mark.png    - background keyed out, cropped, padded
                                          into the adaptive-icon safe zone
       assets/images/logo_legacy.png  - the mark composited on #F8FAFC
       assets/images/logo_appbar.png  - tightly cropped transparent mark for
                                          in-app use (top bar)

Why the master cannot be used directly:

* its background is opaque, so as an adaptive-icon foreground it would paint
  its own near-white over the #F8FAFC background layer, as the Android 12
  splash icon it would show a square edge, and in the app bar it would carry a
  rectangle of slightly-off surface colour;
* the artwork fills only part of the canvas, so after the adaptive mask crops
  to the inner 66dp safe zone the mark reads as tiny.

Keying by colour distance is safe here because every surface the mark is placed
on is light (#F8FAFC, or the app bar's #F8F9FF), so a light pixel inside the
artwork becoming transparent is visually indistinguishable from the original.
"""

from __future__ import annotations

import sys
from pathlib import Path

try:
    from PIL import Image, ImageChops
except ImportError:  # pragma: no cover
    sys.exit("Pillow is required: pip install Pillow")

ROOT = Path(__file__).resolve().parent.parent
IMAGES = ROOT / "assets" / "images"

DEFAULT_SOURCE = IMAGES / "logo_arab.png"
MARK = IMAGES / "logo_mark.png"
LEGACY = IMAGES / "logo_legacy.png"
APPBAR = IMAGES / "logo_appbar.png"

# Max per-channel distance from the sampled background. Below KEY_LO is fully
# transparent, above KEY_HI fully opaque, and in between a linear ramp keeps
# anti-aliased edges soft instead of jagged.
KEY_LO = 10
KEY_HI = 30

CANVAS = 1024
# The mark's larger dimension as a fraction of the canvas. Android's adaptive
# icon keeps only the inner 66dp of a 108dp canvas, so 0.60 leaves margin.
INSET_FRACTION = 0.60

# Height of the exported in-app mark. Rendered at ~26 logical pixels, so this
# leaves headroom for 3x displays without carrying a full-size bitmap.
APPBAR_HEIGHT = 256
# Breathing room around the tight crop, as a fraction of the content height,
# so nothing kisses the edge when the image is scaled.
APPBAR_PAD = 0.06


def key_out_background(image: Image.Image, background: tuple[int, int, int]) -> Image.Image:
    """Return `image` with background-coloured pixels made transparent."""
    red, green, blue = image.split()

    def distance(channel: Image.Image, value: int) -> Image.Image:
        return ImageChops.difference(channel, Image.new("L", image.size, value))

    delta = ImageChops.lighter(
        ImageChops.lighter(
            distance(red, background[0]), distance(green, background[1])
        ),
        distance(blue, background[2]),
    )
    span = KEY_HI - KEY_LO
    alpha = delta.point(
        lambda v: 0 if v <= KEY_LO else (255 if v >= KEY_HI else round((v - KEY_LO) * 255 / span))
    )
    keyed = image.copy()
    keyed.putalpha(alpha)
    return keyed


def main(argv: list[str]) -> int:
    source = Path(argv[1]) if len(argv) > 1 else DEFAULT_SOURCE
    if not source.is_absolute():
        source = ROOT / source
    if not source.exists():
        sys.exit(f"missing source artwork: {source}")

    master = Image.open(source).convert("RGB")
    # The border is uniform, so any corner pixel is the background.
    background = master.load()[0, 0]
    keyed = key_out_background(master, background)
    content = keyed.crop(keyed.getbbox())

    # ---- launcher icon / splash: square, mark inside the adaptive safe zone
    scale = (CANVAS * INSET_FRACTION) / max(content.size)
    scaled = content.resize(
        (max(1, round(content.width * scale)), max(1, round(content.height * scale))),
        Image.LANCZOS,
    )
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.paste(
        scaled,
        ((CANVAS - scaled.width) // 2, (CANVAS - scaled.height) // 2),
        scaled,
    )
    canvas.save(MARK)

    legacy = Image.new("RGB", (CANVAS, CANVAS), (0xF8, 0xFA, 0xFC))
    legacy.paste(canvas, (0, 0), canvas)
    legacy.save(LEGACY)

    # ---- in-app brand mark: tight crop plus a hair of padding
    app_scale = APPBAR_HEIGHT / content.height
    app_content = content.resize(
        (max(1, round(content.width * app_scale)), APPBAR_HEIGHT), Image.LANCZOS
    )
    pad_x = round(app_content.width * APPBAR_PAD)
    pad_y = round(APPBAR_HEIGHT * APPBAR_PAD)
    app_mark = Image.new(
        "RGBA", (app_content.width + 2 * pad_x, APPBAR_HEIGHT + 2 * pad_y), (0, 0, 0, 0)
    )
    app_mark.paste(app_content, (pad_x, pad_y), app_content)
    app_mark.save(APPBAR)

    rel = {path: str(path.relative_to(ROOT)) for path in (MARK, LEGACY, APPBAR)}
    print(
        f"source           {source.relative_to(ROOT)}  "
        f"bg #{background[0]:02x}{background[1]:02x}{background[2]:02x}"
    )
    print(f"wrote {rel[MARK]:33} {CANVAS}x{CANVAS} RGBA, content {scaled.size}")
    print(f"wrote {rel[LEGACY]:33} {CANVAS}x{CANVAS} RGB on #F8FAFC")
    print(f"wrote {rel[APPBAR]:33} {app_mark.size[0]}x{app_mark.size[1]} RGBA")

    for line in _write_notification_icons(content):
        print(line)
    return 0


# Android notification small icons must be a monochrome alpha mask: the system
# tints the opaque pixels and ignores colour. Sizes are 24dp at each density.
_NOTIFICATION_ICON_SIZES: dict[str, int] = {
    "mdpi": 24,
    "hdpi": 36,
    "xhdpi": 48,
    "xxhdpi": 72,
    "xxxhdpi": 96,
}


def _write_notification_icons(content: Image.Image) -> list[str]:
    """Write `ic_stat_adatan.png` as a white silhouette per density."""
    written: list[str] = []
    for density, size in _NOTIFICATION_ICON_SIZES.items():
        # Notifications render square; fit the wide mark inside a square box
        # with the same breathing room the app bar uses.
        box = round(size * 0.9)
        scale = box / max(content.size)
        mark = content.resize(
            (
                max(1, round(content.width * scale)),
                max(1, round(content.height * scale)),
            ),
            Image.LANCZOS,
        )
        # White silhouette: keep the keyed alpha, drop the colour.
        silhouette = Image.new("RGBA", mark.size, (255, 255, 255, 0))
        silhouette.putalpha(mark.getchannel("A"))

        canvas = Image.new("RGBA", (size, size), (255, 255, 255, 0))
        canvas.paste(
            silhouette,
            ((size - mark.width) // 2, (size - mark.height) // 2),
            silhouette,
        )
        target = (
            ROOT
            / "android"
            / "app"
            / "src"
            / "main"
            / "res"
            / f"drawable-{density}"
            / "ic_stat_adatan.png"
        )
        target.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(target)
        written.append(
            f"wrote {target.relative_to(ROOT)}  {size}x{size} RGBA"
        )
    return written


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
