# Branding assets

| file | role | bundled into the app? |
|---|---|---|
| `logo_arab.png` | **the active master artwork** (1254x1254, opaque, background `#F3F8FC`) | no |
| `logo.png` | earlier master artwork (1254x1254, opaque, background `#F4F9FC`). Kept as an artwork source only. | no |
| `logo_mark.png` | derived: background keyed to transparency, cropped, padded into the adaptive-icon safe zone (1024x1024 RGBA, mark at 60% of the canvas) — launcher icon foreground and splash icon | no |
| `logo_legacy.png` | derived: `logo_mark.png` composited on `#F8FAFC` (1024x1024 RGB) — legacy launcher icon | no |
| `logo_appbar.png` | derived: tightly cropped transparent mark (427x286 RGBA) — the in-app brand mark in the top bar | **yes** |

`prepare_branding_assets.py` also writes
`android/app/src/main/res/drawable-<density>/ic_stat_adatan.png` — the Android
notification small icon. Android requires that one to be a **monochrome alpha
mask** (the system tints the opaque pixels and ignores colour), so it is emitted
as a pure white silhouette at 24/36/48/72/96 px. Passing the coloured logo would
render as a white blob.

Only `logo_appbar.png` is declared under `flutter: assets:`. The launcher-icon and
splash generators read their inputs from disk at build-config time, so the
masters and the square marks never need to ship inside the APK.

## Why the derived assets exist

The masters cannot be fed straight to the tooling:

- Their background is opaque. As an adaptive-icon foreground the master would
  paint its own near-white over the `#F8FAFC` background layer, as the Android
  12 splash icon it would show a square edge, and in the app bar it would carry
  a rectangle of slightly-off surface colour (`#F3F8FC` against the bar's
  `#F8F9FF`).
- The artwork occupies only ~56% x 38% of the canvas. After the adaptive mask
  crops to the inner 66dp safe zone the mark would read as tiny.

`logo_mark.png` fixes both: the background is keyed out, the artwork is cropped,
and the result is centred in a square canvas at 60% width so it lands inside the
safe zone. Setting `adaptive_icon_foreground_inset: 0` is then correct — the
default inset of 16 would pad it a second time.

`logo_appbar.png` is the same keying without the square padding, because the top
bar wants a tight mark next to the wordmark.

`AppTheme.logoAspectRatio` in `lib/core/theme/app_theme.dart` mirrors the
exported aspect (427/286). Update it if the export size changes: the app bar
sizes the logo box from it so the wordmark does not jump once the image decodes.

## Regenerating

```sh
# after replacing logo_arab.png (or pass another source as an argument)
python3 tool/prepare_branding_assets.py
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The keying threshold is `LO=10, HI=30` on the max per-channel distance from the
sampled corner colour, which keeps a smooth ramp so anti-aliased edges stay
soft. Verified against the master: mean per-channel delta 1.55, with only 0.25%
of pixels (the anti-aliased edges) changed by more than 8 levels. The script is
deterministic — re-running it reproduces byte-identical output.
