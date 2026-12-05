"""Cut the product drawings from the book's 14.10 Reaction Summary (PDF pages 427–428) for Build the Product: Alcohols.
Boxes are in points, found by eye from a 110 dpi render (px / 1.528). Red labels are removed; each crop is trimmed to ink.

usage: book_alcohol_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets, writes Alcohol/al-<id> @2x)"""
import sys, os, json
import numpy as np
from scipy import ndimage
import fitz
from PIL import Image

K = 110 / 72
# id: (pdf page, x0, y0, x1, y1) in 110-dpi pixels
BOXES = {
    "a": (427, 292, 160, 350, 200),
    "d": (427, 222, 452, 296, 502), "e": (427, 222, 515, 296, 580), "f": (427, 222, 588, 296, 652),
    "g": (427, 222, 660, 296, 708), "h": (427, 222, 718, 296, 778), "i": (427, 222, 792, 296, 852),
    "j": (427, 222, 866, 296, 908), "k": (427, 222, 925, 296, 982), "l": (427, 222, 1006, 296, 1062),
    "m": (427, 628, 118, 704, 162), "n": (427, 628, 178, 704, 234), "o": (427, 628, 250, 704, 308),
    "p": (427, 628, 310, 704, 356), "q": (427, 628, 368, 704, 422), "r": (427, 628, 440, 704, 497),
    "u": (427, 640, 728, 740, 795), "v": (427, 640, 845, 750, 908),
    "x": (428, 366, 300, 465, 368), "y": (428, 226, 412, 322, 478),
}

def strip_red(page):
    hit = False
    for b in page.get_text("dict")["blocks"]:
        for l in b.get("lines", []):
            for s in l["spans"]:
                c = s["color"]; r, g, bl = (c >> 16) & 255, (c >> 8) & 255, c & 255
                if r > 150 and g < 120 and bl < 120 and s["text"].strip():
                    page.add_redact_annot(fitz.Rect(s["bbox"]), fill=False); hit = True
    if hit: page.apply_redactions(images=fitz.PDF_REDACT_IMAGE_NONE, graphics=fitz.PDF_REDACT_LINE_ART_NONE)

def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    for p in {b[0] for b in BOXES.values()}: strip_red(d[p - 1])
    for key, (p, x0, y0, x1, y1) in BOXES.items():
        rect = fitz.Rect(x0 / K, y0 / K, x1 / K, y1 / K)
        pm = d[p - 1].get_pixmap(matrix=fitz.Matrix(4, 4), clip=rect)
        a = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, pm.n)[..., :3]
        # keep only the product: the biggest blob of ink (bonds and their atom labels merge when thickened);
        # arrowheads and bits of neighboring labels are dropped
        mask = a.min(axis=2) < 200
        lab, n = ndimage.label(ndimage.binary_dilation(mask, iterations=8))
        if n > 1:
            sizes = ndimage.sum(mask, lab, range(1, n + 1))
            edge = set(np.unique(np.concatenate([lab[0], lab[:, 0]]))) - {0}   # cut off at the top or left edge
            keep = [i + 1 for i in range(n) if i + 1 not in edge]
            big = max(sizes[i - 1] for i in keep)
            keep = [i for i in keep if sizes[i - 1] >= 0.1 * big]
            a = a.copy(); a[~np.isin(lab, keep)] = 255
        ink = np.where(a.min(axis=2) < 200)
        im = Image.fromarray(a.copy())
        if len(ink[0]):
            pad = 6
            im = im.crop((max(ink[1].min() - pad, 0), max(ink[0].min() - pad, 0),
                          min(ink[1].max() + pad, pm.width), min(ink[0].max() + pad, pm.height)))
        # black ink on transparent, like the carbonyl drawings
        g = np.array(im)[..., :3].min(axis=2).astype(float)
        rgba = np.zeros(g.shape + (4,), np.uint8); rgba[..., 3] = np.clip((255 - g) * 1.1, 0, 255).astype(np.uint8)
        out_im = Image.fromarray(rgba)
        out_im.save(f"{out}/al-{key}.png")
        if assets:   # the 4x render goes in as @2x: the same size as Carbonyl/co-*
            sd = f"{assets}/Alcohol/al-{key}.imageset"; os.makedirs(sd, exist_ok=True)
            out_im.save(f"{sd}/al-{key}.png")
            json.dump({"images": [{"filename": f"al-{key}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)
    if assets:
        os.makedirs(f"{assets}/Alcohol", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Alcohol/Contents.json", "w"), indent=2)

main()
