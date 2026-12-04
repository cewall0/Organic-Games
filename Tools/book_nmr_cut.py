"""Ch. 12 NMR version of book_stereo_cut.py. Cut single molecules from the Ch. 12 problems (12.1, 12.3, 12.12, 12.14, 12.16) at 288 dpi, the way book_aromatic_cut.py does,
and find every atom position in each drawing from the vector bonds: bond ends, wedge tips and Fischer crossings.
Writes NAME.png, atoms.json ({name: [[x, y], ...]} as 0–1 fractions of the image) and NAME-atoms.png overlays
numbered so the stereocenters can be picked by index.

usage: book_nmr_cut.py BOOK.pdf OUTDIR"""
import fitz, sys, re, json, numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
doc = fitz.open(sys.argv[1]); out = sys.argv[2]
S, M = 4, 4
NAMES = {"Ibuprofen", "Menthol", "Nicotine", "VX", "nerve", "agent", "VX nerve agent", "HMX", "Cocaine",
         "Cinnamaldehyde", "Aspirin", "NicoAne"}   # "ti" is a ligature in the PDF text
P19 = 199   # 7.19
cores = {
    # 12.1 (p. 358): ¹H peak counts
    "n1a": (357, 65, 85, 131, 145), "n1b": (357, 145, 85, 195, 145), "n1c": (357, 208, 85, 273, 145),
    "n1d": (357, 287, 85, 365, 145), "n1e": (357, 379, 85, 449, 145), "n1f": (357, 461, 85, 560, 145),
    # 12.3 (p. 360): marked H's for chemical shifts (the * marks are removed; the game circles the atom)
    "n3a": (359, 65, 628, 119, 716), "n3b": (359, 133, 628, 200, 716), "n3c": (359, 213, 628, 299, 716),
    "n3d": (359, 313, 628, 375, 716), "n3e": (359, 389, 628, 452, 716), "n3f": (359, 464, 628, 560, 716),
    # 12.12 (p. 375): proton groups and carbons
    "n12a": (374, 65, 100, 119, 161), "n12b": (374, 137, 100, 189, 161), "n12c": (374, 208, 100, 270, 168),
    "n12d": (374, 284, 100, 342, 168), "n12e": (374, 353, 100, 377, 168), "n12f": (374, 391, 100, 436, 168),
    "n12g": (374, 447, 100, 560, 168), "n12h": (374, 65, 166, 137, 196), "n12i": (374, 153, 166, 270, 196),
    # 12.14 (p. 375): carbon shift regions
    "n14b": (374, 118, 262, 166, 328), "n14c": (374, 184, 262, 224, 328), "n14d": (374, 240, 262, 272, 328),
    "n14e": (374, 293, 262, 342, 328), "n14f": (374, 361, 262, 410, 328), "n14g": (374, 426, 262, 490, 328),
    "n14h": (374, 504, 262, 570, 328),
    # 12.2 (p. 334): methyl t-butyl ketone (the A/B braces and letters are erased)
    "n2": (357, 219, 419, 309, 476),
    # 12.16 (p. 375): spectra to sketch
    "n16h": (374, 253, 388, 342, 440), "n16i": (374, 350, 406, 450, 440), "n16j": (374, 458, 406, 560, 440),
    "n16k": (374, 67, 440, 126, 475), "n16l": (374, 139, 440, 234, 475), "n16m": (374, 256, 440, 342, 475),
    "n16n": (374, 353, 440, 450, 475),
}
ERASE = {"n2": [(280, 457.5, 313, 474)]}
for k, v in json.loads(sys.argv[3]).items() if len(sys.argv) > 3 else []:
    cores[k] = tuple(v)
only = sys.argv[4].split(",") if len(sys.argv) > 4 else None


def segments(page, core):
    """Bond centre lines in the core box: thin filled bars and strokes give both ends, wedges their tip and base,
    and runs of hash marks one segment."""
    segs, hashes = [], []
    for dr in page.get_drawings():
        pts = [np.array([p.x, p.y]) for it in dr["items"] if it[0] == "l" for p in it[1:3]]
        if not pts: continue
        P = np.array(pts); c = P.mean(axis=0)
        if not core.contains(fitz.Point(*c)): continue
        if dr["type"] == "s":
            for it in dr["items"]:
                if it[0] == "l": segs.append((np.array(it[1]), np.array(it[2])))
            continue
        u, s, vt = np.linalg.svd(P - c); ax = vt[0]; proj = (P - c) @ ax; perp = (P - c) @ vt[1]
        L, W = proj.max() - proj.min(), perp.max() - perp.min()
        if L < 4: hashes.append(c); continue
        a, b = c + ax * proj.min(), c + ax * proj.max()
        if W > 1.6:   # wedge: the narrow end is the stereocentre end
            na = np.ptp(perp[proj < proj.min() + L * .2]) if (proj < proj.min() + L * .2).any() else 0
            nb = np.ptp(perp[proj > proj.max() - L * .2]) if (proj > proj.max() - L * .2).any() else 0
            segs.append((a, b) if na <= nb else (b, a))
        else:
            segs.append((a, b))
    # chain hash marks that sit close together into hashed bonds
    left = list(range(len(hashes)))
    while left:
        group = [left.pop(0)]; grew = True
        while grew:
            grew = False
            for j in list(left):
                if min(np.linalg.norm(hashes[j] - hashes[g]) for g in group) < 2.2:
                    group.append(j); left.remove(j); grew = True
        if len(group) >= 3:
            G = np.array([hashes[g] for g in group]); c = G.mean(axis=0)
            ax = np.linalg.svd(G - c)[2][0]; pr = (G - c) @ ax
            segs.append((c + ax * pr.min(), c + ax * pr.max()))
    return segs


def atoms(segs):
    pts = [p for s in segs for p in s]
    for (a, b) in segs:   # Fischer crossings: a near-horizontal bar through a near-vertical one
        for (c, d) in segs:
            r, s = b - a, d - c; den = r[0] * s[1] - r[1] * s[0]
            if abs(den) < 1e-6: continue
            t = ((c - a)[0] * s[1] - (c - a)[1] * s[0]) / den; u = ((c - a)[0] * r[1] - (c - a)[1] * r[0]) / den
            if .15 < t < .85 and .15 < u < .85: pts.append(a + t * r)
    out = []
    for p in pts:
        for q in out:
            if np.linalg.norm(q[0] / q[1] - p) < 2.0: q[0] += p; q[1] += 1; break
        else: out.append([p.copy(), 1])
    return [q[0] / q[1] for q in out]


table = {}
for name, (pno, x0, y0, x1, y1) in cores.items():
    if only and name not in only: continue
    page = doc[pno]; core = fitz.Rect(x0, y0, x1, y1)
    clip = fitz.Rect(x0 - M, y0 - M, x1 + M, y1 + M) & page.rect
    pm = page.get_pixmap(matrix=fitz.Matrix(S, S), clip=clip)
    rgb = np.array(Image.frombytes("RGB", (pm.width, pm.height), pm.samples)).astype(np.int16)
    red = (rgb[..., 0] - np.maximum(rgb[..., 1], rgb[..., 2])) > 25
    g = rgb.mean(axis=2)
    g[ndimage.binary_dilation(red, iterations=1)] = 255
    def px(x, y): return int((x - clip.x0) * S), int((y - clip.y0) * S)
    for b in page.get_text("dict")["blocks"]:
        for l in b.get("lines", []):
            for s in l["spans"]:
                t = s["text"].strip()
                sentence = " " in t   # problem text runs into some drawings; atom labels have no spaces
                if (re.fullmatch(r"[a-z]{1,2}\)|\([RS]\)|vs\.|\*+", t) or t in NAMES or sentence) and fitz.Rect(s["bbox"]).intersects(clip):
                    r = fitz.Rect(s["bbox"])
                    if t.startswith("*"):   # just the star (top of the line box), not the letters it sits beside
                        r = fitz.Rect(r.x0 + .3, r.y0 + r.height * .18, r.x1 - .3, r.y0 + r.height * .58)
                    (a0, b0), (a1, b1) = px(r.x0, r.y0), px(r.x1, r.y1)
                    g[max(0, b0):max(0, b1) + 2, max(0, a0):max(0, a1) + 2] = 255
    for (ex0, ey0, ex1, ey1) in ERASE.get(name, []):   # labels drawn as paths, e.g. 12.2's brace under CH₃
        (a0, b0), (a1, b1) = px(ex0, ey0), px(ex1, ey1)
        g[max(0, b0):max(0, b1), max(0, a0):max(0, a1)] = 255
    ink = g < 200
    for row in np.where(ink.mean(axis=1) > .9)[0]: g[row] = 255   # exercise box frame
    for col in np.where(ink.mean(axis=0) > .9)[0]: g[:, col] = 255
    ink = g < 200
    lab, n = ndimage.label(ndimage.binary_dilation(ink, iterations=3))
    (cx0, cy0), (cx1, cy1) = px(x0, y0), px(x1, y1)
    for i, c in enumerate(ndimage.center_of_mass(ink, lab, range(1, n + 1)), start=1):
        if np.isnan(c[0]): continue
        if not (cy0 <= c[0] <= cy1 and cx0 <= c[1] <= cx1): g[lab == i] = 255
    lab2, n2 = ndimage.label(g < 200)
    for i in range(1, n2 + 1):
        if (lab2 == i).sum() < 6: g[lab2 == i] = 255
    ys, xs = np.where(g < 200); P = 8
    ox, oy = xs.min() - P, ys.min() - P
    g = np.pad(g[ys.min():ys.max()+1, xs.min():xs.max()+1], P, constant_values=255)
    H, W = g.shape
    a = (255 - g).clip(0, 255).astype(np.uint8)
    Image.merge("LA", (Image.new("L", (W, H), 0), Image.fromarray(a))).save(f"{out}/{name}.png")
    pts = [((p[0] - clip.x0) * S - ox, (p[1] - clip.y0) * S - oy) for p in atoms(segments(page, core))]
    pts = [p for p in pts if 0 <= p[0] <= W and 0 <= p[1] <= H]
    table[name] = [[round(x / W, 4), round(y / H, 4)] for x, y in pts]
    ov = Image.fromarray(g.astype(np.uint8)).convert("RGB").resize((W * 2, H * 2)); d = ImageDraw.Draw(ov)
    for i, (x, y) in enumerate(pts):
        d.ellipse((2*x - 5, 2*y - 5, 2*x + 5, 2*y + 5), outline=(255, 0, 0), width=2)
        d.text((2*x + 6, 2*y - 14), str(i), fill=(0, 0, 255))
    ov.save(f"{out}/{name}-atoms.png")
old = json.load(open(f"{out}/atoms.json")) if only else {}
old.update(table)
json.dump(old, open(f"{out}/atoms.json", "w"), indent=0)
print("ok", len(table))
