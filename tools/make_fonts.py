"""Builds the bitmap fonts, the launcher icon and the preview images.

Usage: python3 tools/make_fonts.py <folder with the ttf files>
Needs Pillow and NumPy, and nunito, barlow-condensed and bitter as
<family>-300/600/700.ttf and <family>-ext-700.ttf. All three are licensed under the SIL Open Font License.
"""
import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

TTF = Path(sys.argv[1])
ROOT = Path(__file__).resolve().parent.parent
# Display size -> resource folder and launcher icon size
SIZES = {
    416: ("resources", 60),  # fēnix 8 43 mm
    390: ("resources-round-390x390", 54),  # Venu 4 41 mm
    454: ("resources-round-454x454", 65),  # fēnix 8 47 mm
    466: ("resources-round-466x466", 65),  # fēnix 9 Pro 51 mm
}
SIZE = 416
DIGITS = "0123456789"
# Every letter used for days and months in any language
LETTERS = "".join(sorted(set("".join(
    "".join(re.findall(r'id="(?:Days|Months)">([^<]*)<', p.read_text(encoding="utf-8")))
    for p in ROOT.glob("resources*/strings/strings.xml"))) - {","}))
# Style -> font family and sizes for time, always-on time, date and values
STYLES = {
    "round": ("nunito", 137, 110, 28, 27),
    "narrow": ("barlow-condensed", 158, 128, 32, 32),
    "serif": ("bitter", 124, 100, 26, 24),
}
STYLE = "round"
FONTS = {}


def px(value):
    """Like px() in RundView.mc: scales a position made for 416 x 416."""
    return int(value * SIZE / 416 + 0.5)


def out(kind):
    folder = ROOT / SIZES[SIZE][0] / kind
    folder.mkdir(parents=True, exist_ok=True)
    return folder


def write_font(name, glyphs, line_height):
    """glyphs: char -> (image, xoffset, yoffset, xadvance)"""
    width, x, y, row, places = 512, 0, 0, 0, {}
    for ch, (img, *_rest) in glyphs.items():
        if x + img.width + 1 > width:
            x, y, row = 0, y + row + 1, 0
        places[ch] = (x, y)
        x += img.width + 1
        row = max(row, img.height)
    height = y + row
    page = Image.new("L", (width, height))
    lines = [
        f'info face="{name}" size={line_height} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',
        f"common lineHeight={line_height} base={line_height} scaleW={width} scaleH={height} pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(glyphs)}",
    ]
    for ch, (img, xo, yo, adv) in glyphs.items():
        px, py = places[ch]
        page.paste(img, (px, py))
        lines.append(f"char id={ord(ch)} x={px} y={py} width={img.width} height={img.height} xoffset={xo} yoffset={yo} xadvance={adv} page=0 chnl=15")
    page.save(out("fonts") / f"{name}.png")
    (out("fonts") / f"{name}.fnt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    FONTS[name] = (glyphs, line_height)


def text_font(name, family, weight, size, chars):
    size = px(size)
    font = ImageFont.truetype(str(TTF / f"{family}-{weight}.ttf"), size)
    # Letters beyond Western European ones are in a second file (weight 700 only)
    extra = ImageFont.truetype(str(TTF / f"{family}-ext-700.ttf"), size) if weight == 700 else font
    base = font
    top, bottom = font.getbbox("0", anchor="ls")[1::2]
    pad = math.ceil(size * 0.25)  # room for descenders; keeps digits centred in the line
    glyphs = {}
    for ch in chars:
        font = base if ord(ch) < 0x100 else extra
        l, t, r, b = font.getbbox(ch, anchor="ls")
        img = Image.new("L", (max(1, r - l), max(1, b - t)))
        ImageDraw.Draw(img).text((-l, -t), ch, font=font, fill=255, anchor="ls")
        glyphs[ch] = (img, l, t - top + pad, round(font.getlength(ch)))
    write_font(f"{name}-{STYLE}", glyphs, bottom - top + 2 * pad)


def icon_font():
    s, box = 8, 26  # drawn at 8x, then scaled down
    small = px(box)

    def draw(fn):
        img = Image.new("L", (box * s, box * s))
        fn(ImageDraw.Draw(img), lambda *v: [(p + box / 2) * s for p in v])
        return img.resize((small, small), Image.LANCZOS)

    def battery(d, p):
        d.rounded_rectangle(p(-11, -6.5, 8, 6.5), 3.5 * s, outline=255, width=round(2.3 * s))
        d.rounded_rectangle(p(9.5, -3, 12, 3), 1.2 * s, fill=255)

    def steps(d, p):
        for x, y in ((-5, 2), (5, -4)):
            d.ellipse(p(x - 3.8, y - 6, x + 3.8, y + 5), fill=255)
            d.ellipse(p(x - 2.8, y + 5.8, x + 2.8, y + 10), fill=255)

    def heart(d, p):
        pts = []
        for i in range(120):
            a = i * math.tau / 120
            pts += p(16 * math.sin(a) ** 3 * 0.65, -(13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) * 0.65)
        d.polygon(pts, fill=255)

    def floors(d, p):
        d.polygon(p(-10, 9, -10, 4, -4, 4, -4, -1, 2, -1, 2, -6, 10, -6, 10, 9), fill=255)

    def body(d, p):
        d.ellipse(p(-4, -11.5, 4, -3.5), fill=255)
        d.pieslice(p(-9, -2, 9, 20), 180, 360, fill=255)

    def flame(d, p):
        d.polygon(p(1, -12, 6, -5, 8, 1, 7, 6, 3, 10, -3, 10, -7, 6, -8, 1, -6, -4, -3, -1, -1, -6), fill=255)

    def wave(d, p):
        pts = []
        for i in range(61):
            pts += p(-11 + 22 * i / 60, 6 * math.sin(i / 60 * math.tau * 1.5))
        d.line(pts, fill=255, width=round(2.6 * s), joint="curve")

    def bolt(d, p):
        d.polygon(p(3, -12, -7, 2, -1, 2, -3, 12, 7, -3, 1, -3), fill=255)

    def thermometer(d, p):
        d.rounded_rectangle(p(-3, -12, 3, 6), 3 * s, fill=255)
        d.ellipse(p(-6, 0, 6, 12), fill=255)

    icons = (battery, steps, heart, floors, body, flame, wave, bolt, thermometer)
    glyphs = {c: (draw(f), 0, 0, small) for c, f in zip("ABCDEFGHI", icons)}
    write_font("icon", glyphs, small)


def text(img, x, y, name, color, value):
    glyphs, height = FONTS.get(name) or FONTS[f"{name}-{STYLE}"]
    x, y = px(x), px(y)
    x -= sum(glyphs[c][3] for c in value) // 2
    y -= height // 2
    for c in value:
        g, xo, yo, adv = glyphs[c]
        img.paste(Image.new("RGB", g.size, color), (x + xo, y + yo), g)
        x += adv


def arc(img, x, y, part, color, s=8):
    x, y = px(x), px(y)
    size, c = 120, 60
    mask = Image.new("L", (size * s, size * s))
    d = ImageDraw.Draw(mask)
    r, w = px(39), px(8)
    d.arc([(c - r - w / 2) * s, (c - r - w / 2) * s, (c + r + w / 2) * s, (c + r + w / 2) * s], 135, 135 + 270 * part, fill=255, width=w * s)
    for a in (135, 135 + 270 * part):
        cx, cy = c + r * math.cos(math.radians(a)), c + r * math.sin(math.radians(a))
        d.ellipse([(cx - w / 2) * s, (cy - w / 2) * s, (cx + w / 2) * s, (cy + w / 2) * s], fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    img.paste(Image.new("RGB", (size, size), color), (x - c, y - c), mask)


def sleep_frame(minute):
    img = Image.new("RGB", (SIZE, SIZE))
    step = minute * 2 % 7 - 3
    text(img, 208 + step * 9, 208 + step * 20, "sleep", "#aaaaaa", f"{minute // 60 % 24}:{minute % 60:02d}")
    return img


def previews():
    """Same numbers as RundView.mc and Gauge.mc, so this shows the real fonts and layout."""
    heart = ("61", 0.14, "#ff5c7a", "#471a22", "C")
    body = ("74", 0.74, "#ffd54a", "#473c15", "E")
    if STYLE != "round":
        if SIZE == 416:
            colors = {"narrow": ("#a9b0b4", "#ffd54a"), "serif": ("#4dd0c0", "#ffffff")}[STYLE]
            day_frame(heart, date=colors[0], color=colors[1]).save(ROOT / "docs" / f"preview-{STYLE}.png")
        return
    if SIZE != 416:
        day_frame(heart).save(ROOT / "docs" / f"preview-{SIZE}.png")
        return
    day_frame(heart).save(ROOT / "docs" / "preview.png")
    day_frame(body).save(ROOT / "docs" / "preview-body-battery.png")
    day_frame(
        ("12°", 1, "#dde3e6", "#3e4041", "I"),
        ("28", 0.28, "#4dd0c0", "#163a36", "G"),
        ("1840", 1, "#ff8a4c", "#472715", "F"),
    ).save(ROOT / "docs" / "preview-other-values.png")
    sleep_frame(608).save(ROOT / "docs" / "preview-always-on.png")


def day_frame(right, left=("82", 0.82, "#5bd778", "#193c22", "A"), middle=("6,4k", 0.64, "#4fc3f7", "#163745", "B"), date="#ff9f43", color="#ffffff", day="Do 31. Dez"):
    img = Image.new("RGB", (SIZE, SIZE))
    text(img, 208, 78, "date", date, day)
    text(img, 208, 159, "time", color, "10:08")
    for x, y, v, p, c, t, i in (
        (96, 275, *left),
        (208, 312, *middle),
        (320, 275, *right),
    ):
        arc(img, x, y, 1, t)
        arc(img, x, y, p, c)
        text(img, x, y, "value", color, v)
        text(img, x, y + 34, "icon", c, i)
    return img


def check_burn_in():
    """Garmin's limits: at most 10 % of pixels lit, none for more than 3 minutes."""
    run, worst, lit = np.zeros((SIZE, SIZE), int), 0, 0
    for minute in range(24 * 60):
        on = np.array(sleep_frame(minute).convert("L")) > 0
        lit = max(lit, on.mean())
        run = (run + 1) * on
        worst = max(worst, run.max())
    print(f"{SIZE} x {SIZE}, {STYLE}, always-on: at most {lit:.1%} of pixels lit, longest run {worst} min")
    assert lit < 0.10 and worst <= 3


def launcher():
    s = 8
    img = Image.new("RGB", (60 * s, 60 * s))
    d = ImageDraw.Draw(img)
    for i, c in enumerate(("#5bd778", "#4fc3f7", "#ff5c7a")):
        d.arc([6 * s, 6 * s, 54 * s, 54 * s], -80 + i * 120, 20 + i * 120, fill=c, width=7 * s)
    side = SIZES[SIZE][1]
    img.resize((side, side), Image.LANCZOS).save(out("drawables") / "launcher_icon.png")


for SIZE in SIZES:
    icon_font()
    launcher()
    for STYLE, (family, time, sleep, date, value) in STYLES.items():
        text_font("time", family, 600, time, DIGITS + ":")
        text_font("sleep", family, 300, sleep, DIGITS + ":")
        text_font("date", family, 700, date, DIGITS + ". " + LETTERS)
        text_font("value", family, 700, value, DIGITS + ".,k-°")
        previews()
        check_burn_in()
