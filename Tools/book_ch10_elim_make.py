"""Ch. 10 Name the Reagents / Reaction Tiles: problems 10.18, 10.19 and 10.21 d (PDF page 300, book p. 276) have no
answer key, so each product is made from the problem's own starting-material drawing: the Br or OH and its bond
whited out, and the C=C's second line drawn (offset 2 pt, shortened, on the ring or concave side, like the book's).
10.21 d draws its own product, so it is cut as is. Reagent images are reused from the 10.10/10.6 cuts.
Boxes are in 110-dpi pixels; bond ends in PDF points (from the page's vector lines).

usage: book_ch10_elim_make.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → ReactionsCh9/bk-r10<x>-sm/-product)"""
import sys, os, json, math
import fitz
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image

P = 300
K = 110 / 72
# name: (sm box, [(carbon, leaving atom end, half width)], [label rects to white], (C=C carbon, carbon, side point))
SM18 = (112, 482, 230, 577)
LOSE18 = [((130.4, 338.0), (130.4, 323.6), (0.45, 0.9))]
BR18 = [(128.6, 314.2, 136.3, 324.7)]
ITEMS = {
    "r10n": (SM18, LOSE18, BR18, ((114.5, 347.3), (130.4, 338.0), (130.4, 352.0))),     # 10.18 NaOH: ethylidenecyclohexane
    "r10o": (SM18, LOSE18, BR18, ((130.4, 338.0), (146.4, 347.4), (130.4, 352.0))),     # 10.18 KOtBu: vinylcyclohexane
    "r10p": ((97, 638, 172, 710), [((92.0, 434.2), (103.3, 425.0), (0.7, 2.4)), ((92.3, 450.5), (104.3, 458.9), (0.7, 2.4))],
             [(103.0, 419.8, 109.3, 428.1), (104.1, 455.3, 110.4, 463.6)], ((92.0, 434.2), (92.3, 450.5), (80.0, 443.0))),
    "r10q": ((306, 624, 397, 706), [((244.85, 429.2), (244.85, 416.6), (0.45, 0.9))], [(242.5, 408.2, 252.6, 417.7)],
             ((244.85, 429.2), (258.75, 437.3), (244.85, 445.0))),                       # 10.19 b H2SO4: styrene
    "r10r": ((488, 636, 597, 709), [((366.4, 450.7), (378.4, 457.7), (0.7, 2.4)), ((366.4, 433.5), (378.4, 426.6), (0.7, 2.4))],
             [(379.3, 454.0, 386.8, 464.1), (379.3, 419.7, 386.8, 429.9)], ((366.4, 433.5), (366.4, 450.7), (351.6, 442.0))),
    "r10s": ((673, 655, 770, 708), [((471.3, 443.0), (471.3, 455.6), (0.45, 0.9))], [(469.5, 454.1, 476.6, 463.6)],
             ((457.4, 434.9), (471.3, 442.9), (471.3, 434.0))),                          # 10.19 d KOtBu: trans-2-pentene
}
ERASE = {"r10r": [(585, 666, 598, 677)]}   # the arrow's tail
CUT = {"r10t": ((436, 958, 537, 1030), (594, 958, 656, 1030))}   # 10.21 d: cyclohexanol, cyclohexene (book's own)


def make(d, sbox, lose, labels, dbl, erase=()):
    nd = fitz.open(); nd.insert_pdf(d, from_page=P - 1, to_page=P - 1); pg = nd[0]
    sh = pg.new_shape()
    for c, x, hw in lose:   # the bond to the leaving group, stopping short of the carbon
        c, x = fitz.Point(c), fitz.Point(x)
        e = (x - c) * (1 / abs(x - c)); n = fitz.Point(-e.y, e.x)
        a, b = c + e * 0.2, x + e * 1.5   # a wedge is narrow at its carbon: start closer
        sh.draw_quad(fitz.Quad(a + n * hw[0], b + n * hw[1], a - n * hw[0], b - n * hw[1])); sh.finish(color=None, fill=(1, 1, 1))
    for r in labels:
        sh.draw_rect(fitz.Rect(r)); sh.finish(color=None, fill=(1, 1, 1))
    c1, c2, side = (fitz.Point(p) for p in dbl)
    e = (c2 - c1) * (1 / abs(c2 - c1)); n = fitz.Point(-e.y, e.x)
    if (side - c1).x * n.x + (side - c1).y * n.y < 0: n = n * -1
    L = abs(c2 - c1)
    sh.draw_line(c1 + n * 2.0 + e * (0.14 * L), c2 + n * 2.0 - e * (0.14 * L))
    sh.finish(color=(0, 0, 0), width=0.56, lineCap=0)
    sh.commit()
    a, _ = render(nd, (1,) + sbox, False, erase=erase)
    return to_image(a)[0]


def save(im, nm, out, assets):
    im.save(f"{out}/{nm}.png")
    if assets:
        sd = f"{assets}/ReactionsCh9/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
        im.save(f"{sd}/{nm}.png")
        json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                   "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    for name, (sbox, lose, labels, dbl) in ITEMS.items():
        a, _ = render(d, (P,) + sbox, False, erase=ERASE.get(name, ()))
        save(to_image(a)[0], f"bk-{name}-sm", out, assets)
        save(make(d, sbox, lose, labels, dbl, ERASE.get(name, ())), f"bk-{name}-product", out, assets)
    for name, (sbox, pbox) in CUT.items():
        for part, box in (("sm", sbox), ("product", pbox)):
            a, _ = render(d, (P,) + box, False)
            save(to_image(a)[0], f"bk-{name}-{part}", out, assets)


if __name__ == "__main__":
    main()
