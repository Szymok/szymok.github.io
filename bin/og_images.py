#!/usr/bin/env python3
"""Make 1200x627 link preview cards for published posts: python bin/og_images.py (needs Pillow and PyYAML).

Run after adding a post or changing its title, then commit assets/img/og/.
"""

from pathlib import Path

import yaml
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "img" / "og"
# shortcut: Windows or Debian system fonts only; vendor a TTF if cards are ever built elsewhere.
FONTS = ("segoeuib.ttf", "DejaVuSans-Bold.ttf")


def font(size):
    for name in FONTS:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    raise SystemExit(f"No font found, tried: {FONTS}")


def wrap(draw, text, face, width):
    lines = [""]
    for word in text.split():
        candidate = f"{lines[-1]} {word}".strip()
        if lines[-1] and draw.textlength(candidate, font=face) > width:
            lines.append(word)
        else:
            lines[-1] = candidate
    return lines


def card(title, path):
    image = Image.new("RGB", (1200, 627), "#1c1c1d")
    draw = ImageDraw.Draw(image)
    draw.rectangle((80, 80, 200, 90), fill="#2698ba")
    for size in range(68, 30, -4):
        face = font(size)
        lines = wrap(draw, title, face, 1040)
        if len(lines) * size * 1.3 <= 340:
            break
    draw.multiline_text((80, 140), "\n".join(lines), font=face, fill="#ffffff", spacing=size * 0.3)
    draw.text((80, 520), "Szymon Kowalewski  ·  skszymon.eu", font=font(30), fill="#b0b0b0")
    image.save(path, optimize=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    card("Jakość danych i Data Governance w praktyce", OUT / "default.png")
    for post in sorted((ROOT / "_posts").glob("*.md")):
        meta = yaml.safe_load(post.read_text(encoding="utf-8-sig").split("---")[1])
        if meta.get("published", True):
            card(meta["title"], OUT / f"{post.stem}.png")
            print(post.stem)


if __name__ == "__main__":
    main()
