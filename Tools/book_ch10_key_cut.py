"""Ch. 10 Name the Reagents / Reaction Tiles: the five 10.10 reactions from the answer key (PDF page 683, book p. 659),
cut as starting material / reagents / product like book_split.py's bk-* pieces. The key's products are red: they
come out black. Boxes are in 110-dpi pixels, measured on a gridded zoom.

usage: book_ch10_key_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → ReactionsCh9/bk-r10<x>-<part> @2x)"""
import sys, os, json
import fitz
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image

P = 683
RXNS = {   # name: (sm box, reagents box, product box)
    "r10i": ((101, 882, 192, 940), (225, 889, 266, 906), (291, 882, 368, 937)),   # 10.10 a) NaOEt: Saytzeff
    "r10j": ((397, 882, 505, 940), (530, 887, 568, 905), (594, 880, 660, 937)),   # 10.10 b) KOtBu: Hofmann
    "r10k": ((99, 944, 192, 997), (212, 950, 279, 964), (291, 944, 368, 994)),     # 10.10 c) Zn/acetic acid
    "r10l": ((410, 947, 487, 991), (518, 950, 559, 968), (588, 944, 631, 994)),    # 10.10 d) H2SO4
    "r10m": ((99, 1010, 186, 1066), (222, 1020, 242, 1038), (279, 1011, 351, 1072)),  # 10.10 e) KI
}


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    for name, boxes in RXNS.items():
        for part, box in zip(("sm", "reagents", "product"), boxes):
            a, _ = render(d, (P,) + box, False)
            im, _, _ = to_image(a)
            nm = f"bk-{name}-{part}"
            im.save(f"{out}/{nm}.png")
            if assets:
                sd = f"{assets}/ReactionsCh9/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
                im.save(f"{sd}/{nm}.png")
                json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                           "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


if __name__ == "__main__":
    main()
