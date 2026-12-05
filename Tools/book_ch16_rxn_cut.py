"""Cut each molecule of the book's 16.8 Reaction Summary (PDF pages 478–480) for Name the Reagents: Ch. 16 and
Ch. 16 Reaction Tiles. The summary's layout (stacked steps, a down arrow in the dithiane scheme) doesn't suit
book_ch21_rxn_cut.py's arrow finding, so each molecule gets its own box, in 110-dpi pixels (found by eye).
Red labels ("aldehyde", "carboxylic acid"...) are whitened; ERASE rects whiten stray bits.

usage: book_ch16_rxn_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → Ch16Rxn/c16-<name> @2x)"""
import sys, os, json
import numpy as np
import fitz
from PIL import Image
from scipy import ndimage

K = 110 / 72
Z = 4

MOLS = {   # name: (pdf page, x0, y0, x1, y1)
    # oxidation of alcohols (a, b, d, e)
    "ethanol": (478, 100, 168, 172, 249), "ethanal": (478, 243, 183, 318, 234),
    "propan-2-ol": (478, 103, 296, 174, 376), "acetone": (478, 242, 308, 322, 360),
    "acetic-acid": (478, 386, 642, 467, 697),
    # reduction of carboxylic acids (g, h, i)
    "rcooh": (479, 98, 116, 163, 166), "rch2oh": (479, 210, 125, 274, 158),
    "rcocl": (479, 228, 178, 292, 229), "rcho": (479, 358, 180, 418, 230),
    "rcooch3": (479, 242, 250, 312, 302),
    # alkene/alkyne oxidations (j–q)
    "terminal-alkyne": (479, 103, 392, 192, 413), "methyl-ketone": (479, 366, 376, 442, 431),
    "terminal-alkyne-k": (479, 94, 486, 170, 506), "aldehyde-k": (479, 376, 470, 446, 520),
    "cyclopentene": (479, 104, 572, 154, 624), "dialdehyde": (479, 230, 568, 292, 627),
    "internal-alkyne": (479, 104, 630, 194, 656), "two-acids": (479, 243, 626, 387, 667),
    "methylcyclopentene": (479, 104, 688, 179, 772), "keto-acid": (479, 230, 690, 297, 760),
    "dialkyl-alkyne": (479, 104, 775, 192, 797), "diketone": (479, 266, 763, 354, 797),
    "diol": (479, 106, 853, 182, 910), "ketone-aldehyde": (479, 263, 852, 390, 910),
    # 1,3-dithiane (q), ketones from acids (r) and nitriles (s), acids (t–v)
    "dithiane": (480, 96, 108, 152, 180), "dithiane-r": (480, 201, 108, 262, 182), "aldehyde-q": (480, 308, 124, 357, 177),
    "dithiane-rr": (480, 201, 218, 262, 291), "ketone-q": (480, 303, 232, 362, 284),
    "rcooh-r": (480, 96, 348, 160, 396), "ketone-r": (480, 392, 346, 440, 390),
    "grignard-x": (480, 94, 482, 142, 499), "ketone-s": (480, 377, 465, 419, 512),
    "grignard-br": (480, 94, 579, 152, 599), "acid-t": (480, 308, 562, 368, 614),
    "nitrile": (480, 94, 692, 162, 710), "acid-u": (480, 226, 666, 292, 716),
    "alkylbenzene": (480, 96, 766, 147, 846), "benzoic-acid": (480, 208, 770, 264, 846),
}
ERASE = {   # name: [rects in 110-dpi pixels]: arrow tips and stray marks at a box's edge
    "acid-u": [(262, 660, 284, 673)], "ketone-q": [(300, 248, 307, 266)], "alkylbenzene": [(128, 762, 150, 771)], "dithiane-r": [(222, 177, 236, 184)],
    "ketone-r": [(386, 344, 404, 378)], "rcooch3": [(303, 262, 314, 286.5)],
    "methylcyclopentene": [(158, 698, 182, 733), (167, 733, 182, 746)], "rcooh-r": [(155, 366, 161, 384)],
}


def render(d, name):
    p, x0, y0, x1, y1 = MOLS[name]
    pm = d[p - 1].get_pixmap(matrix=fitz.Matrix(Z, Z), clip=fitz.Rect(x0 / K, y0 / K, x1 / K, y1 / K))
    a = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, pm.n)[..., :3].astype(int).copy()
    red = (a[..., 0] > 150) & (a[..., 1] < 150) & (a[..., 2] < 150) & (a[..., 0] - a[..., 1] > 60)
    a[ndimage.binary_dilation(red, iterations=2)] = 255
    for ex0, ey0, ex1, ey1 in ERASE.get(name, ()):
        r0, r1 = max(0, round((ey0 - y0) / K * Z)), max(0, round((ey1 - y0) / K * Z))
        c0, c1 = max(0, round((ex0 - x0) / K * Z)), max(0, round((ex1 - x0) / K * Z))
        a[r0:r1, c0:c1] = 255
    g = a.min(axis=2).astype(float)   # blue ink (an enol's HO, a boxed H) counts as black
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
    for name in MOLS:
        im = render(d, name); nm = "c16-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/Ch16Rxn/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)
    if assets:
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Ch16Rxn/Contents.json", "w"), indent=2)


main()
