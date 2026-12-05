"""Which Is More Acidic? (Ch. 5): cut each drawn molecule of a pair from the book's question pages (red labels whitened).
Typed formulas (5.3, 5.4, 5.8) are set as text in the app. Boxes are in 110-dpi pixels, like the other book_*_cut.py tools.

usage: book_acid_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → Acid/ab-* @2x)"""
import sys, os, json
import fitz
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image

MOLS = {   # name: (pdf page, x0, y0, x1, y1)
    # 5.2.2 worked example (p. 117)
    "ethanol": (141, 315, 560, 425, 612), "acetic-acid": (141, 497, 520, 605, 614),
    # 5.5 (p. 119)
    "phenol": (143, 262, 642, 325, 748), "cyclohexanol": (143, 350, 642, 419, 748),
    "hydroxyacetone": (143, 468, 674, 554, 742), "acetic-acid-2": (143, 580, 677, 644.3, 733),
    # 5.2.3 worked example (p. 119)
    "cl3-ethanol": (143, 325, 920, 443, 1032), "h3-ethanol": (143, 497, 920, 607, 1024),
    # 5.6 (p. 123)
    "f-ch2oh": (147, 150, 200, 251, 230), "br-ch2oh": (147, 279, 200, 392, 230),
    "cyclopentanol": (147, 497, 174, 619, 249), "propanol": (147, 703, 192, 781, 231),
    "br-ch2oh-2": (147, 162, 313, 266, 343), "br-cme2oh": (147, 315, 286, 419, 378),
    "cl-far": (147, 488, 287, 633, 345), "cl-near": (147, 680, 287, 784, 380),
    # 5.2.4 worked example (p. 123)
    "alkyne": (147, 274, 1010, 407, 1030), "alkene": (147, 438, 989, 526, 1073), "alkane": (147, 562, 985, 660, 1065),
}
ERASE = {}


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    if assets:
        os.makedirs(f"{assets}/Acid", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Acid/Contents.json", "w"), indent=2)
    for name, box in MOLS.items():
        a, _ = render(d, box, True, erase=ERASE.get(name, ()))
        im, _, _ = to_image(a)
        nm = "ab-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/Acid/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


if __name__ == "__main__":
    main()
