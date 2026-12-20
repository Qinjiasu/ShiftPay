"""Render the ShiftPay app icon: a warm-paper pay stub with a clock badge on a turquoise tile.
App Store wants a 1024 × 1024 opaque PNG with no rounded corners, no transparency.

    python3 scripts/make_icon.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUT = ROOT / "Resources" / "AppIcon-1024.png"
ASSETS = ROOT / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"
WEB = ROOT / "docs" / "icon.png"

S = 2  # supersample
SIZE = 1024 * S


def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def main():
    # diagonal turquoise gradient
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    t = np.clip((xx + yy) / (2 * SIZE), 0, 1)[..., None]
    top = np.array(hex_rgb("#17A696"), dtype=np.float32)
    bottom = np.array(hex_rgb("#084F47"), dtype=np.float32)
    base = top * (1 - t) + bottom * t

    # warm highlight top-left
    cx, cy = SIZE * 0.22, SIZE * 0.16
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / (SIZE * 0.8)
    glow = np.clip(1 - dist, 0, 1) ** 2
    base += glow[..., None] * np.array([46, 40, 5], dtype=np.float32)

    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # faint concentric rings
    overlay = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for r, alpha in ((0.66, 22), (0.80, 14), (0.94, 9)):
        rad = SIZE * r
        od.ellipse([SIZE / 2 - rad, SIZE / 2 - rad, SIZE / 2 + rad, SIZE / 2 + rad],
                   outline=(255, 255, 255, alpha), width=int(SIZE * 0.010))
    img = Image.alpha_composite(img, overlay)

    # back receipt (tilted, translucent)
    back = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bd = ImageDraw.Draw(back)
    bw, bh = 470 * S, 620 * S
    bx = SIZE / 2 - bw / 2 + 44 * S
    by = SIZE / 2 - bh / 2 - 10 * S
    bd.rounded_rectangle([bx, by, bx + bw, by + bh], radius=46 * S,
                         outline=(255, 255, 255, 95), width=int(12 * S))
    back = back.rotate(-7, resample=Image.BICUBIC, center=(SIZE / 2, SIZE / 2))
    img = Image.alpha_composite(img, back)

    # front pay stub
    pw, ph = 440 * S, 600 * S
    px0 = SIZE / 2 - pw / 2 - 16 * S
    py0 = SIZE / 2 - ph / 2 + 10 * S
    px1, py1 = px0 + pw, py0 + ph

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([px0, py0 + 28 * S, px1, py1 + 28 * S], radius=44 * S, fill=(4, 28, 24, 150))
    shadow = shadow.filter(ImageFilter.GaussianBlur(28 * S))
    img = Image.alpha_composite(img, shadow)

    page = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    pd = ImageDraw.Draw(page)
    pd.rounded_rectangle([px0, py0, px1, py1], radius=44 * S, fill=(247, 242, 230, 255))
    img = Image.alpha_composite(img, page)

    # rows on the stub
    bars = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bdr = ImageDraw.Draw(bars)
    teal = (14, 122, 108, 255)
    soft = (27, 43, 41, 52)
    # claim header bar
    bdr.rounded_rectangle([px0 + 70 * S, py0 + 100 * S, px0 + 232 * S, py0 + 128 * S], radius=14 * S, fill=teal)
    # amount bar (big take-home line)
    bdr.rounded_rectangle([px0 + 70 * S, py0 + 168 * S, px0 + 356 * S, py0 + 216 * S], radius=20 * S, fill=(10, 93, 83, 255))
    # detail rows
    for i, w in enumerate((300, 240, 280)):
        yy0 = py0 + 276 * S + i * 56 * S
        bdr.rounded_rectangle([px0 + 70 * S, yy0, px0 + 70 * S + w * S, yy0 + 22 * S], radius=11 * S, fill=soft)
    # dashed tear line
    for x in range(int(px0 + 60 * S), int(px1 - 60 * S), int(34 * S)):
        bdr.rounded_rectangle([x, py0 + 470 * S, x + 18 * S, py0 + 480 * S], radius=5 * S, fill=(27, 43, 41, 70))
    # footer bar
    bdr.rounded_rectangle([px0 + 70 * S, py0 + 512 * S, px0 + 196 * S, py0 + 534 * S], radius=11 * S, fill=(242, 180, 65, 255))
    img = Image.alpha_composite(img, bars)

    # amber clock badge over the top-right corner
    badge_r = 128 * S
    bcx, bcy = px1 - 24 * S, py0 + 30 * S
    badge = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    dd = ImageDraw.Draw(badge)
    dd.ellipse([bcx - badge_r - 14 * S, bcy - badge_r - 14 * S, bcx + badge_r + 14 * S, bcy + badge_r + 14 * S],
               fill=(247, 242, 230, 255))
    dd.ellipse([bcx - badge_r, bcy - badge_r, bcx + badge_r, bcy + badge_r], fill=(242, 180, 65, 255))
    # clock face ring
    face_r = 86 * S
    dd.ellipse([bcx - face_r, bcy - face_r, bcx + face_r, bcy + face_r],
               outline=(27, 43, 41, 255), width=int(14 * S))
    # hands
    dd.line([bcx, bcy, bcx, bcy - 52 * S], fill=(27, 43, 41, 255), width=int(15 * S))
    dd.line([bcx, bcy, bcx + 38 * S, bcy + 24 * S], fill=(27, 43, 41, 255), width=int(15 * S))
    dd.ellipse([bcx - 13 * S, bcy - 13 * S, bcx + 13 * S, bcy + 13 * S], fill=(27, 43, 41, 255))
    img = Image.alpha_composite(img, badge)

    final = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    final.save(OUT)
    ASSETS.parent.mkdir(parents=True, exist_ok=True)
    final.save(ASSETS)
    WEB.parent.mkdir(parents=True, exist_ok=True)
    final.resize((512, 512), Image.LANCZOS).save(WEB)
    print("wrote", OUT, ASSETS, WEB)


if __name__ == "__main__":
    main()
