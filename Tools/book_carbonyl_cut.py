"""Cut the product drawings from the book's 17.5 Reaction Summary (PDF page 499) for Build the Product: Carbonyls.
Red name labels ("hemiacetal", "3° alcohol") are whitened pixel by pixel inside their own boxes only, so red atoms
(R'O in the acetals) and black subscripts next to a label stay; coloured atoms are turned black.

usage: book_carbonyl_cut.py BOOK.pdf OUTDIR [ASSETS]   (ASSETS: Assets.xcassets, writes Carbonyl/co-<id> @2x)"""
import fitz, sys, os, re, json, numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw

Z = 4   # 288 dpi, like book_split.py
PRODUCTS = {   # id: (x0, y0, x1, y1) in points, generous; only drawings centred inside are kept
    "k-a1": (199, 92, 244, 138), "k-a2": (199, 143, 246, 190), "k-b": (200, 227, 242, 269),
    "k-c1": (143, 291, 193, 327), "k-c2": (230, 291, 282, 327), "k-d1": (142, 344, 191, 379), "k-d2": (227, 345, 278, 380),
    "k-f": (138, 461, 196, 497), "k-g": (181, 519, 237, 559), "k-h1": (155, 580, 193, 614), "k-h2": (215, 578, 262, 616),
    "k-i": (136, 628, 184, 680), "k-k1": (403, 150, 446, 192), "k-k2": (517, 148, 549, 187), "k-l": (404, 193, 435, 231),
    "k-m": (388, 237, 420, 275), "k-n": (391, 282, 422, 320), "k-o1": (409, 327, 447, 363), "k-o2": (485, 329, 523, 364),
    "k-p1": (423, 371, 470, 410), "k-p2": (503, 371, 543, 409), "k-j": (518, 92, 553, 124), "k-r": (424, 461, 465, 507),
    "k-s": (425, 516, 467, 563), "k-t": (418, 570, 463, 614), "k-u": (430, 621, 481, 671),
}
doc = fitz.open(sys.argv[1]); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
page = doc[498]
pm = page.get_pixmap(matrix=fitz.Matrix(Z, Z))
a = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, pm.n)[..., :3].astype(int).copy()
reddish = (a[..., 0] - np.maximum(a[..., 1], a[..., 2])) > 25
reddish = ndimage.binary_dilation(reddish, iterations=1)
def red(c): r, g, b = (c >> 16) & 255, (c >> 8) & 255, c & 255; return r > 150 and g < 120 and b < 120
for b in page.get_text("dict")["blocks"]:
    for l in b.get("lines", []):
        for s in l["spans"]:
            t = s["text"].strip()
            if red(s["color"]) and len(t) >= 4 and re.search(r"[a-z]{3}", t):
                x0, y0, x1, y1 = [int(v * Z) for v in s["bbox"]]
                box = np.zeros_like(reddish); box[y0 - 2:y1 + 2, x0 - 2:x1 + 2] = True
                a[box & reddish] = 255
g = a.min(axis=2).astype(float)     # red R'O / blue O read as ink
sheet = []
for key, (x0, y0, x1, y1) in PRODUCTS.items():
    X0, Y0, X1, Y1 = int(x0 * Z), int(y0 * Z), int(x1 * Z), int(y1 * Z)
    c = g[Y0:Y1, X0:X1]; ink = c < 200
    lab, n = ndimage.label(ndimage.binary_dilation(ink, iterations=6))
    keep = np.zeros_like(ink)
    sizes = ndimage.sum(ink, lab, range(1, n + 1)); main = int(np.argmax(sizes)) + 1
    for i, (ys, xs) in enumerate(ndimage.find_objects(lab), 1):
        touches = ys.start <= 1 or xs.start <= 1 or ys.stop >= c.shape[0] - 1 or xs.stop >= c.shape[1] - 1
        if touches and i != main: continue      # a neighbour's heading, arrow or reagent poking in
        keep |= lab == i
    alpha = np.where(keep, np.clip((255 - c) * 1.1, 0, 255), 0).astype(np.uint8)
    rows = np.where(alpha.max(1) > 40)[0]; cols = np.where(alpha.max(0) > 40)[0]
    alpha = alpha[max(0, rows[0] - 6):rows[-1] + 7, max(0, cols[0] - 6):cols[-1] + 7]
    rgba = np.zeros(alpha.shape + (4,), np.uint8); rgba[..., 3] = alpha
    im = Image.fromarray(rgba); im.save(f"{out}/{key}.png"); sheet.append((key, im))
    if len(sys.argv) > 3:
        name = "co-" + key[2:]; d = f"{sys.argv[3]}/Carbonyl/{name}.imageset"; os.makedirs(d, exist_ok=True)
        im.save(f"{d}/{name}.png")
        json.dump({"images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "2x"}],
                   "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"), indent=2)
W, H = 330, 260; cols = 6
s = Image.new("RGB", (W * cols, H * ((len(sheet) + cols - 1) // cols)), "white"); dr = ImageDraw.Draw(s)
for k, (key, im) in enumerate(sheet):
    x, y = (k % cols) * W, (k // cols) * H
    bg = Image.new("RGB", im.size, (255, 244, 220)); bg.paste(im, (0, 0), im); bg.thumbnail((W - 20, H - 30))
    s.paste(bg, (x + 10, y + 25)); dr.text((x + 10, y + 5), key, fill="blue")
s.save(f"{out}/sheet.png"); print(len(sheet))
if len(sys.argv) > 3:
    json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
              open(f"{sys.argv[3]}/Carbonyl/Contents.json", "w"), indent=2)
