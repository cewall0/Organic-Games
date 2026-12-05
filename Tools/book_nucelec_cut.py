"""Find the Nucleophile (Ch. 8, exercise 8.5): cut each molecule from the question page (the ⊕ targets and the blue example
arrow removed) with every tappable site in it: each bond (the book's vector lines, double/triple merged) and each atom
symbol in the text (O, N, Li, Al, Na, Mg, Br, C, H...). The answer-key drawing (red arrow and notes) is cut in color.
Boxes are in 110-dpi pixels, like the other book_*_cut.py tools.

usage: book_nucelec_cut.py BOOK.pdf OUTDIR [ASSETS]
  OUTDIR gets ne-*.png, ne-*-sites.png (debug, sites numbered) and sites.json.
  ASSETS: Assets.xcassets → NucElec/ne-* @2x, and the sites go to ASSETS/../Plus/NucElecSites.swift"""
import sys, os, json, math, re
import numpy as np
import fitz
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image, to_color, merge, K, Z

NUC = {   # name: (question box on p. 185, answer box on p. 649), PDF pages 209 and 673
    "nanh2": ((355, 165, 425, 222), (349, 108, 412, 162)),
    "kotbu": ((505, 165, 622, 258), (495, 108, 620, 192)),
    "nh3": ((680, 175, 770, 245), (650, 108, 728, 186)),
    "buli": ((138, 268, 292, 328), (140, 203, 292, 264)),
    "alh4-ion": ((325, 265, 460, 348), (318, 203, 446, 277)),
    "thf": ((530, 270, 615, 345), (450, 203, 630, 305)),
    "bumgbr": ((622, 272, 792, 330), (595, 208, 762, 264)),
    "nh2-anion": ((195, 368, 270, 440), (193, 293, 267, 367)),
    "butyl-anion": ((310, 380, 470, 435), (300, 283, 449, 362)),
    "ether": ((505, 380, 625, 425), (488, 303, 600, 352)),
    "pyridine": ((660, 375, 772, 440), (633, 293, 727, 367)),
    "propyne": ((155, 455, 280, 515), (158, 378, 282, 437)),
    "alkene": ((335, 455, 470, 540), (323, 373, 462, 457)),
    "methanol": ((505, 470, 630, 508), (486, 383, 602, 427)),
    "nacc": ((645, 460, 782, 510), (590, 378, 787, 457)),
    "tbuok": ((265, 570, 335, 612), (215, 478, 352, 545)),
    "benzene": ((375, 555, 475, 640), (368, 463, 467, 537)),
    "lialh4": ((530, 558, 598, 608), (468, 468, 602, 545)),
    "epoxide": ((670, 565, 760, 610), (638, 473, 727, 532)),
}
QPAGE, APAGE = 209, 673
# Find the Electrophile (exercise 8.6, p. 187 = PDF 211; answers p. 649 = PDF 673). The ⊖•• nucleophile marks are erased.
ELEC = {
    "tbu-cation": ((155, 168, 292, 268), (175, 635, 292, 725)),
    "hcl": ((310, 168, 405, 250), (315, 635, 405, 705)),
    "h2so4": ((440, 168, 632, 277), (435, 635, 615, 733)),
    "alcl3": ((638, 168, 796, 262), (625, 635, 745, 716)),
    "ch3br": ((160, 278, 270, 335), (175, 730, 268, 785)),
    "acetone": ((310, 278, 434, 360), (315, 730, 432, 832)),
    "propanol": ((450, 278, 631, 345), (437, 732, 610, 850)),
    "co2": ((628, 278, 775, 335), (625, 730, 740, 780)),
    "borane": ((160, 365, 340, 492), (170, 822, 318, 930)),
    "epoxide": ((360, 368, 440, 455), (337, 822, 502, 932)),
    "mesylate": ((520, 368, 795, 497), (560, 818, 795, 982)),
    "ester": ((160, 505, 330, 605), (155, 943, 330, 1060)),
    "febr3": ((395, 505, 540, 595), (390, 943, 522, 1050)),
    "iodide": ((612, 505, 790, 600), (548, 984, 700, 1095)),
}
EPAGE = 211
# Draw the Arrow (exercise 8.7, p. 188 = PDF 212; answers p. 650 = PDF 674): each framed pair, cut inside its frame
QCOL, QROW = ((100, 325), (352, 577), (606, 831)), ((154, 289), (314, 449), (476, 610), (639, 773), (796, 931))
ACOL, AROW = ((90, 304), (330, 545), (573, 787)), ((154, 282), (307, 435), (461, 589), (617, 744), (767, 895))
ARROW = {}
for _i, _n in enumerate(["meo-methyl", "propynide-acetone", "amide-hcl", "alkene-bh3", "alkene-br", "acetone-h2so4",
                         "grignard-acetone", "nacc-acetone", "hydride-formaldehyde", "nh3-proton", "nacc-ch3br",
                         "benzene-alcl3", "benzene-no2", "epoxide-proton", "water-tbu"]):
    _r, _c = divmod(_i, 3)
    ARROW[_n] = ((QCOL[_c][0], QROW[_r][0], QCOL[_c][1], QROW[_r][1]), (ACOL[_c][0], AROW[_r][0], ACOL[_c][1], AROW[_r][1]))
EXTRA = {"ne-bumgbr": [(9, 11)]}
DROP = {"ar-grignard-acetone": [13, 14]}   # "corners" that are only the ends of the text dash in CH₂—MgBr   # a bond the book draws as a text dash: between these two atom sites (C of CH₂ and Mg)
AERASE = {"ne-thf": [(595, 225, 632, 262)], "ne-nacc": [(580, 380, 604, 411)],
          "el-epoxide": [(320, 795, 356, 838), (437, 815, 505, 856)], "el-mesylate": [(555, 815, 607, 849)],
          "el-acetone": [(358, 816, 392, 840)], "el-h2so4": [(448, 727, 482, 740)], "el-propanol": [(490, 725, 550, 739)]}   # the next molecule's H₃C– in the answer crop


def circles(page, clip, loose=False):
    """the ⊕ / ⊖ marks: small round drawings, and whether each is a ⊕ (a vertical line inside)"""
    rs = [dr["rect"] for dr in page.get_drawings()
          if (clip.intersects(dr["rect"]) if loose else clip.contains(dr["rect"])) and 3.3 < dr["rect"].width < 10 and 3.3 < dr["rect"].height < 10
          and any(it[0] == "c" for it in dr["items"])]
    vert = [(it[1], it[2]) for dr in page.get_drawings() for it in dr["items"] if it[0] == "l" and abs(it[1].x - it[2].x) < 0.3]
    vert += [(fitz.Point(it[1].x0, it[1].y0), fitz.Point(it[1].x0, it[1].y1)) for dr in page.get_drawings() for it in dr["items"]
             if it[0] == "re" and it[1].width < 1.2 and it[1].height > 1.5]
    return [(r, any(r.contains(fitz.Point(p.x, (p.y + q.y) / 2)) for p, q in vert)) for r in rs]


def segs(page, clip, gone):
    out = []
    for dr in page.get_drawings():
        for it in dr["items"]:
            if it[0] == "l": p, q = it[1], it[2]
            elif it[0] == "re":
                r = it[1]
                if r.width < 1.3 and r.height > 3: p, q = fitz.Point(r.x0 + r.width / 2, r.y0), fitz.Point(r.x0 + r.width / 2, r.y1)
                elif r.height < 1.3 and r.width > 3: p, q = fitz.Point(r.x0, r.y0 + r.height / 2), fitz.Point(r.x1, r.y0 + r.height / 2)
                else: continue
            else: continue
            if not (clip.contains(p) and clip.contains(q)) or math.dist(p, q) < 3: continue
            m = fitz.Point((p.x + q.x) / 2, (p.y + q.y) / 2)
            if any(fitz.Rect(g.x0 - 1, g.y0 - 1, g.x1 + 1, g.y1 + 1).contains(m) for g in gone): continue
            out.append((p.x, p.y, q.x, q.y))
    return out


def atoms(page, clip, minsize=9):
    """each element symbol in the text: an uppercase letter and any lowercase after it (subscripts and charges skipped)"""
    out = []
    for b in page.get_text("rawdict")["blocks"]:
        for l in b.get("lines", []):
            for s in l["spans"]:
                if s["size"] < minsize: continue
                cs = s["chars"]; i = 0
                while i < len(cs):
                    c = cs[i]
                    if c["c"].isupper():
                        j = i + 1
                        while j < len(cs) and cs[j]["c"].islower(): j += 1
                        x0, y0, x1, y1 = cs[i]["bbox"][0], cs[i]["bbox"][1], cs[j - 1]["bbox"][2], cs[i]["bbox"][3]
                        m = fitz.Point((x0 + x1) / 2, y0 + (y1 - y0) * 0.55)
                        if clip.contains(m): out.append(("".join(x["c"] for x in cs[i:j]), m.x, m.y))
                        i = j
                    else: i += 1
    return out


def save(im, nm, out, assets):
    im.save(f"{out}/{nm}.png")
    if assets:
        sd = f"{assets}/NucElec/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
        im.save(f"{sd}/{nm}.png")
        json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                   "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    if assets:
        os.makedirs(f"{assets}/NucElec", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/NucElec/Contents.json", "w"), indent=2)
    d = fitz.open(pdf)
    qp = d[QPAGE - 1]
    data = {}
    F = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 26)
    for prefix, items, qpage, apage in (("ne-", NUC, QPAGE, APAGE), ("el-", ELEC, EPAGE, APAGE), ("ar-", ARROW, 212, 674)):
        cut_set(d, d[qpage - 1], qpage, apage, prefix, items, out, assets, data, F)
    json.dump(data, open(f"{out}/sites.json", "w"), indent=1)
    if assets:
        lines = ["// Generated by Tools/book_nucelec_cut.py: every tappable site in each Ch. 8 drawing, as",
                 "// (kind, x1, y1, x2, y2) in fractions of the image. kind is \"bond\" or the atom's symbol (an atom is a point).",
                 "", "let nucElecSites: [String: [(String, Double, Double, Double, Double)]] = ["]
        for k, v in data.items():
            lines.append(f'    "{k}": [' + ", ".join(f'("{s[0]}", {s[1]}, {s[2]}, {s[3]}, {s[4]})' for s in v) + "],")
        lines.append("]")
        open(os.path.join(os.path.dirname(assets.rstrip("/")), "Plus", "NucElecSites.swift"), "w").write("\n".join(lines) + "\n")


def cut_set(d, qp, qpage, apage, prefix, items, out, assets, data, F):
    elec = prefix == "el-"
    pair = prefix == "ar-"   # both molecules kept whole, charges and all
    for name, (qbox, abox) in items.items():
        clip = fitz.Rect(*(v / K for v in qbox))
        cs = circles(qp, clip, elec)
        gone = [r for r, _ in cs]   # no tappable sites inside any charge circle
        if elec:   # the ⊖•• nucleophile marks go (with their dots, just right of the circle); a molecule's own ⊕ stays
            erase = [(g.x0 * K - 1.5, g.y0 * K - 1.5, g.x1 * K + 16, g.y1 * K + 6) for g, plus in cs if not plus]
        elif pair:
            erase = []
        else:      # only the ⊕ targets go
            erase = [(g.x0 * K - 1.5, g.y0 * K - 1.5, g.x1 * K + 1.5, g.y1 * K + 1.5) for g, plus in cs if plus]
        a, clip = render(d, (qpage, *qbox), True, erase=erase)
        im, top, left = to_image(a)
        nm = prefix + name
        save(im, nm, out, assets)
        ac, _ = render(d, (apage, *abox), False, erase=AERASE.get(prefix + name, ()))
        aim, _, _ = to_color(ac)
        save(aim, nm + "-answer", out, assets)
        W, H = im.size
        def px(x, y): return ((x - clip.x0) * Z - left, (y - clip.y0) * Z - top)
        sites = []
        for b in merge(segs(qp, clip, gone)):
            xs = [p for s in b["segs"] for p in (px(s[0], s[1]), px(s[2], s[3]))]
            cx = sum(p[0] for p in xs) / len(xs); cy = sum(p[1] for p in xs) / len(xs)
            (ax, ay), (bx, by) = px(*b["main"][:2]), px(*b["main"][2:])
            mx, my = (ax + bx) / 2, (ay + by) / 2
            sites.append(("bond", ax + cx - mx, ay + cy - my, bx + cx - mx, by + cy - my))
        ats = atoms(qp, clip, 7 if pair else 9)
        for sym, x, y in ats:
            X, Y = px(x, y)
            sites.append((sym, X, Y, X, Y))
        if elec or pair:   # skeletal carbons: line ends that meet, or a line's free end, away from any atom label
            ends = [p for sg in ([b["main"] for b in merge(segs(qp, clip, gone))] if pair else segs(qp, clip, gone)) if math.dist(sg[:2], sg[2:]) > (5 if pair else 8) for p in ((sg[0], sg[1]), (sg[2], sg[3]))]
            groups = []
            for p in ends:
                for g in groups:
                    if math.dist(p, g[0]) < (3 if pair else 4.5): g[1].append(p); break
                else: groups.append((p, [p]))
            for _, ps in groups:
                v = (sum(q[0] for q in ps) / len(ps), sum(q[1] for q in ps) / len(ps))
                if all(math.dist(v, (x, y)) > (5 if pair else 7) for _, x, y in ats):
                    X, Y = px(*v); sites.append(("C", X, Y, X, Y))
        for i, j in EXTRA.get(prefix + name, ()):
            (_, x1, y1, _, _), (_, x2, y2, _, _) = sites[i], sites[j]
            sites.append(("bond", x1 + (x2 - x1) * 0.45, y1, x1 + (x2 - x1) * 0.75, y1))
        sites = [t for i, t in enumerate(sites) if i not in DROP.get(prefix + name, ())]
        dbg = Image.new("RGB", im.size, "white"); dbg.paste(Image.new("RGB", im.size, (150, 150, 150)), mask=im.split()[3])
        g = ImageDraw.Draw(dbg)
        cols = [(230, 0, 0), (0, 130, 0), (0, 0, 230), (200, 0, 200), (0, 150, 150), (200, 120, 0)]
        for i, (k, x1, y1, x2, y2) in enumerate(sites):
            c = cols[i % 6]
            if k == "bond": g.line([(x1, y1), (x2, y2)], fill=c, width=4)
            else: g.ellipse([x1 - 6, y1 - 6, x1 + 6, y1 + 6], outline=c, width=3)
            g.text(((x1 + x2) / 2 + 5, (y1 + y2) / 2 - 14), str(i), fill=c, font=F)
        dbg.save(f"{out}/{nm}-sites.png")
        data[nm] = [[k, round(x1 / W, 4), round(y1 / H, 4), round(x2 / W, 4), round(y2 / H, 4)] for k, x1, y1, x2, y2 in sites]


if __name__ == "__main__":
    main()
