"""Figure vs wall contrast for the two readability trials. Run after sim/shot_rooms_test.gd with --tag=base, rim, dark
(and base/rim/dark + "alt" with --alt):  python docs/review/figures_contrast.py <shots_dir>
Writes figures_contrast.png and figures_contrast.md next to this file. Same method as art-test-rooms: the figure mask
is the staffed frame minus the empty frame."""
import os, sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

D = sys.argv[1]
HERE = os.path.dirname(os.path.abspath(__file__))
ROOMS = ["quarters", "workshop", "platform", "hydroponics", "air_filter", "generator", "infirmary", "meeting_hall",
         "radio", "listening_post", "listening_post_alt"]
TAGS = [("base", "now"), ("rim", "A: rim light"), ("dark", "B: darker base")]
SIZES = ["1920x1080", "1280x720"]
LUMA = np.array([0.2126, 0.7152, 0.0722])


def files(tag, size, room):
    if room == "listening_post_alt":
        tag, room = tag + "alt", "listening_post"
    return "%s/%s_%s_%s_room.png" % (D, tag, size, room), "%s/%s_%s_%s_bare_room.png" % (D, tag, size, room)


def rgb(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(float)


def rel_lum(a):
    c = a / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) @ LUMA


def mask_of(a, b, k):
    m = np.abs(a - b).sum(2) > 24
    m[int(168 * k):, int(255 * k):] = False      # +N production badge
    m[:int(30 * k), :int(170 * k)] = False       # title plate
    m[:int(30 * k), int(240 * k):] = False       # help button
    m = ndi.binary_opening(m, iterations=1)
    m = ndi.binary_fill_holes(ndi.binary_closing(m, iterations=2))
    lab, n = ndi.label(m)
    sizes = ndi.sum(m, lab, range(1, n + 1))
    return np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 70 * k * k])


def measure(tag, size, room, mask):
    a, b = (rgb(p) for p in files(tag, size, room))
    k = a.shape[1] / 307.0
    fy, wy = rel_lum(a)[mask].mean(), rel_lum(b)[mask].mean()
    ring = ndi.binary_dilation(mask, iterations=max(2, int(round(3 * k)))) & ~mask
    inner = mask & ~ndi.binary_erosion(mask, iterations=max(1, int(round(1.5 * k))))
    la, lb = a @ LUMA, b @ LUMA
    return ((max(fy, wy) + .05) / (min(fy, wy) + .05), abs(la[inner].mean() - lb[ring].mean()),
            100.0 * (np.abs(la[mask] - lb[mask]) < 12).mean())


rows = {}
for size in SIZES:
    for room in ROOMS:
        # one silhouette for all three: the union, so the rim's own pixels count and nobody gets an easier mask
        a, b = (rgb(p) for p in files("rim", size, room))
        k = a.shape[1] / 307.0
        mask = mask_of(a, b, k)
        for tag, _ in TAGS:
            rows[(room, size, tag)] = measure(tag, size, room, mask)

md = ["# Figure readability trials", "",
      "Branch `feat/figure-contrast`, not merged. A = thin light outline on every figure, B = figure colour x 0.55.",
      "Each cell: **WCAG ratio** (figure mean vs the wall behind it) / **edge** (brightness step across the outline, 0-255)"
      " / **lost** (share of figure pixels within 12/255 of the wall).", ""]
for size in SIZES:
    md += ["## " + size, "", "| room | " + " | ".join(n for _, n in TAGS) + " |", "|---|---|---|---|"]
    mean = {t: np.mean([rows[(r, size, t)] for r in ROOMS], axis=0) for t, _ in TAGS}
    for room in ROOMS:
        md.append("| %s | " % room + " | ".join("%.2f / %.0f / %.0f%%" % rows[(room, size, t)] for t, _ in TAGS) + " |")
    md.append("| **mean of 11** | " + " | ".join("**%.2f / %.0f / %.0f%%**" % tuple(mean[t]) for t, _ in TAGS) + " |")
    md.append("")
open(HERE + "/figures_contrast.md", "w", encoding="utf-8", newline="\n").write("\n".join(md))
print("\n".join(md))

# Sheet: every room at both sizes, now | A | B, at game pixels (2x nearest, so nothing is smoothed).
font = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 18)
blocks = []
for size in SIZES:
    w, h = Image.open(files("base", size, "radio")[0]).size
    s = 2 if size == "1280x720" else 1
    cw, ch = w * s, h * s
    sheet = Image.new("RGB", (3 * cw + 16, 30 + len(ROOMS) * (ch + 26)), (16, 14, 12))
    d = ImageDraw.Draw(sheet)
    for i, (tag, name) in enumerate(TAGS):
        d.text((i * (cw + 8) + 4, 6), "%s  (%s%s)" % (name, size, ", shown 2x" if s == 2 else ""), font=font, fill=(240, 220, 170))
    for j, room in enumerate(ROOMS):
        y = 30 + j * (ch + 26)
        for i, (tag, _) in enumerate(TAGS):
            im = Image.open(files(tag, size, room)[0]).convert("RGB").resize((cw, ch), Image.NEAREST)
            sheet.paste(im, (i * (cw + 8), y + 24))
            d.text((i * (cw + 8) + 4, y + 2), "%s  %.2f" % (room, rows[(room, size, tag)][0]), font=font, fill=(210, 210, 200))
    blocks.append(sheet)
out = Image.new("RGB", (blocks[0].width + blocks[1].width + 24, max(b.height for b in blocks)), (0, 0, 0))
out.paste(blocks[0], (0, 0))
out.paste(blocks[1], (blocks[0].width + 24, 0))
out.save(HERE + "/figures_contrast.png", optimize=True)
