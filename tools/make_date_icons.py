#!/usr/bin/env python3
"""অ্যাপ আইকন (লঞ্চার): ট্যাবের তারিখ-আইকনের (DateTileIcon) হুবহু নকশা — গ্রেডিয়েন্ট টাইল, ওপরে দুটি বাঁধাই-বিন্দু, মাঝে তারিখ।
৩টি সংখ্যা-স্টাইল (17 / ১৭ / ١٧) × ৬টি রঙ × ১–৩১ তারিখ = ৫৫৮টি আইকন (android_overlay/res-এ)।
চালান: python3 tools/make_date_icons.py          (সব)
        python3 tools/make_date_icons.py 3 4      (শুধু রঙ ৩ ও ৪ — নম্বর ০ থেকে)
রঙ যোগ/বদলাতে হলে PALETTES, lib/ui/settings_screen.dart-এর _iconPalettes, patch_android.py-র range(6)
ও DateIcon.kt-এর FONTS (= রঙের সংখ্যা) একসাথে বদলাতে হবে।"""
import pathlib, sys, math
from PIL import Image, ImageDraw, ImageFont, ImageChops

ROOT = pathlib.Path(__file__).resolve().parent.parent / "android_overlay" / "res"
HERE = pathlib.Path(__file__).resolve().parent

# সংখ্যার ফন্ট: tools/fonts/ আগে, না থাকলে সিস্টেম ফন্ট। (ফন্ট ফাইল, জোর করে মোটা করার stroke)
def pick(*cands):
    for c in cands:
        if pathlib.Path(c).exists():
            return c
    raise SystemExit("ফন্ট পাওয়া যায়নি: " + ", ".join(cands))

FD = "/usr/share/fonts/truetype"
STYLES = [
    # (resource prefix, অঙ্ক-রূপান্তর, ফন্ট, stroke)
    ("ic_date", lambda t: t,
     pick(str(HERE / "fonts/Poppins-Bold.ttf"), FD + "/google-fonts/Poppins-Bold.ttf", FD + "/dejavu/DejaVuSans-Bold.ttf"), 1),
    ("ic_bdate", lambda t: t.translate(str.maketrans("0123456789", "০১২৩৪৫৬৭৮৯")),
     pick(str(HERE / "fonts/FreeSans.ttf"), FD + "/freefont/FreeSans.ttf"), 4),
    ("ic_adate", lambda t: t.translate(str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")),
     pick(str(HERE / "fonts/DejaVuSans-Bold.ttf"), FD + "/dejavu/DejaVuSans-Bold.ttf"), 0),
]

# (নাম, c1, c2, গাঢ় সংখ্যার রঙ) — প্রথম তিনটি অ্যাপের ট্যাব-আইকনের বাংলা/ইংরেজি/আরবি রঙ
PALETTES = [
    ("সবুজ",       (0x9D, 0xF2, 0xA8), (0x5F, 0xD6, 0xB0), (0x0E, 0x5E, 0x3A)),
    ("নীল",        (0x7D, 0xD8, 0xFF), (0x93, 0xA9, 0xFF), (0x27, 0x49, 0x8A)),
    ("পান্না",     (0x8C, 0xF0, 0xD0), (0x7C, 0xC4, 0xFF), (0x14, 0x60, 0x4F)),
    ("সূর্যাস্ত",   (0xFF, 0xD2, 0x7D), (0xFF, 0x9A, 0x8B), (0x8A, 0x3A, 0x12)),
    ("গোলাপি",     (0xFF, 0xB3, 0xD1), (0xD7, 0x9B, 0xFF), (0x6A, 0x1B, 0x6A)),
    ("সোনালি",     (0xFF, 0xE0, 0x8A), (0xF4, 0xB8, 0x60), (0x6B, 0x4A, 0x00)),
]

S = 3          # সুপারস্যাম্পলিং
W = 432        # adaptive-icon ফোরগ্রাউন্ডের পিক্সেল
U = 240 / 42   # ১ ইউনিট (SVG ৪৮-গ্রিড) = কত পিক্সেল; টাইল ৪২ ইউনিট = ২৪০px (নিরাপদ অঞ্চলের ভেতর)

def bez(p0, p1, p2, p3, n=24):
    out = []
    for i in range(1, n + 1):
        t = i / n
        a = (1 - t) ** 3; b = 3 * (1 - t) ** 2 * t; c = 3 * (1 - t) * t ** 2; d = t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return out

def tile_points():
    # DateTileIcon-এর SVG পাথ: M20 3h8 c13 0 17 4 17 17 v8 c0 13 -4 17 -17 17 h-8 C7 45 3 41 3 28 v-8 C3 7 7 3 20 3 z
    pts = [(20, 3), (28, 3)]
    pts += bez((28, 3), (41, 3), (45, 7), (45, 20))
    pts += [(45, 28)]
    pts += bez((45, 28), (45, 41), (41, 45), (28, 45))
    pts += [(20, 45)]
    pts += bez((20, 45), (7, 45), (3, 41), (3, 28))
    pts += [(3, 20)]
    pts += bez((3, 20), (3, 7), (7, 3), (20, 3))
    return pts

def to_px(pt, dy=0.0):
    # ৪৮-গ্রিডের (২৪,২৪) = ক্যানভাসের কেন্দ্র
    return ((W / 2 + (pt[0] - 24) * U) * S, (W / 2 + (pt[1] - 24 + dy) * U) * S)

def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))

def tile_layer(c1, c2, dark):
    """সংখ্যা ছাড়া টাইল (ছায়া, গ্রেডিয়েন্ট, হাইলাইট, কিনারা, দুই বিন্দু)"""
    N = W * S
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    pts = tile_points()
    # নরম ছায়া (দুই স্তর)
    for dy, al in ((2.2, 40), (1.2, 66)):
        sh = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        ImageDraw.Draw(sh).polygon([to_px(p, dy) for p in pts], fill=c2 + (al,))
        im.alpha_composite(sh)
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).polygon([to_px(p) for p in pts], fill=255)
    x0, y0 = to_px((3, 3)); x1, y1 = to_px((45, 45))
    # গ্রেডিয়েন্ট: (0,0) → (0.35,1) — bounding box অনুযায়ী
    grad = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    gp = grad.load()
    bw, bh = x1 - x0, y1 - y0
    dx, dyv = 0.35, 1.0
    den = dx * dx + dyv * dyv
    # ধাপে ধাপে লাইন ধরে আঁকা (দ্রুত করতে ছোট ইমেজে বানিয়ে বড় করা)
    sm = 216
    g_small = Image.new("RGBA", (sm, sm))
    gs = g_small.load()
    for yy in range(sm):
        for xx in range(sm):
            u = xx / (sm - 1); v = yy / (sm - 1)
            tt = max(0.0, min(1.0, (u * dx + v * dyv) / den))
            col = lerp(c1, c2, tt)
            # হাইলাইট: radial (0.3,0.18) r 0.75, সাদা .5 → 0
            d = math.hypot(u - 0.3, v - 0.18) / 0.75
            h = max(0.0, 1 - d) * 0.5
            col = tuple(int(round(col[i] + (255 - col[i]) * h)) for i in range(3))
            gs[xx, yy] = col + (255,)
    g_big = g_small.resize((int(bw) + 1, int(bh) + 1), Image.Resampling.BICUBIC)
    grad.paste(g_big, (int(x0), int(y0)))
    body = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    body.paste(grad, (0, 0), mask)
    im.alpha_composite(body)
    d = ImageDraw.Draw(im)
    # সাদা পাতলা কিনারা
    d.line([to_px(p) for p in pts] + [to_px(pts[0])], fill=(255, 255, 255, 100), width=int(0.8 * U * S), joint="curve")
    # দুই বাঁধাই-বিন্দু
    for cx in (14, 34):
        cx_, cy_ = to_px((cx, 9.5))
        r1, r2 = 3.6 * U * S, 2 * U * S
        d.ellipse([cx_ - r1, cy_ - r1, cx_ + r1, cy_ + r1], fill=(255, 255, 255, 72))
        d.ellipse([cx_ - r2, cy_ - r2, cx_ + r2, cy_ + r2], fill=dark + (140,))
    return im

def with_number(tile, n, conv, font_path, stroke, dark):
    im = tile.copy()
    d = ImageDraw.Draw(im)
    txt = conv(str(n))
    box_w = 0.62 * 48 * U * S
    size = int(0.46 * 48 * U * S * (1.18 if stroke >= 3 else 1.0))  # বাংলা অঙ্ক একটু বড়
    while True:
        f = ImageFont.truetype(font_path, size)
        bb = d.textbbox((0, 0), txt, font=f, stroke_width=stroke * S)
        if bb[2] - bb[0] <= box_w or size < 40:
            break
        size = int(size * 0.94)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    cx, cy = W * S / 2, (W / 2 + (28.4 - 24) * U) * S   # টাইলের নিচের অংশের কেন্দ্র (ছোট টাইল-আইকনের মতোই)
    d.text((cx - tw / 2 - bb[0], cy - th / 2 - bb[1]), txt, font=f, fill=dark + (255,),
           stroke_width=stroke * S, stroke_fill=dark + (255,))
    return im.resize((W, W), Image.Resampling.LANCZOS)

def squircle_mask(size, ratio=0.22):
    t = size * 4
    m = Image.new("L", (t, t), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, t - 1, t - 1], radius=int(t * ratio), fill=255)
    return m.resize((size, size), Image.Resampling.LANCZOS)

def tint(c, k=0.82):  # সাদার দিকে মিশিয়ে হালকা ব্যাকগ্রাউন্ড
    return tuple(int(round(v + (255 - v) * k)) for v in c)

only = {int(a) for a in sys.argv[1:]} or set(range(len(PALETTES)))
for d_ in ("drawable-nodpi", "mipmap-xxhdpi", "mipmap-anydpi-v26", "values"):
    (ROOT / d_).mkdir(parents=True, exist_ok=True)

for pi, (pname, c1, c2, dark) in enumerate(PALETTES):
    if pi not in only:
        continue
    tile = tile_layer(c1, c2, dark)
    bg = tint(c1)
    for base, conv, font_path, stroke in STYLES:
        prefix = base if pi == 0 else f"{base}_f{pi}"   # ic_date, ic_date_f1 … (alias নাম: Day5, DayF1_5 …)
        for n in range(1, 32):
            fg = with_number(tile, n, conv, font_path, stroke, dark)
            fg.save(ROOT / "drawable-nodpi" / f"{prefix}_fg_{n}.webp", "WEBP", quality=88, method=3, alpha_quality=100)  # WebP: PNG-র ~১/৪ সাইজ
            # API < 26: ব্যাকগ্রাউন্ড + স্কোয়ার্কেল মাস্ক
            leg = Image.new("RGBA", (W, W), bg + (255,))
            leg.alpha_composite(fg)
            leg = leg.resize((144, 144), Image.Resampling.LANCZOS)
            out = Image.new("RGBA", (144, 144), (0, 0, 0, 0))
            out.paste(leg, (0, 0), squircle_mask(144))
            out.save(ROOT / "mipmap-xxhdpi" / f"{prefix}_{n}.webp", "WEBP", quality=90, method=3, alpha_quality=100)
            (ROOT / "mipmap-anydpi-v26" / f"{prefix}_{n}.xml").write_text(
                '<?xml version="1.0" encoding="utf-8"?>\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                f'    <background android:drawable="@color/ic_date_bg_{pi}"/>\n'
                f'    <foreground android:drawable="@drawable/{prefix}_fg_{n}"/>\n'
                '</adaptive-icon>\n', encoding="utf-8")
    print("রঙ", pi, pname, "সম্পন্ন", flush=True)

cols = "".join(f'    <color name="ic_date_bg_{i}">#{"%02X%02X%02X" % tint(p[1])}</color>\n' for i, p in enumerate(PALETTES))
(ROOT / "values" / "ic_date_colors.xml").write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n' + cols +
    f'    <color name="ic_date_bg">#{"%02X%02X%02X" % tint(PALETTES[0][1])}</color>\n</resources>\n', encoding="utf-8")
print("done")
