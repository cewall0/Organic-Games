"""Triangle Reactions (Ch. 11, 14, 15): each starting molecule (an alkene or an epoxide) as the book draws it, with its
skeletal carbons found from the bond lines, and the book's product (in its colors). Boxes are in 110-dpi pixels, like the
other book_*_cut.py tools. The app picks the two triangle carbons from the numbered sites (see tr-*-sites.png).

usage: book_triangle_cut.py BOOK.pdf OUTDIR [ASSETS]
  OUTDIR gets tr-*.png, tr-*-answer.png, tr-*-sites.png (debug, carbons numbered) and sites.json.
  ASSETS: Assets.xcassets → Triangle/tr-* @2x, and the carbons go to ASSETS/../Plus/TriangleSites.swift"""
import sys, os, json, math
import fitz
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image, to_color, merge
from book_nucelec_cut import atoms
from book_resonance_cut import restore

# name: (pdf page, start box, product box, whiten the start's colored ink)
MOLS = {
    "11-3c": (684, (400, 345, 460, 397), (550, 345, 612, 397), True),
    "11-3d": (684, (625, 345, 680, 397), (790, 340, 860, 400), True),
    "11-5c": (684, (90, 665, 186, 725), (277, 655, 445, 728), True),
    "15-2": (692, (165, 452, 220, 480), (538, 416, 636, 450), False),
    "15-5b": (692, (388, 1038, 456, 1110), (213, 935, 306, 1010), True),
    "15-5c": (692, (388, 1038, 456, 1110), (565, 950, 662, 1003), True),
    "15-5d": (692, (388, 1038, 456, 1110), (642, 1025, 748, 1100), True),
    "15-11b": (451, (108, 278, 175, 319), (278, 278, 349, 333), True),
    "15-11n": (451, (494, 458, 592, 503), (677, 458, 788, 507), True),
    "15-11p": (451, (494, 652, 592, 699), (670, 650, 792, 703), True),
    "15-11r": (451, (517, 846, 568, 912), (642, 846, 742, 918), True),
    "15-11s": (451, (517, 961, 563, 1027), (644, 966, 718, 1032), True),
    "15-10-1": (449, (178, 412, 312, 499), (458, 568, 582, 655), True),
    "15-10-3": (450, (138, 215, 203, 291), (682, 204, 795, 300), True),
    "15-10-4": (450, (255, 570, 331, 646), (633, 559, 759, 674), True),
    "14-grignard": (398, (298, 246, 379, 335), (632, 233, 732, 337), True),
    "11-24-4": (340, (312, 898, 397, 1002), (667, 902, 775, 1052), True),
}
ERASE = {"11-5c": [(176, 700, 187, 708), (86, 698, 97, 727)], "14-grignard": [(379, 274, 392, 286)], "15-11n": [(476, 486, 506, 516)], "11-3c": [(451, 369, 462, 378), (394, 378, 405, 398)],
         "15-11p": [(476, 676, 510, 712)], "15-10-4": [(322, 594, 345, 607)]}
REDGONE = {"11-24-4"}   # a black product with the book's red callout arrow touching it
AERASE = {"15-5b": [(288, 970, 307, 1000)], "15-11s": [(640, 980, 657, 998)], "15-11n": [(668, 477, 691, 487)]}


def lines(page, clip):
    """bond lines inside clip, any ink but blue (the arrows), as (x1, y1, x2, y2)"""
    out = []
    for dr in page.get_drawings():
        c = dr.get("color") or dr.get("fill")
        if c is None or (c[2] > 0.5 and c[0] < 0.4): continue
        for it in dr["items"]:
            if it[0] != "l": continue
            p, q = it[1], it[2]
            if not (clip.contains(p) and clip.contains(q)) or math.dist(p, q) < 3: continue
            out.append((p.x, p.y, q.x, q.y))
    return out


def save(im, nm, out, assets):
    im.save(f"{out}/{nm}.png")
    if assets:
        sd = f"{assets}/Triangle/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
        im.save(f"{sd}/{nm}.png")
        json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                   "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    if assets:
        os.makedirs(f"{assets}/Triangle", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Triangle/Contents.json", "w"), indent=2)
    d = fitz.open(pdf)
    F = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 20)
    data = {}
    for name, (pg, sbox, pbox, wh) in MOLS.items():
        page = d[pg - 1]
        a, clip = render(d, (pg, *sbox), wh, erase=ERASE.get(name, ()))
        if wh:
            raw, _ = render(d, (pg, *sbox), False)
            a = restore(page, clip, a, raw)
        im, top, left = to_image(a)
        nm = "tr-" + name
        save(im, nm, out, assets)
        ac, _ = render(d, (pg, *pbox), False, red=name in REDGONE, erase=AERASE.get(name, ()))
        aim, _, _ = to_color(ac)
        save(aim, nm + "-answer", out, assets)
        W, H = im.size
        Z = a.shape[1] / clip.width
        def px(x, y): return ((x - clip.x0) * Z - left, (y - clip.y0) * Z - top)
        ats = atoms(page, clip, 6.5)
        mains = [b["main"] for b in merge(lines(page, clip))]
        groups = []
        for sg in mains:
            if math.dist(sg[:2], sg[2:]) < 4: continue
            for p in (sg[:2], sg[2:]):
                for g in groups:
                    if math.dist(p, g[0]) < 3: g[1].append(p); break
                else: groups.append((p, [p]))
        sites = []
        for _, ps in groups:
            v = (sum(q[0] for q in ps) / len(ps), sum(q[1] for q in ps) / len(ps))
            if all(math.dist(v, (x, y)) > 5 for _, x, y in ats):
                sites.append(("C", *px(*v)))
        dbg = Image.new("RGB", im.size, "white"); dbg.paste(Image.new("RGB", im.size, (150, 150, 150)), mask=im.split()[3])
        g = ImageDraw.Draw(dbg)
        for i, (k, x, y) in enumerate(sites):
            c = [(230, 0, 0), (0, 130, 0), (0, 0, 230), (200, 0, 200), (0, 150, 150), (200, 120, 0)][i % 6]
            g.ellipse([x - 5, y - 5, x + 5, y + 5], outline=c, width=3)
            g.text((x + 5, y - 10), str(i), fill=c, font=F)
        dbg.save(f"{out}/{nm}-sites.png")
        data[nm] = [[k, round(x / W, 4), round(y / H, 4)] for k, x, y in sites]
    json.dump(data, open(f"{out}/sites.json", "w"), indent=1)
    if assets:
        lines_ = ["// Generated by Tools/book_triangle_cut.py: the skeletal carbons in each starting molecule of",
                  "// Triangle Reactions, as (symbol, x, y) in fractions of the image.",
                  "", "let triangleSites: [String: [(String, Double, Double)]] = ["]
        for k, v in data.items():
            lines_.append(f'    "{k}": [' + ", ".join(f'("{s[0]}", {s[1]}, {s[2]})' for s in v) + "],")
        lines_.append("]")
        open(os.path.join(os.path.dirname(assets.rstrip("/")), "Plus", "TriangleSites.swift"), "w").write("\n".join(lines_) + "\n")


if __name__ == "__main__":
    main()
