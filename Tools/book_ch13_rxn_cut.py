"""Cut the starting material and product of each reaction in the book's 13.8 Reaction Summary (PDF pages 404–405)
for Name the Reagents: Ch. 13 (a copy of book_alcohol_rxn_cut.py with Ch. 13's boxes). Each reaction's box is given in 110-dpi pixels (found by eye). Red labels are
whitened; arrows are found (long, flat ink with a head) and the reagent text over and under them dropped. Then:
part 0 = left of the first arrow, part 1 = between the first and last arrow, part 2 = right of the last arrow.
`big` keeps only the largest molecule of a part (drops "+ H₂O", "+ SOCl₂"...). `noblue` whitens blue ink first.

usage: book_alcohol_rxn_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → Ch13Rxn/c13-<name> @2x)"""
import sys, os, json
import numpy as np
import fitz
from PIL import Image
from scipy import ndimage

K = 110 / 72
Z = 4                 # 288 dpi
PT = Z                # pixels per point at this zoom

BOXES = {   # key: (pdf page, x0, y0, x1, y1)
    "a": (404, 100, 145, 262, 185), "b": (404, 100, 225, 262, 265), "c": (404, 92, 305, 300, 362),
    "d": (404, 92, 438, 300, 495), "e": (404, 92, 545, 300, 612), "f": (404, 92, 680, 300, 746),
    "g": (404, 92, 812, 362, 880), "h": (404, 84, 962, 450, 1036),
    "l": (404, 505, 142, 735, 248), "m": (404, 505, 288, 705, 398), "n": (404, 505, 445, 745, 482),
    "o": (404, 505, 545, 765, 582), "p": (404, 505, 692, 705, 755), "q": (404, 505, 770, 712, 838),
    "r": (404, 505, 852, 712, 918), "s": (404, 505, 935, 712, 1002), "t": (404, 505, 1012, 765, 1074),
    "u": (405, 95, 104, 308, 175), "v": (405, 100, 222, 400, 252), "w": (405, 100, 310, 300, 342),
    "hh1": (405, 100, 378, 272, 432), "hh2": (405, 276, 378, 450, 432),
    "ii": (405, 508, 82, 702, 142), "jj": (405, 508, 152, 702, 212), "kk": (405, 508, 222, 702, 282),
    "ll": (405, 508, 288, 722, 348),
}
# asset name: (box, part, keep only the biggest molecule)
CUTS = {
    **{f"{k}-sm": (k, 0, 0) for k in BOXES},
    **{f"{k}-pr": (k, 2, 1 if k in ("o", "t") else 0) for k in BOXES},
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
        im.save(f"{out}/c13-{name}.png")
        if assets:
            sd = f"{assets}/Ch13Rxn/c13-{name}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/c13-{name}.png")
            json.dump({"images": [{"filename": f"c13-{name}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)
    if assets:
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Ch13Rxn/Contents.json", "w"), indent=2)

main()
