#!/usr/bin/env python3
"""Write art/chars/<id>/anchors.json.

For every frame:
  x     - horizontal anchor (texture px from the left edge) the game lines the frame up on
  head  - centre of the head [x, y]
  top   - first opaque row
  hand  - front hand point (used for weapon swings on attack frames)
Walk frames are anchored on the HEAD (the steadiest point in a walk), offset so the head stays where
it is in the idle pose. Other frames use the spine. A "_walk" entry stores the cycle length (texture
px travelled per full 8-frame cycle) measured from the stride, so feet plant instead of sliding.
Re-run after replacing any character frames. Needs pillow + numpy."""
import glob, json, os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def spine_x(a):
    h, w = a.shape
    band = a[int(h * 0.15):int(h * 0.62)].sum(0).astype(float)
    k = max(9, w // 14)
    return int(np.argmax(np.convolve(band, np.ones(k) / k, mode="same")))

def head(a):
    h, w = a.shape
    top = int(np.nonzero(a.any(1))[0][0])
    band = a[top:top + int(0.09 * h)]
    xs = np.nonzero(band.any(0))[0]
    return top, [float((xs[0] + xs[-1]) / 2), float(top + 0.045 * h)]

def hand_pt(a, lo, hi):
    h, w = a.shape
    y0, y1 = int(h * lo), int(h * hi)
    band = a[y0:y1]
    xs = np.nonzero(band.any(0))[0]
    if len(xs) == 0:
        return None
    x = int(xs.max())
    return [x, int(y0 + np.nonzero(band[:, x])[0].mean())]

def stride(a):
    h, w = a.shape
    xs = np.nonzero(a[int(h * 0.93):].any(0))[0]
    return float(xs[-1] - xs[0])

for d in sorted(glob.glob(os.path.join(ROOT, "art/chars/*"))):
    anc, masks = {}, {}
    for f in sorted(glob.glob(d + "/*.png")):
        n = os.path.basename(f)[:-4]
        a = np.asarray(Image.open(f).convert("RGBA"))[..., 3] > 128
        masks[n] = a
        h, w = a.shape
        top, hd = head(a)
        rec = {"x": spine_x(a), "w": w, "h": h, "top": top, "head": hd}
        hp = hand_pt(a, 0.12, 0.5) if n.startswith("atk") else hand_pt(a, 0.36, 0.56)
        if hp:
            rec["hand"] = hp
        anc[n] = rec
    nw = 0
    while "walk%d" % (nw + 1) in anc:
        nw += 1
    if "idle" in anc and nw >= 6:
        idle = anc["idle"]
        lead = 0.5 * (idle["head"][0] - idle["x"])        # head sits this far ahead of the anchor
        strides = []
        for i in range(1, nw + 1):
            r = anc["walk%d" % i]
            r["x"] = int(round(r["head"][0] - lead))
            strides.append(stride(masks["walk%d" % i]))
        contact = float(np.mean(sorted(strides)[-4:]))   # the widest poses are the foot plants
        anc["_walk"] = {"cycle": round(2.0 * contact * 0.9, 1)}
    json.dump(anc, open(os.path.join(d, "anchors.json"), "w"))
    print(os.path.basename(d), len(anc), "frames", anc.get("_walk", ""))
