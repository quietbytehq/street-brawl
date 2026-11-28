#!/usr/bin/env python3
"""One-off: the generated walk frames were drawn larger than each character's idle pose (heads up to
25% wider), so heroes visibly grew when they started walking. Rescale each walk set so its size
matches the idle pose, judged by both head width and height. Run once, then tools/anchor_frames.py."""
import glob, os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def measure(path):
    a = np.asarray(Image.open(path).convert("RGBA"))[..., 3] > 128
    h = a.shape[0]
    top = np.nonzero(a.any(1))[0][0]
    xs = np.nonzero(a[top:top + int(0.09 * h)].any(0))[0]
    return h, xs[-1] - xs[0]

import sys
only = sys.argv[1:]          # optional: character ids to rescale (default: all)
for d in sorted(glob.glob(os.path.join(ROOT, "art/chars/*"))):
    if only and os.path.basename(d) not in only:
        continue
    if not os.path.exists(d + "/walk8.png"):
        continue
    ih, iw = measure(d + "/idle.png")
    walks = sorted(glob.glob(d + "/walk*.png"))
    m = [measure(p) for p in walks]
    wh = float(np.median([x[0] for x in m]))
    ww = float(np.median([x[1] for x in m]))
    f = float(np.clip(np.sqrt((ih / wh) * (iw / ww)), 0.9, 1.0))
    for p in walks:
        im = Image.open(p).convert("RGBA")
        im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS).save(p)
    print(os.path.basename(d), "walk scale", round(f, 3))
