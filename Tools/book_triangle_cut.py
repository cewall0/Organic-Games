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
ERASE = {"11-5c": [(176, 700, 187, 708), (86, 698, 97, 727)], "14-grignard": [(379, 274, 392, 286)], "15-11n": [(476, 474, 512, 516)], "11-3d": [(618, 362, 630, 398)], "11-3c": [(451, 369, 462, 378), (394, 378, 405, 398)],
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
            if it[0] == "re":   # a bond drawn as a thin filled rectangle
                r = it[1]
                if r.height < 1.3 and r.width > 3: p, q = fitz.Point(r.x0, (r.y0 + r.y1) / 2), fitz.Point(r.x1, (r.y0 + r.y1) / 2)
                elif r.width < 1.3 and r.height > 3: p, q = fitz.Point((r.x0 + r.x1) / 2, r.y0), fitz.Point((r.x0 + r.x1) / 2, r.y1)
                else: continue
            elif it[0] == "l": p, q = it[1], it[2]
            else: continue
            if not (clip.contains(p) and clip.contains(q)) or math.dist(p, q) < 3: continue
            out.append((p.x, p.y, q.x, q.y))
    return out


# Alkenes: the book draws only the general mercurinium/bromonium (pp. 286, 293), so each one's triangle is made from its
# own drawing: the C=C's second line whited out, two bonds up to the book's own "Hg" (with OAc) or "Br" text, copied
# from the same page, and a ⊕. Dr. Wallace approved this 2026-12-05.
TRI = {"11-3c": "Hg", "11-3d": "Hg", "11-5c": "Br", "15-2": "Hg", "15-11b": "Hg", "15-11n": "Br"}
# a C=C the line finder can't sort out (15.11 n: the front edge is a filled wedge, its second line a thin rectangle
# too far from the wedge's far edge to pair with it): (carbon, carbon, [second line]) in PDF points
TRI_BOND = {"15-11n": ((373.5, 321.1), (348.9, 320.9), [(352.1, 316.3, 370.1, 316.3)])}   # the methyl carbon first


def find_text(page, word, *parts, exact=False):
    """where `word` is written upright on the page: the bbox of each part (a run of its characters), and the size"""
    for b in page.get_text("rawdict")["blocks"]:
        for l in b.get("lines", []):
            for sp in l["spans"]:
                if "Italic" in sp["font"] or sp["flags"] & 2: continue
                cs = sp["chars"]; t = "".join(c["c"] for c in cs)
                if exact and t.strip() != word: continue   # an atom label on its own, not "Br" inside "Br2, H2O"
                i = t.find(word)
                if i >= 0:
                    out = []
                    for part in parts or (word,):
                        j = i + word.index(part)
                        r = fitz.Rect(cs[j]["bbox"])
                        for c in cs[j + 1:j + len(part)]: r |= fitz.Rect(c["bbox"])
                        out.append(r)
                    return out, sp["size"]
    raise ValueError(word)


def label_size(page):
    """the atom-label size on this page (the OH/Br of the drawings)"""
    sz = []
    for b in page.get_text("dict")["blocks"]:
        for l in b.get("lines", []):
            for sp in l["spans"]:
                if sp["text"].strip() in ("OH", "Br", "OR"): sz.append(sp["size"])
    sz.sort(); return sz[len(sz) // 2]


def triangle(d, name, pg, sbox):
    """the triangle intermediate: (rgba image, [more substituted C, other C] in fractions of the image)"""
    page = d[pg - 1]
    K_ = 110 / 72
    clip = fitz.Rect(sbox[0] / K_, sbox[1] / K_, sbox[2] / K_, sbox[3] / K_)
    ls = lines(page, fitz.Rect(clip.x0 - 2, clip.y0 - 2, clip.x1 + 2, clip.y1 + 2))   # a C=C may end at the box's edge
    bonds = merge(ls)
    dbl = None
    for b in bonds:
        bu = b["u"]; m = b["main"]
        offs = [abs((((sg[0] + sg[2]) / 2 - (m[0] + m[2]) / 2) * bu[1]) - (((sg[1] + sg[3]) / 2 - (m[1] + m[3]) / 2) * bu[0])) for sg in b["segs"]]
        if max(offs) > 1.2: dbl = (b, offs)
    b, offs = dbl
    m = b["main"]
    inner = [sg for sg, o in zip(b["segs"], offs) if o > 1.2]
    if name in TRI_BOND:
        (x1, y1), (x2, y2), inner = TRI_BOND[name]
        m = (x1, y1, x2, y2); b = {"segs": [m] + inner}
    c1, c2 = fitz.Point(m[0], m[1]), fitz.Point(m[2], m[3])
    L = math.dist(c1, c2)
    redraw = None
    if all(math.dist(sg[:2], sg[2:]) > 0.98 * L for sg in inner):
        # an "=" drawn as two equal lines (no ring side): both go, and one line is drawn down the middle
        o = fitz.Point((inner[0][0] + inner[0][2]) / 2, (inner[0][1] + inner[0][3]) / 2) - (c1 + c2) / 2
        c1, c2 = c1 + o * 0.5, c2 + o * 0.5
        inner = list(b["segs"]); redraw = (c1, c2)
    M = (c1 + c2) / 2
    im_ = fitz.Point((inner[0][0] + inner[0][2]) / 2, (inner[0][1] + inner[0][3]) / 2)
    ux, uy = (c2.x - c1.x) / L, (c2.y - c1.y) / L
    n = fitz.Point(-uy, ux)
    if redraw:   # away from the rest of the molecule
        pts = [fitz.Point(sg[0], sg[1]) for sg in ls] + [fitz.Point(sg[2], sg[3]) for sg in ls]
        cen = fitz.Point(sum(q.x for q in pts) / len(pts), sum(q.y for q in pts) / len(pts))
        if (M.x - cen.x) * n.x + (M.y - cen.y) * n.y < 0: n = fitz.Point(uy, -ux)
    elif (M.x - im_.x) * n.x + (M.y - im_.y) * n.y < 0: n = fitz.Point(uy, -ux)   # away from the second line
    # bond thickness: the two outline lines of a single bond
    ws = [math.dist(((sg[0] + sg[2]) / 2, (sg[1] + sg[3]) / 2), ((bb["main"][0] + bb["main"][2]) / 2, (bb["main"][1] + bb["main"][3]) / 2))
          for bb in bonds if len(bb["segs"]) == 2 for sg in bb["segs"][1:]]
    w = max(0.45, min(0.9, sorted(ws)[len(ws) // 2] if ws else 0.6))
    col = None
    for dr in page.get_drawings():
        if dr.get("fill") and clip.intersects(dr["rect"]) and dr["rect"].contains(M):
            col = dr["fill"]; break
    col = col or (0, 0, 0)
    size = label_size(page)
    atom = TRI[name]
    if atom == "Hg": parts, ssize = find_text(page, "Hg(OAc)", "Hg", "OAc")
    else: parts, ssize = find_text(page, "Br", exact=True)
    k = size / ssize
    lab_h = parts[0].height * k
    h = L * 0.95 + lab_h * 0.35   # a short C=C still leaves room for the label
    A = M + n * h
    def place(r, at):
        W_, H_ = r.width * k, r.height * k
        return fitz.Rect(at.x - W_ / 2, at.y - H_ / 2, at.x + W_ / 2, at.y + H_ / 2)
    lab = place(parts[0], A)
    rr = max(lab.width, lab.height) * 0.5 + 0.6
    els = [lab]
    oac_r = None
    if atom == "Hg":
        o1 = A + n * (rr)
        o2 = A + n * (rr + L * 0.55)
        oac_r = place(parts[1], A + n * (rr + L * 0.55 + rr * 0.9))
        els.append(oac_r)
    plus_c = fitz.Point(lab.x1 + 1.9, lab.y0 + 0.6)
    els.append(fitz.Rect(plus_c.x - 2.2, plus_c.y - 2.2, plus_c.x + 2.2, plus_c.y + 2.2))
    newr = fitz.Rect(clip)
    for e in els: newr |= e
    newr = fitz.Rect(newr.x0 - 2, newr.y0 - 2, newr.x1 + 2, newr.y1 + 2)
    nd = fitz.open(); nd.insert_pdf(d, from_page=pg - 1, to_page=pg - 1); P = nd[0]
    sh = P.new_shape()
    for band in (fitz.Rect(newr.x0, newr.y0, newr.x1, clip.y0), fitz.Rect(newr.x0, clip.y1, newr.x1, newr.y1),
                 fitz.Rect(newr.x0, clip.y0, clip.x0, clip.y1), fitz.Rect(clip.x1, clip.y0, newr.x1, clip.y1)):
        if band.width > 0 and band.height > 0: sh.draw_rect(band)
    sh.finish(color=None, fill=(1, 1, 1))
    for sg in inner:   # the C=C's second line
        p, q = fitz.Point(sg[0], sg[1]), fitz.Point(sg[2], sg[3])
        e = fitz.Point(q.x - p.x, q.y - p.y); e = e * (1.0 / max(1e-6, math.hypot(e.x, e.y)))
        sh.draw_quad(fitz.Quad(p + n * 0.9 - e, q + n * 0.9 + e, p - n * 0.9 - e, q - n * 0.9 + e))
        sh.finish(color=None, fill=(1, 1, 1))   # one at a time: the outline's two lines run opposite ways and would cancel
    for c in (c1, c2):   # the triangle's two new bonds, stopping short of the label
        v = A - c; dv = math.hypot(v.x, v.y)
        sh.draw_line(c, c + v * ((dv - rr) / dv))
    if atom == "Hg": sh.draw_line(o1, o2)
    if redraw: sh.draw_line(*redraw)
    sh.finish(color=col, width=w, lineCap=1)
    sh.draw_circle(plus_c, 1.7); sh.finish(color=col, width=0.35)
    sh.draw_line(plus_c - fitz.Point(1.05, 0), plus_c + fitz.Point(1.05, 0)); sh.draw_line(plus_c - fitz.Point(0, 1.05), plus_c + fitz.Point(0, 1.05))
    sh.finish(color=col, width=0.35)
    sh.commit()
    P.show_pdf_page(lab, d, pg - 1, clip=parts[0])
    if oac_r: P.show_pdf_page(oac_r, d, pg - 1, clip=parts[1])
    box = (1, newr.x0 * K_, newr.y0 * K_, newr.x1 * K_, newr.y1 * K_)
    a, nclip = render(nd, box, False, erase=ERASE.get(name, ()))
    # keep only the molecule's own box and the new pieces (no stray ink from around the page)
    Zp = a.shape[1] / nclip.width
    keep = Image.new("L", (a.shape[1], a.shape[0]), 0); g = ImageDraw.Draw(keep)
    def P_(pt): return ((pt.x - nclip.x0) * Zp, (pt.y - nclip.y0) * Zp)
    def R_(r, pad=0.8): return [P_(fitz.Point(r.x0 - pad, r.y0 - pad)), P_(fitz.Point(r.x1 + pad, r.y1 + pad))]
    g.rectangle(R_(clip, 0), fill=255)
    for e in els: g.rectangle(R_(e), fill=255)
    for c in (c1, c2): g.line([P_(c), P_(A)], fill=255, width=int(3 * Zp))
    if atom == "Hg": g.line([P_(o1), P_(o2)], fill=255, width=int(3 * Zp))
    import numpy as _np
    a = a.copy(); a[_np.array(keep) == 0] = 255
    from scipy import ndimage   # specks: tiny bits of ink cut from a neighbor at the box's edge
    lab_, nlab = ndimage.label(a.min(axis=2) < 200)
    if nlab:
        sizes = ndimage.sum(_np.ones(lab_.shape), lab_, range(1, nlab + 1))
        mine = Image.new("L", keep.size, 0); gm = ImageDraw.Draw(mine)
        for e in els: gm.rectangle(R_(e), fill=255)   # the new labels and the ⊕ (its + is small) stay
        mine = _np.array(mine) > 0
        for i, sz in enumerate(sizes, 1):
            if sz < 40 and not (mine & (lab_ == i)).any(): a[lab_ == i] = 255
    im, top, left = to_image(a)
    W, H = im.size
    def fr(pt): return (round(((pt.x - nclip.x0) * Zp - left) / W, 4), round(((pt.y - nclip.y0) * Zp - top) / H, 4))
    def degree(c): return sum(1 for bb in bonds if min(math.dist(bb["main"][:2], (c.x, c.y)), math.dist(bb["main"][2:], (c.x, c.y))) < 2.5)
    order = [c1, c2] if name in TRI_BOND else sorted([c1, c2], key=degree, reverse=True)
    return im, [fr(order[0]), fr(order[1])]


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
    tri_sites = {}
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
        if name in TRI:
            tim, tsites = triangle(d, name, pg, sbox)
            save(tim, nm + "-tri", out, assets)
            tri_sites[nm] = tsites
        data[nm] = [[k, round(x / W, 4), round(y / H, 4)] for k, x, y in sites]
    json.dump(data, open(f"{out}/sites.json", "w"), indent=1)
    if assets:
        lines_ = ["// Generated by Tools/book_triangle_cut.py: the two carbons of each alkene's triangle intermediate",
                  "// (tr-*-tri), more substituted first, as (x, y) in fractions of the image.",
                  "", "let triangleIntermediateSites: [String: [(Double, Double)]] = ["]
        for k, v in tri_sites.items():
            lines_.append(f'    "{k}": [' + ", ".join(f"({x}, {y})" for x, y in v) + "],")
        lines_.append("]")
        open(os.path.join(os.path.dirname(assets.rstrip("/")), "Plus", "TriangleSites.swift"), "w").write("\n".join(lines_) + "\n")


if __name__ == "__main__":
    main()
