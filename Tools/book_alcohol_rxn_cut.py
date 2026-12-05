"""Cut the starting material and product of each reaction in the book's 14.10 Reaction Summary (PDF pages 427–428)
for Name the Reagents: Alcohols. Each reaction's box is given in 110-dpi pixels (found by eye). Red labels are
whitened; arrows are found (long, flat ink with a head) and the reagent text over and under them dropped. Then:
part 0 = left of the first arrow, part 1 = between the first and last arrow, part 2 = right of the last arrow.
`big` keeps only the largest molecule of a part (drops "+ H₂O", "+ SOCl₂"...). `noblue` whitens blue ink first.

usage: book_alcohol_rxn_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → AlcoholRxn/alr-<name> @2x)"""
import sys, os, json
import numpy as np
import fitz
from PIL import Image
from scipy import ndimage

K = 110 / 72
Z = 4                 # 288 dpi
PT = Z                # pixels per point at this zoom

BOXES = {   # key: (pdf page, x0, y0, x1, y1)
    "a": (427, 100, 160, 350, 215), "b": (427, 100, 258, 445, 302), "c": (427, 95, 348,  350, 425),
    "d": (427, 110, 452, 298, 504), "e": (427, 110, 515, 298, 582), "f": (427, 110, 588, 298, 662),
    "g": (427, 110, 660, 298, 710), "h": (427, 110, 718, 298, 780), "i": (427, 110, 792, 298, 854),
    "j": (427, 110, 866, 298, 910), "k": (427, 110, 925, 298, 984), "l": (427, 110, 1006, 298, 1064),
    "m": (427, 520, 118, 706, 164), "n": (427, 520, 176, 706, 236), "o": (427, 520, 248, 706, 310),
    "p": (427, 520, 310, 706, 358), "q": (427, 520, 366, 706, 424), "r": (427, 520, 438, 706, 499),
    "s": (427, 515, 545, 700, 584), "t": (427, 515, 630, 860, 700),
    "u": (427, 500, 726, 745, 800), "v": (427, 500, 843, 750, 920),
    "x": (428, 92, 296, 470, 372), "aa": (428, 125, 715, 435, 782),
    "bb": (428, 540, 100, 795, 178), "cc": (428, 540, 222, 870, 292), "dd": (428, 515, 330, 835, 394),
    "ee": (428, 515, 451, 870, 508), "ff": (428, 516, 555, 765, 594), "gg": (428, 516, 612, 765, 708),
}
# asset name: (box, part, keep only the biggest molecule)
CUTS = {
    "a-sm": ("a", 0, 0), "a-pr": ("a", 2, 0), "b-sm": ("b", 0, 0), "b-pr": ("b", 2, 0),
    "c-sm": ("c", 0, 0), "c-pr": ("c", 2, 0),
    **{f"{k}-sm": (k, 0, 0) for k in "defghijklmnopqr"}, **{f"{k}-pr": (k, 2, 0) for k in "defghijklmnopqr"},
    "s-sm": ("s", 0, 0), "s-pr": ("s", 2, 0), "t-sm": ("t", 0, 0), "t-pr": ("t", 2, 1),
    "u-sm": ("u", 0, 0), "u-pr": ("u", 2, 0), "v-sm": ("v", 0, 0), "v-pr": ("v", 2, 0),
    "x-sm": ("x", 0, 0), "x-pr": ("x", 2, 0), "aa-sm": ("aa", 0, 0), "aa-pr": ("aa", 2, 0),
    "bb-sm": ("bb", 0, 0), "bb-pr": ("bb", 2, 0), "cc-sm": ("cc", 0, 0), "cc-pr": ("cc", 2, 0),
    "dd-pr": ("dd", 2, 1),   # the start is ee-acid: the book's Fischer drawing has a blue box around OH + H
    "ee-acid": ("ee", 0, 1), "ee-cl": ("ee", 1, 0), "ee-pr": ("ee", 2, 1),
    "ff-ss": ("ff", 0, 0), "ff-sh": ("ff", 2, 0), "gg-sm": ("gg", 0, 0), "gg-pr": ("gg", 2, 0),
}
NOBLUE = set()

def strip_red(page):
    hit = False
    for b in page.get_text("dict")["blocks"]:
        for l in b.get("lines", []):
            for s in l["spans"]:
                c = s["color"]; r, g, bl = (c >> 16) & 255, (c >> 8) & 255, c & 255
                if r > 150 and g < 120 and bl < 120 and s["text"].strip():
                    page.add_redact_annot(fitz.Rect(s["bbox"]), fill=False); hit = True
    if hit: page.apply_redactions(images=fitz.PDF_REDACT_IMAGE_NONE, graphics=fitz.PDF_REDACT_LINE_ART_NONE)

def render(d, key):
    p, x0, y0, x1, y1 = BOXES[key]
    pm = d[p - 1].get_pixmap(matrix=fitz.Matrix(Z, Z), clip=fitz.Rect(x0 / K, y0 / K, x1 / K, y1 / K))
    a = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, pm.n)[..., :3].astype(int).copy()
    # red labels ("1° alcohol", "ketone"...) are whitened by color: redacting their text boxes also took the
    # black R and H next to "aldehyde"
    red = (a[..., 0] > 150) & (a[..., 1] < 150) & (a[..., 2] < 150) & (a[..., 0] - a[..., 1] > 60)
    a[ndimage.binary_dilation(red, iterations=2)] = 255
    if key in NOBLUE:
        blue = (a[..., 2] > 150) & (a[..., 0] < 120)
        a[ndimage.binary_dilation(blue, iterations=2)] = 255
    return a

def arrows(mask):
    """Arrows: one connected piece of ink at least 20 pt wide, 1.8–12 pt tall (the head), mostly empty box"""
    lab, n = ndimage.label(mask)
    out = []
    for i, (ys, xs) in enumerate(ndimage.find_objects(lab), 1):
        w, h = xs.stop - xs.start, ys.stop - ys.start
        fill = (lab[ys, xs] == i).sum() / (w * h)
        shaft = (lab[ys, xs] == i).any(axis=0)   # columns with ink
        row = (lab[ys, xs] == i).sum(axis=1).max()  # the fullest row: a straight shaft fills most of the width
        if w > 20 * PT and 1.8 * PT <= h <= 12 * PT and fill < 0.45 and row > 0.88 * w:
            out.append((xs.start, xs.stop, ys.start, ys.stop))
            ARROW_INK[ys, xs] |= lab[ys, xs] == i
    return sorted(out)

def cut(a, part, big):
    mask = a.min(axis=2) < 200
    global ARROW_INK
    ARROW_INK = np.zeros_like(mask)
    arr = arrows(mask)
    if not arr: raise SystemExit("no arrow")
    # an equilibrium arrow is two stacked half arrows: merge arrows that overlap in x
    merged = []
    for x0, x1, y0, y1 in arr:
        if merged and x0 < merged[-1][1]: merged[-1] = (merged[-1][0], max(x1, merged[-1][1]), 0, 0)
        else: merged.append((x0, x1, y0, y1))
    lo = 0 if part == 0 else merged[0][1] if part == 1 else merged[-1][1]
    hi = merged[0][0] if part in (0, 1) and (part == 0 or len(merged) > 1) else mask.shape[1]
    if part == 1: lo, hi = merged[0][1], merged[-1][0]
    mask = mask & ~ARROW_INK     # an arrowhead can touch the product (Ch. 13 l): take the arrows out first
    lab, n = ndimage.label(ndimage.binary_dilation(mask, iterations=6))
    keep, sizes = [], {}
    for i, (ys, xs) in enumerate(ndimage.find_objects(lab), 1):
        cx = (xs.start + xs.stop) / 2
        over_arrow = any(x0 - 4 * PT <= cx <= x1 + 4 * PT for x0, x1, _, _ in merged)
        if lo <= cx <= hi and not over_arrow:
            keep.append(i); sizes[i] = (mask & (lab == i)).sum()
    if keep:   # bits cut off at the box's edge (a heading above, a neighbor's label) go, unless it's the molecule
        main = max(keep, key=lambda i: sizes[i])
        objs = ndimage.find_objects(lab)
        H, W = mask.shape
        def touches(i):
            ys, xs = objs[i - 1]
            return ys.start <= 1 or xs.start <= 1 or ys.stop >= H - 1 or xs.stop >= W - 1
        keep = [i for i in keep if i == main or not touches(i)]
        if big: keep = [main]
    m = np.isin(lab, keep) & mask
    g = np.where(np.isin(lab, keep), a.min(axis=2), 255).astype(float)
    alpha = np.clip((255 - g) * 1.1, 0, 255).astype(np.uint8)
    rows = np.where(alpha.max(1) > 40)[0]; cols = np.where(alpha.max(0) > 40)[0]
    alpha = alpha[max(0, rows[0] - 6):rows[-1] + 7, max(0, cols[0] - 6):cols[-1] + 7]
    rgba = np.zeros(alpha.shape + (4,), np.uint8); rgba[..., 3] = alpha
    return Image.fromarray(rgba)

def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    renders = {k: render(d, k) for k in BOXES}
    for name, (key, part, big) in CUTS.items():
        im = cut(renders[key], part, big)
        im.save(f"{out}/alr-{name}.png")
        if assets:
            sd = f"{assets}/AlcoholRxn/alr-{name}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/alr-{name}.png")
            json.dump({"images": [{"filename": f"alr-{name}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)
    if assets:
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/AlcoholRxn/Contents.json", "w"), indent=2)

main()
