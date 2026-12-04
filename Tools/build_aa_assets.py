"""Cut the 20 amino acid drawings out of the free game's tiles (G6_n_A) onto a
clear background for the Side-Chain Classes Plus game -> Assets.xcassets/AminoAcids/aa-n."""
import json, os, sys
from PIL import Image

root = os.path.join(os.path.dirname(__file__), "..", "Organic Games", "Assets.xcassets")
out = os.path.join(root, "AminoAcids")
os.makedirs(out, exist_ok=True)
json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
          open(os.path.join(out, "Contents.json"), "w"), indent=2)
M = 60  # skip the tile's shaded edges
for n in range(1, 21):
    d0 = os.path.join(root, f"G6_{n}_A.imageset")
    src = os.path.join(d0, json.load(open(os.path.join(d0, "Contents.json")))["images"][0]["filename"])
    im = Image.open(src).convert("RGB")
    w, h = im.size
    im = im.crop((M, M, w - M, h - M))
    lum = im.convert("L")
    # ink is black on beige (~200); turn darkness into alpha
    alpha = lum.point(lambda v: 0 if v >= 170 else min(255, int((170 - v) * 255 / 120)))
    ink = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ink.putalpha(alpha)
    # the tile's shading is mid-grey; only true ink is near black, so box by that
    box = lum.point(lambda v: 255 if v < 80 else 0).getbbox()
    box = (max(0, box[0] - 4), max(0, box[1] - 4), box[2] + 4, box[3] + 4)
    ink = ink.crop(box)
    pad = 12
    canvas = Image.new("RGBA", (ink.width + 2 * pad, ink.height + 2 * pad), (0, 0, 0, 0))
    canvas.paste(ink, (pad, pad))
    d = os.path.join(out, f"aa-{n}.imageset")
    os.makedirs(d, exist_ok=True)
    canvas.save(os.path.join(d, f"aa-{n}.png"))
    json.dump({"images": [{"filename": f"aa-{n}.png", "idiom": "universal", "scale": "3x"}],
               "info": {"author": "xcode", "version": 1}}, open(os.path.join(d, "Contents.json"), "w"), indent=2)
    print(n, canvas.size)
