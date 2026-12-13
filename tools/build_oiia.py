"""Cuts the spinning cat of the OIIA pack out of a green-screen video.

  python tools/build_oiia.py <video> [--first 7] [--count 16] [--stand 70] [--preview out.png]

Takes --count consecutive frames from frame --first on (the source spins about
one turn every 5 frames, so 16 frames hold three turns and loop without a
jump), keys out the green, crops all frames to the cat's common bounding box,
pads it square, scales each to 128 x 128 and packs them 4 x 4 into
textures/oiia.tga (512 x 512, reading order). Bubble.lua plays them as a
flipbook. Frame --stand, where the cat stands still facing the camera between
its spins, goes to textures/oiia-stand.tga (128 x 128, same crop, so it sits
where the spinning cat does); Streak.lua shows it now and then. --preview also
writes both on a gray background to check the keying by eye.

Source (not freely licensed, credited in CREDITS.md, removed on request):
"Green Screen Spinning Cat Meme | OIIAIOIIIAI Meme", Yadro Green Screen,
https://youtu.be/I68Ehtbu84M. Needs ffmpeg and Pillow.
"""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "textures" / "oiia.tga"
STAND_OUT = ROOT / "textures" / "oiia-stand.tga"
CELL = 128
COLS = 4
# ffmpeg chromakey: pure green, with a soft edge, then the green spill on the
# fur's rim pulled back to neutral.
KEY = "chromakey=0x00ff00:0.28:0.08,despill=type=green"


def frames(video, first, count, work):
    work.mkdir(parents=True, exist_ok=True)
    pattern = work / "f%03d.png"
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-i", str(video),
        "-vf", f"select='between(n\\,{first}\\,{first + count - 1})',{KEY},format=rgba",
        "-fps_mode", "passthrough", str(pattern),
    ], check=True)
    files = sorted(work.glob("f*.png"))
    if len(files) != count:
        sys.exit(f"expected {count} frames, got {len(files)}")
    return [Image.open(f).convert("RGBA") for f in files]


def clean(img):
    """Drops the faint leftovers of the key, so the bounding box is the cat's."""
    alpha = img.getchannel("A").point(lambda a: 0 if a < 40 else a)
    img.putalpha(alpha)
    return img


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("video", type=Path)
    parser.add_argument("--first", type=int, default=7)
    parser.add_argument("--count", type=int, default=16)
    parser.add_argument("--stand", type=int, default=70)
    parser.add_argument("--preview", type=Path)
    args = parser.parse_args()
    if args.count > COLS * COLS:
        sys.exit(f"at most {COLS * COLS} frames fit")

    with tempfile.TemporaryDirectory() as tmp:
        imgs = [clean(img) for img in frames(args.video, args.first, args.count, Path(tmp) / "spin")]
        stand = clean(frames(args.video, args.stand, 1, Path(tmp) / "stand")[0])

    boxes = [img.getchannel("A").getbbox() for img in imgs + [stand]]
    left = min(b[0] for b in boxes)
    top = min(b[1] for b in boxes)
    right = max(b[2] for b in boxes)
    bottom = max(b[3] for b in boxes)
    side = max(right - left, bottom - top) + 8
    cx, cy = (left + right) // 2, (top + bottom) // 2
    print(f"cat box {left},{top}-{right},{bottom}, square {side}")

    def cell(img):
        square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        square.paste(img, (side // 2 - cx, side // 2 - cy))
        return square.resize((CELL, CELL), Image.LANCZOS)

    atlas = Image.new("RGBA", (CELL * COLS, CELL * COLS), (0, 0, 0, 0))
    for i, img in enumerate(imgs):
        atlas.paste(cell(img), ((i % COLS) * CELL, (i // COLS) * CELL))
    atlas.save(OUT)
    standing = cell(stand)
    standing.save(STAND_OUT)
    print(f"wrote {OUT.relative_to(ROOT)}, {STAND_OUT.relative_to(ROOT)}")

    if args.preview:
        bg = Image.new("RGBA", (atlas.width + CELL, atlas.height), (90, 90, 90, 255))
        bg.alpha_composite(atlas)
        bg.alpha_composite(standing, (atlas.width, 0))
        bg.save(args.preview)


if __name__ == "__main__":
    main()
