#!/usr/bin/env python3
"""Pick up freshly downloaded sheets (elevator background, bonus-round car) and turn them into game art.
Safe to run any time: does nothing when there is nothing new. Needs pillow + numpy."""
import glob, os, shutil, subprocess, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art_raw")
HOME = os.path.expanduser("~")

def key(path, mode):
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = (np.minimum(r, b) - g) if mode == "magenta" else (g - np.maximum(r, b))
    alpha = np.clip(1.0 - (m - 40.0) / 70.0, 0, 1)
    out = a.copy(); sp = np.clip(m, 0, None)
    if mode == "magenta":
        out[..., 0] = np.where(r > g, np.maximum(r - sp, g), r)
        out[..., 2] = np.where(b > g, np.maximum(b - sp, g), b)
    else:
        out[..., 1] = g - sp
    return np.dstack([np.clip(out, 0, 255), alpha * 255]).astype(np.uint8)

def collect(patterns, dest):
    """move the newest matching download into art_raw/ under a fixed name"""
    found = []
    for pat in patterns:
        for d in ("Downloads", "Pictures", "Desktop", "Documents"):
            found += glob.glob(os.path.join(HOME, d, pat))
    if found:
        newest = max(found, key=os.path.getmtime)
        shutil.copy(newest, dest)
        for f in found:
            os.remove(f)
    return os.path.exists(dest)

changed = False
elev = os.path.join(RAW, "sheet_elev.jpg")
if collect(["sby_elev*.jpg"], elev) and not os.path.exists(os.path.join(ROOT, "art/bg/bg12.png")):
    Image.fromarray(key(elev, "green"), "RGBA").save(os.path.join(ROOT, "art/bg/bg12.png"))
    print("imported elevator background"); changed = True

cars = os.path.join(RAW, "sheet_cars.jpg")
if collect(["sby_cars*.jpg", "sbz_cars*.jpg"], cars) and not os.path.exists(os.path.join(ROOT, "art/props/car3.png")):
    c = key(cars, "magenta")
    rows = (c[..., 3] > 128).sum(1).astype(float)
    H = c.shape[0]
    cuts = [0]
    for f in (1 / 3, 2 / 3):          # split the three stacked cars at the emptiest rows
        lo, hi = int(H * (f - 0.1)), int(H * (f + 0.1))
        cuts.append(lo + int(np.argmin(rows[lo:hi])))
    cuts.append(H)
    for i in range(3):
        part = c[cuts[i]:cuts[i + 1]]
        ys, xs = np.nonzero(part[..., 3] > 128)
        Image.fromarray(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA").save(os.path.join(ROOT, "art/props/car%d.png" % (i + 1)))
    print("imported bonus-round car"); changed = True

if changed:
    subprocess.run(["godot", "--headless", "--path", ROOT, "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
