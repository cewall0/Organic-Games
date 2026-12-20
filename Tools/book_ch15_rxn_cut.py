"""Ch. 15 Name the Reagents / Reaction Tiles: molecules of the 15.11 reaction summary (PDF page 451) and of the answer
key to 15.2–15.5 (PDF page 692). The summary's red labels are whitened; the key's red products come out black.
Boxes are in 110-dpi pixels (several shared with book_triangle_cut.py).

usage: book_ch15_rxn_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → Ch15Rxn/c15-<name> @2x)"""
import sys, os, json
import fitz
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image
import numpy as np
from scipy import ndimage

S, KEY = 451, 692
MOLS = {   # name: (pdf page, x0, y0, x1, y1, whiten colored ink)
    # 15.11 summary (p. 427)
    "d-alcohol": (S, 97, 483, 200, 553, True), "d-alkene": (S, 260, 486, 347, 551, True),
    "j-dms": (S, 108, 973, 162, 1026, True), "j-sulfonium": (S, 238, 968, 335, 1026, True),
    "l-dms": (S, 513, 255, 588, 277, True), "l-dmso": (S, 648, 238, 724, 278, True), "l-sulfone": (S, 788, 238, 864, 296, True),
    "m-alkene": (S, 520, 357, 595, 401, True), "m-epoxide": (S, 710, 357, 787, 413, True),
    "n-alkene": (S, 520, 459, 595, 504, True), "n-bromohydrin": (S, 684, 459, 792, 512, True),
    "o-bromohydrin": (S, 520, 557, 634, 620, True), "o-epoxide": (S, 686, 559, 764, 607, True),
    "p-epoxide": (S, 520, 657, 595, 707, True), "p-bromo": (S, 646, 659, 757, 709, True),
    "q-alkene": (S, 520, 755, 597, 801, True), "q-diol": (S, 666, 755, 770, 803, True),
    "r-epoxide": (S, 517, 846, 570, 912, True), "r-product": (S, 640, 846, 744, 918, True),
    "s-epoxide": (S, 517, 961, 565, 1027, True), "s-product": (S, 642, 966, 720, 1032, True),
    # general-R reactions that are the book's only example (Dr. Wallace: OK case by case)
    "c-alcohols": (S, 95, 395, 265, 421, True), "c-ether": (S, 352, 395, 428, 421, True),
    "f-ether": (S, 105, 600, 180, 624, True), "f-halides": (S, 283, 600, 374, 624, True),
    "h-ether": (S, 105, 790, 183, 813, True), "h-peroxides": (S, 230, 773, 425, 814, True),
    "i-thiol": (S, 112, 874, 173, 898, True), "i-thiolate": (S, 244, 868, 293, 898, True), "i-sulfide": (S, 362, 874, 432, 898, True),
    # answer key (p. 668)
    "2-ethanol": (KEY, 136, 303, 200, 337, False), "2-chloroethane": (KEY, 336, 303, 394, 337, False),
    "2-ipr-oh": (KEY, 138, 360, 202, 410, False), "2-ipr-o": (KEY, 336, 362, 407, 406, False),
    "2-propene": (KEY, 165, 452, 220, 480, False), "2-ether": (KEY, 536, 414, 638, 452, False),
    "3-ether": (KEY, 116, 563, 292, 627, False), "3-products": (KEY, 358, 566, 592, 627, False),
    "4-hexene": (KEY, 128, 688, 234, 720, False), "4-epoxide": (KEY, 586, 733, 692, 782, False),
    "4-bromohydrin": (KEY, 426, 793, 522, 850, False),
    "5-epoxide": (KEY, 388, 1038, 456, 1110, False),
    "5-diol": (KEY, 113, 1023, 202, 1107, False), "5-ether": (KEY, 213, 932, 302, 1012, False),
    "5-bromo": (KEY, 566, 953, 657, 1014, False), "5-alcohol": (KEY, 643, 1020, 737, 1096, False),
}
ERASE = {   # arrow tips and tails at a box's edge, and the key's "B" label
    "3-products": [(356, 582, 364, 594)], "4-epoxide": [(584, 733, 592, 746)], "5-ether": [(288, 970, 307, 1000)],
    "d-alkene": [(258, 508, 267, 518)], "n-bromohydrin": [(682, 476, 694, 486)], "p-bromo": [(644, 676, 662, 687)],
    "o-bromohydrin": [(617, 570, 640, 590)],
    "q-alkene": [(584, 767, 600, 777)], "q-diol": [(664, 771, 684, 779)],
    "s-product": [(640, 985, 660, 995)],
}


def edge_specks(a, small=400):
    """small bits of ink touching the box's edge (an arrow's tip or tail, a neighbor's label): gone"""
    lab, n = ndimage.label(a.min(axis=2) < 200)
    if not n: return a
    a = a.copy()
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    sizes = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    for i in edge:
        if sizes[i - 1] < small: a[lab == i] = 255
    return a


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    if assets:
        os.makedirs(f"{assets}/Ch15Rxn", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Ch15Rxn/Contents.json", "w"), indent=2)
    for name, (p, x0, y0, x1, y1, wh) in MOLS.items():
        a, _ = render(d, (p, x0, y0, x1, y1), wh, erase=ERASE.get(name, ()))
        a = edge_specks(a)
        im, _, _ = to_image(a)
        nm = "c15-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/Ch15Rxn/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


if __name__ == "__main__":
    main()
