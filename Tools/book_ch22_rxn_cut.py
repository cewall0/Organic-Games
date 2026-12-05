"""Cut each molecule of the Ch. 22 reaction exercises' answer key (22.3–22.14, PDF pages 704–707) for Name the Reagents:
Ch. 22 and Ch. 22 Reaction Tiles. Products are drawn in red in the key: they come out black, like the starting
materials. Boxes are in 110-dpi pixels (found by eye), inside the key's answer boxes.

usage: book_ch22_rxn_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets → Ch22Rxn/c22-<name> @2x)"""
import sys, os, json
import fitz
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image

MOLS = {   # name: (pdf page, x0, y0, x1, y1)
    # 22.3 SN2 (p. 680)
    "cl-cp": (704, 96, 621, 178, 671), "amine-cp": (704, 268, 621, 362, 671),
    "ots": (704, 378, 618, 449, 671), "nitrile-b": (704, 559, 621, 626, 671),
    "neo-i": (704, 96, 670, 175, 719), "neo-nhet": (704, 293, 675, 394, 732),
    "benzyl-br": (704, 412, 673, 502, 730), "benzyl-cn": (704, 569, 681, 664, 726),
    "propyl-i": (704, 99, 733, 156, 789), "nme2": (704, 288, 736, 372, 789),
    # 22.4 nitriles to amines
    "cy-cn": (704, 99, 840, 193, 889), "cy-ch2nh2": (704, 286, 840, 413, 889),
    "alkyl-br": (704, 431, 840, 524, 886), "alkyl-nh2": (704, 618, 840, 750, 889),
    # 22.5 imines
    "cyclohexanone": (704, 99, 944, 168, 1004), "n-me-amine": (704, 241, 940, 314, 1004),
    "benzyl-oh": (704, 344, 951, 390, 1001), "benzylamine": (704, 455, 951, 505, 1004),
    # 22.6 amides to amines (p. 681)
    "amide-a": (705, 98, 110, 179, 171), "amine-a": (705, 261, 133, 346, 171),
    "amide-b": (705, 362, 107, 439, 175), "amine-b": (705, 491, 133, 564, 175),
    # 22.7 nitration and reduction
    "propylbenzene": (705, 133, 244, 187, 356), "nitro": (705, 279, 226, 359, 358), "aniline-p": (705, 455, 214, 505, 356),
    # 22.8 diazonium salts
    "aniline": (705, 135, 510, 187, 593), "diazonium": (705, 262, 500, 328, 605),
    "ar-f": (705, 195, 392, 247, 476), "ar-cn": (705, 350, 390, 403, 473), "ar-br": (705, 399, 451, 453, 534),
    "ar-cl": (705, 403, 535, 455, 617), "ar-oh": (705, 403, 616, 455, 701), "ar-h": (705, 330, 660, 383, 712),
    "ar-i": (705, 216, 644, 268, 726),
    # 22.9 acid chloride, amide
    "benzoic": (705, 98, 758, 179, 823), "benzoyl-cl": (705, 295, 762, 376, 826), "amide-et": (705, 521, 755, 631, 823),
    # 22.10, 22.12 amides by heating (p. 682)
    "benzoic-10": (706, 98, 140, 179, 193), "benzamide": (706, 352, 142, 435, 200),
    "ester-12": (706, 98, 544, 183, 601), "benzamide-12": (706, 362, 545, 446, 606),
    # 22.13 nitrile + Grignard
    "cp-cn": (706, 98, 851, 179, 934), "cp-ketone": (706, 236, 868, 323, 920),
    # 22.14 (p. 683)
    "butyronitrile": (707, 98, 110, 201, 189), "methyl-ketone": (707, 303, 113, 403, 178),
    "cp-ch2br": (707, 98, 199, 194, 263), "cp-acid": (707, 293, 196, 424, 254),
    "ipr-cn": (707, 98, 271, 176, 352), "ipr-acid": (707, 276, 275, 359, 340),
    "alkyl-br-d": (707, 98, 358, 173, 417), "ketone-d": (707, 277, 358, 413, 414),
    "aniline-e": (707, 284, 464, 351, 500), "benzonitrile": (707, 467, 462, 527, 500),
}
ERASE = {   # name: [rects in 110-dpi pixels]: arrow ends and stray marks at a box's edge
    "cyclohexanone": [(160, 972, 170, 984)], "benzyl-br": [(496, 706, 506, 716)], "benzyl-oh": [(383, 972, 392, 984)], "benzylamine": [(450, 970, 462, 982)],
    "amine-b": [(485, 128, 495, 140)], "ar-i": [(257, 630, 270, 664)], "ester-12": [(174, 565, 182, 580)],
    "cp-cn": [(160, 876, 185, 940)], "butyronitrile": [(195, 145, 202, 153)],
}


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    if assets:
        os.makedirs(f"{assets}/Ch22Rxn", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Ch22Rxn/Contents.json", "w"), indent=2)
    for name, box in MOLS.items():
        a, _ = render(d, box, False, erase=ERASE.get(name, ()))
        im, _, _ = to_image(a)
        nm = "c22-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/Ch22Rxn/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


if __name__ == "__main__":
    main()
