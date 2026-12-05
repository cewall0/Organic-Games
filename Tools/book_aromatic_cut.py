"""Aromatic, Antiaromatic, or Nonaromatic? (Ch. 20): cut each molecule from the book (red/blue labels and arrows whitened).
Boxes are in 110-dpi pixels, like the other book_*_cut.py tools.

usage: book_aromatic_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → Aromaticity/arom-* @2x)"""
import sys, os, json
import fitz
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image

MOLS = {   # name: (pdf page, x0, y0, x1, y1)
    # 20.3.4 polygon rule (p. 544)
    "cyclobutadiene": (568, 350, 515, 410, 580),
    "cp-cation": (568, 470, 515, 535, 590), "benzene": (568, 590, 505, 660, 585),
    # 20.3 and 20.4 (p. 546)
    "20-3a": (570, 120, 215, 225, 255), "20-3b": (570, 290, 185, 375, 250), "20-3c": (570, 440, 185, 545, 255),
    "20-4a": (570, 128, 340, 185, 405), "20-4b": (570, 265, 345, 355, 410), "20-4c": (570, 425, 345, 475, 410),
    "20-4e": (570, 705, 312, 825, 415), "20-4f": (570, 100, 415, 210, 480), "20-4h": (570, 432, 420, 495, 485),
    "20-4d": (570, 540, 328, 650, 405),   # 2H-indene: nonaromatic (Dr. Wallace, 2026-12-05)
    "cyclopentadiene": (570, 355, 760, 415, 845),
    # 20.6 (p. 547)
    "cyclopropene": (571, 345, 145, 400, 220), "cycloheptatrienol": (571, 330, 585, 420, 705),
    "tropylium": (571, 515, 610, 600, 705), "cot": (571, 283, 795, 363, 877), "cot-dianion": (571, 510, 800, 600, 885),
    # 20.6 problems and 20.7 heterocycles (p. 548)
    "cp-anion": (572, 285, 150, 345, 225), "cycloheptatriene": (572, 430, 130, 510, 220), "cp-cation-2": (572, 630, 262, 695, 330),
    "thiophene": (572, 305, 505, 365, 590), "furan": (572, 395, 505, 455, 590), "pyrrole": (572, 475, 485, 535, 590),
    "pyridine": (572, 560, 500, 630, 590),
    # 20.7.1 (p. 549)
    "piperidine": (573, 275, 350, 350, 460), "pyrrolidine": (573, 485, 360, 546, 458),
}
ERASE = {}


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    for name, box in MOLS.items():
        a, _ = render(d, box, True, erase=ERASE.get(name, ()))
        im, _, _ = to_image(a)
        nm = "arom-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/Aromaticity/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


if __name__ == "__main__":
    main()
