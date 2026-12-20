"""Pictures that changed in the book's December 2026 corrections (OCME 12_18_26, before the new styling), for images that
first came from the website: 11.25 t and u (Grubbs), 11.25.2 k (alkyne ozonolysis) and 21.14 (Birch of benzoic acid).
Boxes are in 110-dpi pixels. Saved @2x at the same point size as the website images they replace.

usage: book_corrections_cut.py BOOK.pdf ASSETS"""
import sys, os, json
import fitz
sys.path.insert(0, os.path.dirname(__file__))
import book_newbond_cut as nb

nb.Z = 4.44
CUTS = {   # (catalog folder, image): (pdf page, x0, y0, x1, y1), boxes to erase
    ("Reactions", "rxn-r20-sm"): ((342, 506, 705, 578, 748), ()),
    ("Reactions", "rxn-r20-product"): ((342, 703, 690, 818, 767), ()),
    ("Reactions", "rxn-r21-sm"): ((342, 506, 786, 668, 848), ((500, 825, 511, 850),)),
    ("Reactions", "rxn-r21-product"): ((342, 760, 786, 838, 848), ((755, 805, 766, 830),)),
    ("Reactions", "rxn-r34-reagents"): ((343, 275, 892, 332, 935), ((270, 911.5, 340, 916.5),)),
    ("Aromatic", "arom-birch-benzoic"): ((615, 528, 850, 625, 985), ()),
}


def main():
    d, assets = fitz.open(sys.argv[1]), sys.argv[2]
    for (folder, name), (box, erase) in CUTS.items():
        a, _ = nb.render(d, box, False, erase=erase)
        im, _, _ = nb.to_image(a)
        sd = f"{assets}/{folder}/{name}.imageset"; os.makedirs(sd, exist_ok=True)
        im.save(f"{sd}/{name}.png")
        json.dump({"images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "2x"}],
                   "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


if __name__ == "__main__":
    main()
