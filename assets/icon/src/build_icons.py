"""Draws every app icon from one description of the arch.

    uv run --with pillow python3 assets/icon/src/build_icons.py

Kept one level below assets/icon/ so that Flutter does not bundle it.
"""

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
RES = ROOT / "android/app/src/main/res"
SS = 4  # supersampling
N = 1024

# Same proportions as lib/ui/art/arch.dart.
TURN, ROUND = math.radians(59), 0.88
COS, SIN = math.cos(TURN), math.sin(TURN)
RISE = ROUND * SIN + (1 - ROUND + ROUND * COS) * COS / SIN

WALL = ((23, 38, 72), (11, 19, 38))
SKY = ((46, 42, 98), (150, 72, 108), (236, 128, 82))
STONE, STONE_ALT = (247, 244, 234), (214, 208, 196)
SUN = (255, 248, 228)
WATER = ((120, 62, 92), (38, 32, 76))


class Arch:
    def __init__(self, cx, top, bottom, a):
        self.cx, self.bottom, self.a = cx, bottom, a
        self.spring = top + RISE * a

    def curve(self, d=0.0, steps=60):
        """Right springing to left springing, offset outwards by d."""
        a, r = self.a, self.a * ROUND + d
        shoulder = a * (1 - ROUND) + r * COS
        pts = []
        for i in range(steps + 1):
            t = TURN * i / steps
            pts.append((a * (1 - ROUND) + r * math.cos(t), r * math.sin(t)))
        keel = shoulder / SIN
        for i in range(1, steps + 1):
            k = keel * i / steps
            pts.append((shoulder - k * SIN, r * SIN + k * COS))
        right = [(self.cx + x, self.spring - y) for x, y in pts]
        left = [(self.cx - x, self.spring - y) for x, y in reversed(pts[:-1])]
        return right + left

    def outline(self, d=0.0, drop=0.0):
        a = self.a + d
        b = self.bottom + drop
        return [(self.cx + a, b), *self.curve(d), (self.cx - a, b)]


def mask(points, size=N):
    m = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(m).polygon([(x * SS, y * SS) for x, y in points], fill=255)
    return m.resize((size, size), Image.LANCZOS)


def gradient(stops, top, bottom, size=N):
    img = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        f = min(max((y - top) / (bottom - top), 0), 1) * (len(stops) - 1)
        i = min(int(f), len(stops) - 2)
        f -= i
        c = tuple(round(p + (q - p) * f) for p, q in zip(stops[i], stops[i + 1]))
        d.line([(0, y), (size, y)], fill=c)
    return img


def disc(cx, cy, r, size=N):
    m = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(m).ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=255)
    return m.resize((size, size), Image.LANCZOS)


def band(top, bottom, size=N):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rectangle([0, top, size, bottom], fill=255)
    return m


def arch_art(scale=1.0):
    """The arch alone, on transparency, centred on the canvas."""
    a = 212 * scale
    ring, gap = 74 * scale, 16 * scale
    total = RISE * a + 236 * scale
    lift = ring * 1.17
    top = (N - total - lift) / 2 + lift
    arch = Arch(N / 2, top, top + total, a)
    art = Image.new("RGBA", (N, N), (0, 0, 0, 0))

    # Ring of stones: nine voussoirs over two plain jambs.
    d = ImageDraw.Draw(big := Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0)))
    inner, outer = arch.curve(gap), arch.curve(gap + ring)
    count, last = 9, len(inner) - 1
    joint = 7 * scale
    for i in range(count):
        lo, hi = round(last * i / count), round(last * (i + 1) / count)
        poly = inner[lo : hi + 1] + outer[lo : hi + 1][::-1]
        d.polygon([(x * SS, y * SS) for x, y in poly], fill=(STONE_ALT if i % 2 else STONE) + (255,))
    for i in range(count + 1):
        k = round(last * i / count)
        d.line([(x * SS, y * SS) for x, y in (inner[k], outer[k])], fill=(0, 0, 0, 0), width=round(joint * SS))
    for side in (1, -1):
        x0, x1 = (arch.cx + side * (a + gap), arch.cx + side * (a + gap + ring))
        d.rectangle([min(x0, x1) * SS, (arch.spring + joint / 2) * SS, max(x0, x1) * SS, arch.bottom * SS], fill=STONE + (255,))
    art.alpha_composite(big.resize((N, N), Image.LANCZOS))

    # What is seen through it.
    sea = arch.bottom - total * 0.235
    view = gradient(SKY, top, sea)
    r = a * 0.46
    glow = disc(arch.cx, sea, r * 1.5).filter(ImageFilter.GaussianBlur(r * 0.45)).point(lambda v: v * 0.55)
    view.paste((255, 214, 160), mask=glow)
    view.paste(SUN, mask=disc(arch.cx, sea, r))
    water = gradient(WATER, sea, arch.bottom)
    ripple = ImageDraw.Draw(water)
    for f, half in ((0.2, 0.44), (0.47, 0.3), (0.74, 0.17)):
        y = sea + (arch.bottom - sea) * f
        ripple.rounded_rectangle([arch.cx - a * half, y - 6 * scale, arch.cx + a * half, y + 6 * scale], 6 * scale, fill=(250, 196, 146))
    view.paste(water, mask=band(sea, N))
    art.paste(view, mask=mask(arch.outline()))
    return art


def wall():
    return gradient(WALL, 0, N).convert("RGBA")


def rounded(img, radius, margin=0):
    m = Image.new("L", (N * 2, N * 2), 0)
    ImageDraw.Draw(m).rounded_rectangle([margin * 2, margin * 2, (N - margin) * 2 - 1, (N - margin) * 2 - 1], radius * 2, fill=255)
    out = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    out.paste(img, mask=m.resize((N, N), Image.LANCZOS))
    return out


def tray():
    """A solid mid-blue arch with the sun in it: clear on light and dark."""
    arch = Arch(N / 2, 40, N - 70, 372)
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    img.paste((92, 135, 222, 255), mask=mask(arch.outline()))
    img.paste((255, 248, 228, 255), mask=disc(N / 2, 590, 172))
    return img


def silhouette(art):
    """Monochrome layer for themed icons: the ring and the sun above water."""
    arch_alpha = art.getchannel("A")
    bright = art.convert("L").point(lambda v: 255 if v > 186 else 0)
    alpha = ImageChops.multiply(arch_alpha, bright)
    out = Image.new("RGBA", art.size, (255, 255, 255, 0))
    out.putalpha(alpha.filter(ImageFilter.GaussianBlur(1)))
    return out


def save(img, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, optimize=True)


def main():
    full, close = wall(), wall()
    full.alpha_composite(arch_art(1.3))
    close.alpha_composite(arch_art(1.56))
    save(full.convert("RGB"), ROOT / "assets/icon/src/icon_1024.png", 1024)
    tile = rounded(full, 224, margin=24)
    save(tile, ROOT / "assets/icon/icon.png", 256)
    save(tray(), ROOT / "assets/icon/tray.png", 64)

    # Adaptive layers are 108dp with the middle 66dp always visible.
    front, back = arch_art(0.74), wall()
    for name, dpi in (("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)):
        out = RES / f"mipmap-{name}"
        save(tile, out / "ic_launcher.png", round(48 * dpi))
        save(front, out / "ic_launcher_foreground.png", round(108 * dpi))
        save(back, out / "ic_launcher_background.png", round(108 * dpi))
        save(silhouette(front), out / "ic_launcher_monochrome.png", round(108 * dpi))
    xml = RES / "mipmap-anydpi-v26/ic_launcher.xml"
    xml.parent.mkdir(exist_ok=True)
    layers = "".join(f'    <{k} android:drawable="@mipmap/ic_launcher_{k}" />\n' for k in ("background", "foreground", "monochrome"))
    xml.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        f"{layers}</adaptive-icon>\n"
    )

    # In a taskbar every pixel counts: no margin and a larger arch.
    tight = rounded(close, 200)
    sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
    frames = [(tight if s <= 32 else tile).resize((s, s), Image.LANCZOS) for s in sizes]
    frames[-1].save(ROOT / "windows/runner/resources/app_icon.ico", sizes=[(s, s) for s in sizes], append_images=frames[:-1])


if __name__ == "__main__":
    main()
