"""Where Does the Charge Go? (Ch. 4 resonance): each starting molecule from the answer key (blue arrows whitened), with
every tappable atom (atom symbols in the text and skeletal carbons: bond ends), and the answer-key drawing in color
(the book's red circles, or its red resonance structure). Boxes are in 110-dpi pixels, like the other book_*_cut.py tools.

usage: book_resonance_cut.py BOOK.pdf OUTDIR [ASSETS]
  OUTDIR gets rs-*.png, rs-*-sites.png (debug, atoms numbered) and sites.json.
  ASSETS: Assets.xcassets → Resonance/rs-* @2x, and the atoms go to ASSETS/../Plus/ResonanceSites.swift"""
import sys, os, json, math
import fitz
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(__file__))
from book_newbond_cut import render, to_image, to_color, merge, K, Z
from book_nucelec_cut import circles, atoms

# name: (pdf page, question box, answer box): answers to exercises pp. 637-640 = PDF 661-664
MOLS = {
    "4-3a": (661, (95, 620, 164, 685), (99, 615, 280, 686)),
    "4-3b": (661, (297, 612, 362, 682), (297, 612, 535, 684)),
    "4-4": (661, (99, 728, 272, 782), (99, 783, 318, 830)),
    "4-5": (661, (103, 887, 184, 960), (103, 970, 193, 1045)),
    "4-6": (662, (128, 135, 188, 238), (603, 168, 672, 262)),
    "4-7": (662, (85, 328, 240, 390), (100, 400, 268, 460)),
    "4-8": (662, (96, 535, 165, 662), (105, 660, 190, 785)),
    "4-9": (662, (158, 832, 252, 926), (155, 828, 482, 926)),
    "4-10": (662, (135, 1000, 266, 1100), (135, 985, 472, 1097)),
    "4-11": (663, (96, 140, 176, 232), (135, 264, 216, 345)),
    "4-12": (663, (135, 412, 205, 530), (135, 535, 216, 660)),
    "4-13": (664, (135, 150, 276, 226), (138, 268, 278, 345)),
    "4-15": (664, (143, 520, 306, 580), (135, 584, 316, 632)),
}
AERASE = {}
# question crops, in pixels of the rendered crop (after the arrows are whitened): the reaction arrow's head and a
# leftover piece of a curved arrow come in when a box is widened to keep a ring or a charge whole (2026-12-08)
QERASE = {"4-5": [(186, 85, 214, 112)], "4-10": [(300, 120, 345, 182)], "4-11": [(192, 120, 211, 150)]}
# ring bonds nicked where a curved arrow crossed them: drawn back whole, (x1, y1, x2, y2, width)
QLINE = {"4-5": [(136, 33, 167, 97, 3)], "4-11": [(75, 92, 140, 140, 3)]}


def black(dr):
    c = dr.get("color") or dr.get("fill")
    return c is not None and max(c) < 0.35


_TEXT = {}


def text_only(page, clip):
    """the page's black text alone (all line art removed), rendered like render() does"""
    key = page.number
    if key not in _TEXT:
        doc = fitz.open(); doc.insert_pdf(page.parent, from_page=key, to_page=key)
        pg = doc[0]; pg.add_redact_annot(pg.rect, fill=False)
        pg.apply_redactions(images=fitz.PDF_REDACT_IMAGE_NONE, graphics=fitz.PDF_REDACT_LINE_ART_REMOVE_IF_TOUCHED,
                            text=fitz.PDF_REDACT_TEXT_NONE)
        _TEXT[key] = doc
    pm = _TEXT[key][0].get_pixmap(matrix=fitz.Matrix(Z, Z), clip=clip)
    t = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, pm.n)[..., :3].astype(int).copy()
    t[(np.max(t, axis=2) - np.min(t, axis=2)) > 60] = 255
    return t


def restore(page, clip, a, raw):
    """whitening the blue arrows also whitens black bond lines under them: draw the black lines back, only there"""
    from scipy import ndimage
    colored = ndimage.binary_dilation((np.max(raw, axis=2) - np.min(raw, axis=2)) > 60, iterations=2)
    L = Image.new("RGB", (a.shape[1], a.shape[0]), "white"); g = ImageDraw.Draw(L)
    def P(pt): return ((pt.x - clip.x0) * Z, (pt.y - clip.y0) * Z)
    for dr in page.get_drawings():
        if not black(dr) or not clip.intersects(dr["rect"]): continue
        ls = [it for it in dr["items"] if it[0] == "l"]
        if dr.get("fill") and not dr.get("color") and ls and len(ls) == len(dr["items"]):   # a bond drawn as a filled polygon
            g.polygon([P(it[1]) for it in ls], fill=(0, 0, 0))
        elif dr.get("color"):
            w = max(1, round((dr.get("width") or 0.7) * Z))
            for it in ls:
                if clip.contains(it[1]) and clip.contains(it[2]):
                    g.line([P(it[1]), P(it[2])], fill=(0, 0, 0), width=w)
    L = np.array(L).astype(int)
    T = text_only(page, clip)   # and the atom labels (an O under an arrowhead)
    out = a.copy()
    out[colored] = np.minimum(np.minimum(a, L), T)[colored]
    return out


def segs(page, clip, gone):
    """the black bond lines inside clip (blue arrows and red marks skipped), as (x1, y1, x2, y2)"""
    out = []
    for dr in page.get_drawings():
        if not black(dr): continue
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


def save(im, nm, out, assets):
    im.save(f"{out}/{nm}.png")
    if assets:
        sd = f"{assets}/Resonance/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
        im.save(f"{sd}/{nm}.png")
        json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                   "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    if assets:
        os.makedirs(f"{assets}/Resonance", exist_ok=True)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(f"{assets}/Resonance/Contents.json", "w"), indent=2)
    d = fitz.open(pdf)
    F = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 22)
    data = {}
    for name, (pg, qbox, abox) in MOLS.items():
        page = d[pg - 1]
        a, clip = render(d, (pg, *qbox), True)
        raw, _ = render(d, (pg, *qbox), False)
        a = restore(page, clip, a, raw)
        for x0, y0, x1, y1 in QERASE.get(name, ()):
            a[y0:y1, x0:x1] = 255
        if name in QLINE:
            L = Image.fromarray(a.astype(np.uint8)); g = ImageDraw.Draw(L)
            for x0, y0, x1, y1, w in QLINE[name]: g.line([x0, y0, x1, y1], fill=(0, 0, 0), width=w)
            a = np.array(L).astype(int)
        im, top, left = to_image(a)
        nm = "rs-" + name
        save(im, nm, out, assets)
        ac, _ = render(d, (pg, *abox), False, erase=AERASE.get(name, ()))
        aim, _, _ = to_color(ac)
        save(aim, nm + "-answer", out, assets)
        W, H = im.size
        def px(x, y): return ((x - clip.x0) * Z - left, (y - clip.y0) * Z - top)
        gone = [r for r, _ in circles(page, clip)]
        ats = [(s, x, y) for s, x, y in atoms(page, clip, 6.5)]
        sites = [(s, *px(x, y)) for s, x, y in ats]
        # skeletal carbons: ends of the (merged) bond lines that meet, or a free end, away from any atom label
        mains = [b["main"] for b in merge(segs(page, clip, gone))]
        groups = []
        for sg in mains:
            if math.dist(sg[:2], sg[2:]) < 5: continue
            for p in (sg[:2], sg[2:]):
                for g in groups:
                    if math.dist(p, g[0]) < 3: g[1].append(p); break
                else: groups.append((p, [p]))
        for _, ps in groups:
            v = (sum(q[0] for q in ps) / len(ps), sum(q[1] for q in ps) / len(ps))
            if all(math.dist(v, (x, y)) > 5 for _, x, y in ats):
                sites.append(("C", *px(*v)))
        dbg = Image.new("RGB", im.size, "white"); dbg.paste(Image.new("RGB", im.size, (150, 150, 150)), mask=im.split()[3])
        g = ImageDraw.Draw(dbg)
        for i, (k, x, y) in enumerate(sites):
            c = [(230, 0, 0), (0, 130, 0), (0, 0, 230), (200, 0, 200), (0, 150, 150), (200, 120, 0)][i % 6]
            g.ellipse([x - 6, y - 6, x + 6, y + 6], outline=c, width=3)
            g.text((x + 6, y - 12), str(i), fill=c, font=F)
        dbg.save(f"{out}/{nm}-sites.png")
        data[nm] = [[k, round(x / W, 4), round(y / H, 4)] for k, x, y in sites]
    json.dump(data, open(f"{out}/sites.json", "w"), indent=1)
    if assets:
        lines = ["// Generated by Tools/book_resonance_cut.py: every tappable atom in each Ch. 4 drawing, as",
                 "// (symbol, x, y) in fractions of the image (skeletal carbons are \"C\").",
                 "", "let resonanceSites: [String: [(String, Double, Double)]] = ["]
        for k, v in data.items():
            lines.append(f'    "{k}": [' + ", ".join(f'("{s[0]}", {s[1]}, {s[2]})' for s in v) + "],")
        lines.append("]")
        open(os.path.join(os.path.dirname(assets.rstrip("/")), "Plus", "ResonanceSites.swift"), "w").write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
