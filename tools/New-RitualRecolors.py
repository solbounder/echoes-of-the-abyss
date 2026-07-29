#!/usr/bin/env python3
"""Deterministic recolor tool for the Resonance Chamber sprite set.

Every ritual sprite is a recolor of a sheet that Echoes of the Abyss already
vendors under ``Content/Object``.  No new pixel art is authored: the tool
remaps each source pixel's luminance onto a per-rarity three-stop ramp and
leaves alpha, image dimensions, frame geometry and animation timing untouched.

A ``.dir`` sheet is ``[int64 png_byte_length][png bytes][trailing metadata]``.
The trailing block carries the frame rects and durations.  Because a recolor
never changes the image dimensions, that block stays byte-identical and is
copied through verbatim - the recolor cannot corrupt frame timing.

Run from the repository root:

    python tools/New-RitualRecolors.py
    python tools/New-RitualRecolors.py --check   # verify, write nothing

``--check`` re-derives every output and fails if a committed file differs, so
CI can prove the sheets still match their pinned sources.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import struct
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover - dependency guidance only
    sys.exit("Pillow is required: pip install Pillow")

REPO_ROOT = Path(__file__).resolve().parents[1]
OBJECT_DIR = REPO_ROOT / "quest" / "Echoes_of_the_Abyss" / "Content" / "Object"
MANIFEST_PATH = REPO_ROOT / "tools" / "ritual-recolors.json"

PREFIX = "eota_res_"

# Three-stop ramps: shadow, mid, highlight.  These are the same rarity colours
# the recruitment odds screen uses, so the chamber and the menu agree.
RAMPS = {
    # Dormant sits in the host cave's shadow family, not in a cold blue that
    # reads as plastic against warm rock.
    "dormant":   ("#1C2A26", "#2E4038", "#445C50"),
    "common":    ("#4A5464", "#8E9AAC", "#C8D0DC"),
    "uncommon":  ("#1E5A32", "#3FA85C", "#6FE07A"),
    "rare":      ("#12406E", "#2E82C8", "#5AB4FF"),
    "epic":      ("#3A1264", "#7A34B4", "#B96BFF"),
    "mythic":    ("#6E4A08", "#D19A1C", "#FFD34A"),
}

# Mythic reads as gold with a white-hot core; every other tier tops out at its
# own highlight.  ``core`` lifts the brightest decile toward white.
CORE_LIFT = {"mythic": 0.75, "epic": 0.25}

ALL_TIERS = ("dormant", "common", "uncommon", "rare", "epic", "mythic")
LIT_TIERS = ("common", "uncommon", "rare", "epic", "mythic")

# role -> (source sheet, tiers to generate, notes)
ROLES = {
    # Faceted crystal shard with three inlaid glow points.  MC.dir was tried
    # first and reads as a smooth hooded lump at native size; MM's facets and
    # inlays are what make it read as a crystal rather than a rock.
    "pillar":    ("MM.dir", ALL_TIERS),
    # Stacked stone with a lit crystal cap: the centre altar.
    "altar":     ("DR.dir", ALL_TIERS),
    # Small hot core over the altar.  mv_moon.dir was tried first: it is a
    # fully opaque 60px sphere with a hard rim, so it reads as a ball rather
    # than as light.  A small intense point under a wide soft bloom is the
    # combination that reads as energy.
    "orb":       ("bs_lightball.dir", ALL_TIERS),
    # Soft radial falloff: pillar bloom and the floor light pool.
    "halo":      ("dsc_light.dir", ALL_TIERS),
    # Hairline arc between adjacent pillars (epic).
    "arc_thin":  ("tm_thunder_5.dir", ("epic", "mythic")),
    # Heavy arc (mythic).
    "arc_heavy": ("tm_thunder_1.dir", ("epic", "mythic")),
    # Small burst puffs for the reveal.
    "burst":     ("ps_bubble.dir", ("common", "mythic")),
}


def parse_hex(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))  # type: ignore[return-value]


def read_dir(path: Path) -> tuple[bytes, bytes]:
    """Return (png_bytes, trailing_metadata)."""
    raw = path.read_bytes()
    if len(raw) < 8:
        raise ValueError(f"{path.name}: too short to be a .dir sheet")
    length = struct.unpack("<Q", raw[:8])[0]
    if 8 + length > len(raw):
        raise ValueError(f"{path.name}: declared PNG length exceeds file size")
    png = raw[8:8 + length]
    if png[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path.name}: payload is not a PNG")
    return png, raw[8 + length:]


def write_dir(path: Path, png: bytes, tail: bytes) -> bytes:
    blob = struct.pack("<Q", len(png)) + png + tail
    path.write_bytes(blob)
    return blob


def encode_png(image: Image.Image) -> bytes:
    buffer = io.BytesIO()
    # optimize=True keeps the tool deterministic across runs and Pillow builds
    # that would otherwise pick different filter heuristics.
    image.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def recolor(png: bytes, tier: str) -> bytes:
    image = Image.open(io.BytesIO(png)).convert("RGBA")
    pixels = image.load()
    width, height = image.size

    shadow, mid, highlight = (parse_hex(c) for c in RAMPS[tier])
    lift = CORE_LIFT.get(tier, 0.0)

    # Normalize against the sheet's own luminance range so a dim source and a
    # bright source both use the full ramp.
    low, high = 255.0, 0.0
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            low = min(low, lum)
            high = max(high, lum)
    span = max(high - low, 1.0)

    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            t = (0.299 * r + 0.587 * g + 0.114 * b - low) / span
            t = min(max(t, 0.0), 1.0)
            if t < 0.5:
                k = t * 2.0
                out = [shadow[i] + (mid[i] - shadow[i]) * k for i in range(3)]
            else:
                k = (t - 0.5) * 2.0
                out = [mid[i] + (highlight[i] - mid[i]) * k for i in range(3)]
            if lift > 0.0 and t > 0.9:
                k = (t - 0.9) / 0.1 * lift
                out = [out[i] + (255 - out[i]) * k for i in range(3)]
            pixels[x, y] = (
                int(round(out[0])), int(round(out[1])), int(round(out[2])), a)

    return encode_png(image)


def build(check_only: bool) -> int:
    if not OBJECT_DIR.is_dir():
        sys.exit(f"content directory not found: {OBJECT_DIR}")

    entries = []
    failures = []

    for role, (source_name, tiers) in sorted(ROLES.items()):
        source_path = OBJECT_DIR / source_name
        if not source_path.is_file():
            sys.exit(f"pinned source sheet is missing: {source_path}")
        png, tail = read_dir(source_path)
        source_sha = hashlib.sha256(source_path.read_bytes()).hexdigest().upper()
        image = Image.open(io.BytesIO(png))

        for tier in tiers:
            out_name = f"{PREFIX}{role}_{tier}.dir"
            out_path = OBJECT_DIR / out_name
            blob = struct.pack("<Q", 0)  # placeholder, replaced below
            recolored = recolor(png, tier)
            blob = struct.pack("<Q", len(recolored)) + recolored + tail
            out_sha = hashlib.sha256(blob).hexdigest().upper()

            if check_only:
                if not out_path.is_file():
                    failures.append(f"{out_name}: missing")
                elif hashlib.sha256(
                        out_path.read_bytes()).hexdigest().upper() != out_sha:
                    failures.append(f"{out_name}: content differs from source")
            else:
                out_path.write_bytes(blob)

            entries.append({
                "Output": out_name,
                "Role": role,
                "Tier": tier,
                "Source": source_name,
                "SourceSHA256": source_sha,
                "OutputSHA256": out_sha,
                "Size": f"{image.width}x{image.height}",
                "TailBytes": len(tail),
            })

    # Anything matching the generated prefix that the manifest does not claim is
    # a leftover from a role that was dropped. Those files ship in the release
    # ZIP and are never referenced, so the tool treats them as an error rather
    # than as harmless clutter.
    expected = {entry["Output"] for entry in entries}
    orphans = sorted(
        path.name for path in OBJECT_DIR.glob(f"{PREFIX}*.dir")
        if path.name not in expected)
    for orphan in orphans:
        if check_only:
            failures.append(f"{orphan}: not in the manifest (dropped role?)")
        else:
            (OBJECT_DIR / orphan).unlink()
            print(f"pruned {orphan}")

    manifest = {
        "Tool": "tools/New-RitualRecolors.py",
        "Transform": (
            "deterministic luminance-to-palette remap; dimensions, alpha, "
            "frame geometry and timing metadata unchanged"),
        "Ramps": RAMPS,
        "CoreLift": CORE_LIFT,
        "Entries": entries,
    }

    if check_only:
        if MANIFEST_PATH.is_file():
            committed = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
            if committed.get("Entries") != entries:
                failures.append("ritual-recolors.json: manifest is stale")
        else:
            failures.append("ritual-recolors.json: missing")
        for failure in failures:
            print(f"FAIL {failure}")
        print(f"checked {len(entries)} sheets, {len(failures)} failure(s)")
        return 1 if failures else 0

    MANIFEST_PATH.write_text(
        json.dumps(manifest, indent=2, sort_keys=False) + "\n", encoding="utf-8")
    for entry in entries:
        print(f"{entry['Output']:<34} {entry['Size']:>9}  "
              f"tail={entry['TailBytes']:<6} {entry['OutputSHA256'][:16]}")
    print(f"\nwrote {len(entries)} sheets and {MANIFEST_PATH.name}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="verify committed sheets without writing")
    args = parser.parse_args()
    return build(args.check)


if __name__ == "__main__":
    raise SystemExit(main())
