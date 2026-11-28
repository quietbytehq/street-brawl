#!/usr/bin/env python3
"""Cut chroma-keyed sprite sheets (2 rows x 6) into individual transparent frames.
Needs numpy, pillow, scipy."""
import sys, os, json
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

NAMES = ["idle","walk1","walk2","walk3","walk4","jump","atk1","atk2","atk3","atk4","hurt","ko"]

def key(img, mode):
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    r,g,b = a[...,0],a[...,1],a[...,2]
    m = (np.minimum(r,b) - g) if mode == "magenta" else (g - np.maximum(r,b))
    alpha = np.clip(1.0 - (m-40.0)/70.0, 0, 1)
    out = a.copy()
    spill = np.clip(m,0,None)
    if mode == "magenta":
        out[...,0] = np.where(r>g, np.maximum(r-spill, g), r)
        out[...,2] = np.where(b>g, np.maximum(b-spill, g), b)
    else:
        out[...,1] = g - spill
    return np.dstack([np.clip(out,0,255), alpha*255]).astype(np.uint8)

def split_mask(mask):
    """split a boolean blob mask into left/right at its deepest column valley"""
    cols = ndi.uniform_filter1d(mask.sum(0).astype(float), 9)
    w = mask.shape[1]
    lo, hi = int(w*0.2), int(w*0.8)
    c = lo + int(np.argmin(cols[lo:hi]))
    L = mask.copy(); L[:, c:] = False
    R = mask.copy(); R[:, :c] = False
    return [clean(L), clean(R)]

def clean(mask):
    lab, n = ndi.label(mask)
    if n <= 1: return mask
    sizes = ndi.sum(mask, lab, range(1, n+1))
    keep = [i+1 for i,s in enumerate(sizes) if s >= 0.12*sizes.max()]
    return np.isin(lab, keep)

def bbox(mask):
    ys, xs = np.nonzero(mask)
    return ys.min(), ys.max()+1, xs.min(), xs.max()+1

def cut(path, outdir, mode="magenta", names=NAMES, min_area=2500, min_h=26, per_row=6):
    rgba = key(Image.open(path), mode)
    H,W = rgba.shape[:2]
    solid = rgba[...,3] > 128
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=1))
    rows = [[], []]
    for i, sl in enumerate(ndi.find_objects(lab), 1):
        m = (lab[sl]==i) & solid[sl]
        if m.sum() < min_area or (sl[0].stop-sl[0].start) < min_h: continue
        full = np.zeros((H,W), bool); full[sl] = m
        rows[0 if (sl[0].start+sl[0].stop)/2 < H*0.5 else 1].append(full)
    out = []
    for r, comps in enumerate(rows):
        while len(comps) > per_row:           # junk fragment: drop smallest
            comps.pop(int(np.argmin([m.sum() for m in comps])))
        guard = 0
        while len(comps) < per_row and guard < 8:   # merged figures: split widest
            guard += 1
            widest = comps.pop(int(np.argmax([bbox(m)[3]-bbox(m)[2] for m in comps])))
            y0,y1,x0,x1 = bbox(widest)
            for part in split_mask(widest[y0:y1, x0:x1]):
                if part.sum() < min_area/2: continue
                full = np.zeros((H,W), bool); full[y0:y1, x0:x1] = part
                comps.append(full)
        comps.sort(key=lambda m: bbox(m)[2])
        if r == 1 and len(comps) == per_row and names is NAMES:   # lying-down frame goes last
            asp = [ (bbox(m)[3]-bbox(m)[2]) / (bbox(m)[1]-bbox(m)[0]) for m in comps ]
            k = int(np.argmax(asp[-3:])) + len(comps)-3
            comps.append(comps.pop(k))
        out += comps
    os.makedirs(outdir, exist_ok=True)
    ok = len(out) == 2*per_row
    meta = {}
    for k, m in enumerate(out):
        y0,y1,x0,x1 = bbox(m)
        piece = rgba[y0:y1, x0:x1].copy()
        mm = ndi.binary_dilation(m[y0:y1, x0:x1], iterations=2)
        piece[...,3] = np.where(mm, piece[...,3], 0)
        name = names[k] if ok else "f%02d" % k
        Image.fromarray(piece, "RGBA").save(os.path.join(outdir, name + ".png"))
        meta[name] = [int(x1-x0), int(y1-y0)]
    json.dump(meta, open(os.path.join(outdir, "meta.json"), "w"))
    print(os.path.basename(outdir), len(out), "OK" if ok else "CHECK")
    return ok

if __name__ == "__main__":
    cut(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv)>3 else "magenta")
