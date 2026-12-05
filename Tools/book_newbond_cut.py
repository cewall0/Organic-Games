"""Find the New Bond (Ch. 18): cut each product drawing from the book together with every bond in it, so the game
can make each bond tappable. Bonds come from the PDF's own vector lines inside the box: a double or triple bond's
parallel lines are merged into one bond. Starting-material drawings are cut too (colored arrows and labels
whitened). Boxes are in 110-dpi pixels (found by eye), like the other book_*_cut.py tools.

usage: book_newbond_cut.py BOOK.pdf OUTDIR [ASSETS]
  OUTDIR gets nb-*.png, a debug nb-*-bonds.png per product (bonds numbered), and bonds.json.
  ASSETS: Assets.xcassets → NewBond/nb-* @2x, and the bonds go to ASSETS/../Plus/NewBondBonds.swift"""
import sys, os, json, math
import numpy as np
import fitz
from PIL import Image, ImageDraw
from scipy import ndimage

K = 110 / 72
Z = 4

PRODUCTS = {   # name: (pdf page, x0, y0, x1, y1)
    "aldol-enone": (508, 190, 690, 370, 845),
    "chalcone": (508, 540, 690, 720, 845),
    "aldol-oh": (506, 250, 884, 420, 960),
    "crossed-oh": (507, 175, 765, 410, 850),
    "jasmine": (509, 375, 250, 560, 332),
    "ring-aldol": (509, 270, 450, 340, 548),
    "claisen": (509, 490, 995, 700, 1078),
    "dieckmann": (510, 600, 590, 745, 702),
    "crossed-claisen": (511, 460, 262, 725, 342),
    "acetone-claisen": (511, 460, 605, 705, 682),
    "michael-mvk": (515, 495, 540, 665, 668),
    "michael-cn": (516, 490, 100, 650, 200),
    "michael-malonate": (516, 480, 578, 640, 752),
    "robinson": (518, 340, 858, 520, 975),
    "acetoacetic": (520, 795, 357, 880, 415),
    "malonic": (520, 795, 565, 885, 625),
    "alkylation": (520, 369, 410, 452, 470),
}
STARTS = {
    "2-acetone": (508, 140, 545, 410, 635),
    "acetophenone-benzaldehyde": (508, 495, 545, 740, 635),
    "diketone": (509, 115, 450, 195, 568),
    "2-ethyl-acetate": (520, 95, 785, 200, 832),
    "diester": (520, 95, 915, 189, 1005),
    "ethyl-acetate": (511, 150, 100, 300, 180),
    "ethyl-benzoate": (511, 152, 222, 330, 300),
    "acetone": (511, 160, 460, 300, 540),
    "ethyl-benzoate2": (511, 160, 575, 335, 660),
    "acetone-blue": (515, 300, 570, 365, 640),
    "mvk": (515, 401, 614, 475, 722),
    "acetophenone": (516, 325, 115, 385, 185),
    "acrylonitrile": (516, 413, 160, 485, 245),
    "malonate-mvk": (520, 500, 695, 617, 748),
    "cyclohexanone-mvk": (520, 500, 845, 597, 900),
    "acetoacetic-ester": (520, 510, 275, 607, 332),
    "malonic-ester": (520, 510, 480, 607, 537),
    "deoxybenzoin": (520, 95, 410, 189, 470),
    "benzaldehyde-heptanal": (696, 105, 500, 318, 610),   # answer to 18.4a
    # Decarboxylation Blitz: 18.10 (answers p. 697) and other acids the chapter draws
    "dc-18-10a": (515, 110, 125, 222, 188), "dc-18-10b": (515, 228, 125, 320, 188), "dc-18-10c": (515, 337, 128, 444, 207),
    "dc-18-10d": (515, 457, 127, 567, 217), "dc-18-10e": (515, 588, 127, 721, 215),
    "dc-keto-acid-r": (513, 596, 793, 739, 878), "dc-malonic-acid": (514, 302, 427, 446, 500),
    "dc-michael-diacid": (516, 428, 846, 575, 1013), "dc-michael-keto-acid": (516, 588, 846, 711, 1013),
    "dc-18-9a": (697, 326, 418, 444, 481), "dc-18-12": (697, 136, 808, 273, 914),
}
MECHS = {   # the book's own mechanisms, kept in color
    "aldol": (506, 250, 735, 705, 1100),
    "crossed-aldol": (507, 165, 605, 765, 1012),
    "ring-aldol": (696, 105, 710, 445, 980),          # answer to 18.5
    "claisen": (509, 150, 827, 770, 1085),
    "dieckmann": (510, 190, 590, 745, 742),
    "crossed-claisen": (511, 150, 90, 790, 345),
    "acetone-claisen": (511, 150, 452, 790, 690),
    "michael": (516, 225, 370, 705, 755),
    "robinson-1": (518, 210, 222, 775, 548),
    "robinson-2": (518, 160, 622, 775, 975),
}
STEPS = {   # each molecule of the Reaction Summary's schemes (18.9 i, j, c), to stack top to bottom with the reagents between
    "acetoacetic": [(520, 508, 280, 607, 355), (520, 647, 274, 743, 340), (520, 781, 274, 882, 330), (520, 785, 356, 882, 420)],
    "malonic": [(520, 508, 480, 609, 560), (520, 651, 480, 746, 545), (520, 784, 480, 882, 536), (520, 779, 563, 882, 627)],
    "alkylation": [(520, 98, 412, 190, 474), (520, 236, 412, 324, 474), (520, 367, 412, 456, 474)],
}
# colored arrows and labels whitened (not on p. 515–516, where the molecules themselves are drawn in color)
WHITEN = {"ethyl-acetate", "ethyl-benzoate", "acetone", "ethyl-benzoate2",
          "acetoacetic-ester", "malonic-ester", "malonate-mvk", "cyclohexanone-mvk"}
RED_ONLY = {"aldol-oh", "crossed-oh"}   # red arrows touch these; their blue H's are part of the molecule
ERASE = {   # name: rects in 110-dpi pixels whose ink and lines go (an arrow inside the box)
    "robinson": [(494, 920, 525, 946)],
    "michael-malonate": [(566, 574, 586, 597)],
    "mvk": [(388, 600, 413, 640)],
    "acrylonitrile": [(405, 155, 434, 183)],
    "benzaldehyde-heptanal": [(281, 549, 318, 563)],
    "dc-michael-diacid": [(544, 915, 600, 950)], "dc-michael-keto-acid": [(580, 925, 607, 956)],
    "steps-alkylation-2": [(319, 412, 340, 436)],   # the H₃C of CH₃Br over the next arrow
}


def render(d, box, whiten, red=False, erase=()):
    p, x0, y0, x1, y1 = box
    clip = fitz.Rect(x0 / K, y0 / K, x1 / K, y1 / K)
    pm = d[p - 1].get_pixmap(matrix=fitz.Matrix(Z, Z), clip=clip)
    a = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, pm.n)[..., :3].astype(int).copy()
    if whiten:   # arrows and labels drawn in color (red, blue) go
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        colored = (np.max(a, axis=2) - np.min(a, axis=2)) > 60
        a[ndimage.binary_dilation(colored, iterations=2)] = 255
    if red:
        redm = (a[..., 0] > 150) & (a[..., 1] < 150) & (a[..., 2] < 150) & (a[..., 0] - a[..., 1] > 60)
        a[ndimage.binary_dilation(redm, iterations=2)] = 255
    for ex0, ey0, ex1, ey1 in erase:
        a[max(0, round((ey0 - y0) / K * Z)):max(0, round((ey1 - y0) / K * Z)), max(0, round((ex0 - x0) / K * Z)):max(0, round((ex1 - x0) / K * Z))] = 255
    return a, clip


def to_image(a):
    g = a.min(axis=2).astype(float)   # colored ink (a blue or red bond) counts as black
    alpha = np.clip((255 - g) * 1.1, 0, 255).astype(np.uint8)
    rows = np.where(alpha.max(1) > 40)[0]; cols = np.where(alpha.max(0) > 40)[0]
    top, left = max(0, rows[0] - 6), max(0, cols[0] - 6)
    alpha = alpha[top:rows[-1] + 7, left:cols[-1] + 7]
    rgba = np.zeros(alpha.shape + (4,), np.uint8); rgba[..., 3] = alpha
    return Image.fromarray(rgba), top, left


def to_color(a):
    """Keeps the book's colors: alpha from the darkest channel, color un-blended from white"""
    a = a.astype(float)
    alpha = np.clip(255 - a.min(axis=2), 0, 255)
    rows = np.where(alpha.max(1) > 40)[0]; cols = np.where(alpha.max(0) > 40)[0]
    top, left = max(0, rows[0] - 6), max(0, cols[0] - 6)
    a, alpha = a[top:rows[-1] + 7, left:cols[-1] + 7], alpha[top:rows[-1] + 7, left:cols[-1] + 7]
    safe = np.maximum(alpha, 1)[..., None]
    rgb = np.clip(255 - (255 - a) * 255 / safe, 0, 255)
    rgba = np.dstack([rgb, alpha]).astype(np.uint8)
    return Image.fromarray(rgba)


def segments(page, clip, erase=()):
    out = []
    gone = [fitz.Rect(e[0] / K, e[1] / K, e[2] / K, e[3] / K) for e in erase]
    for dr in page.get_drawings():
        for it in dr["items"]:
            if it[0] == "l":
                p, q = it[1], it[2]
            elif it[0] == "re":
                r = it[1]
                if r.width < 1.3 and r.height > 3: p, q = fitz.Point(r.x0 + r.width / 2, r.y0), fitz.Point(r.x0 + r.width / 2, r.y1)
                elif r.height < 1.3 and r.width > 3: p, q = fitz.Point(r.x0, r.y0 + r.height / 2), fitz.Point(r.x1, r.y0 + r.height / 2)
                else: continue
            else:
                continue
            if not (clip.contains(p) and clip.contains(q)): continue
            if math.dist(p, q) < 3: continue
            if any(r.contains(fitz.Point((p.x + q.x) / 2, (p.y + q.y) / 2)) for r in gone): continue
            out.append((p.x, p.y, q.x, q.y))
    return out


def merge(segs):
    """Parallel lines close together (a double or triple bond, or one line drawn twice) become one bond"""
    bonds = []
    for s in segs:
        x1, y1, x2, y2 = s
        d = np.array([x2 - x1, y2 - y1]); L = np.linalg.norm(d); u = d / L
        mid = np.array([(x1 + x2) / 2, (y1 + y2) / 2])
        for b in bonds:
            bu, bmid, bL = b["u"], b["mid"], b["L"]
            if abs(abs(np.dot(u, bu)) - 1) > 0.02: continue
            off = mid - bmid
            perp = abs(off[0] * bu[1] - off[1] * bu[0]); along = abs(np.dot(off, bu))
            if perp < 4.5 and along < max(L, bL) / 2:
                b["segs"].append(s)
                if L > bL: b.update(u=u, mid=mid, L=L, main=s)
                break
        else:
            bonds.append({"u": u, "mid": mid, "L": L, "main": s, "segs": [s]})
    return bonds


def main():
    pdf, out = sys.argv[1], sys.argv[2]
    assets = sys.argv[3] if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    d = fitz.open(pdf)
    data = {}
    for name, box in {**PRODUCTS, **STARTS}.items():
        a, clip = render(d, box, name in WHITEN, name in RED_ONLY, ERASE.get(name, ()))
        im, top, left = to_image(a)
        nm = "nb-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/NewBond/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)
        if name not in PRODUCTS: continue
        W, H = im.size
        def px(x, y): return ((x - clip.x0) * Z - left, (y - clip.y0) * Z - top)
        bonds = merge(segments(d[box[0] - 1], clip, ERASE.get(name, ())))
        norm = []
        dbg = Image.new("RGB", im.size, "white"); dbg.paste(Image.new("RGB", im.size, "black"), mask=im.split()[3])
        g = ImageDraw.Draw(dbg)
        for i, b in enumerate(bonds):
            # the bond's line: the longest of its lines, moved to the middle of a double bond
            xs = [p for s in b["segs"] for p in (px(s[0], s[1]), px(s[2], s[3]))]
            cx = sum(p[0] for p in xs) / len(xs); cy = sum(p[1] for p in xs) / len(xs)
            (ax, ay), (bx, by) = px(*b["main"][:2]), px(*b["main"][2:])
            mx, my = (ax + bx) / 2, (ay + by) / 2
            ax, ay, bx, by = ax + cx - mx, ay + cy - my, bx + cx - mx, by + cy - my
            norm.append([round(ax / W, 4), round(ay / H, 4), round(bx / W, 4), round(by / H, 4), len(b["segs"])])
            g.line([(ax, ay), (bx, by)], fill=(0, 160, 255), width=6)
            g.text((cx + 6, cy - 6), str(i), fill=(255, 0, 0), font_size=36)
        dbg.save(f"{out}/{nm}-bonds.png")
        data[nm] = norm
    for name, box in [*MECHS.items(), *((f"steps-{k}-{i + 1}", b) for k, v in STEPS.items() for i, b in enumerate(v))]:
        a, _ = render(d, box, False, erase=ERASE.get(name, ()))
        im = to_color(a); nm = "nbm-" + name
        im.save(f"{out}/{nm}.png")
        if assets:
            sd = f"{assets}/NewBond/{nm}.imageset"; os.makedirs(sd, exist_ok=True)
            im.save(f"{sd}/{nm}.png")
            json.dump({"images": [{"filename": f"{nm}.png", "idiom": "universal", "scale": "2x"}],
                       "info": {"author": "xcode", "version": 1}}, open(f"{sd}/Contents.json", "w"), indent=2)
    json.dump(data, open(f"{out}/bonds.json", "w"), indent=1)
    if assets:   # the bonds as Swift, so no resource file is needed
        lines = ["// Generated by Tools/book_newbond_cut.py: every bond in each Find the New Bond drawing, as",
                 "// [x1, y1, x2, y2, lines] in fractions of the image (lines: 2 per single bond, 4 per double bond).",
                 "", "let newBondBonds: [String: [[Double]]] = ["]
        for k, v in data.items():
            lines.append(f'    "{k}": [' + ", ".join("[" + ", ".join(str(x) for x in b) + "]" for b in v) + "],")
        lines.append("]")
        open(os.path.join(os.path.dirname(assets.rstrip("/")), "Plus", "NewBondBonds.swift"), "w").write("\n".join(lines) + "\n")


main()
