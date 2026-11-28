#!/usr/bin/env python3
import os, sys, glob
sys.path.insert(0, os.path.dirname(__file__))
from cut_sprites import cut
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art_raw")
CHARS = {"travis":19,"cherry":18,"magnus":17,"dreads":16,"ember":15,"roxie":14,"striker":13,"kage":12,"beast":11,"stutz":10,"kabuto":9,"krone":8}
for name, idx in CHARS.items():
    cut(os.path.join(RAW, "sbgen_%02d.jpg" % idx), os.path.join(ROOT, "art", "chars", name), "green" if name=="roxie" else "magenta")
PROPS = ["drum","crate","trashcan","tyres","vending","phonebooth","burger","chicken","soda","pipe","knife","cash"]
cut(os.path.join(RAW, "sbgen_00.jpg"), os.path.join(ROOT, "art", "props"), "magenta", PROPS, min_area=600, min_h=14)
# contact sheet of cut frames for review
rows = []
for name in list(CHARS) + ["../props"]:
    d = os.path.join(ROOT, "art", "chars", name)
    import json as _j
    fs = [os.path.join(d, k + ".png") for k in _j.load(open(os.path.join(d, "meta.json")))]
    rows.append([Image.open(f) for f in fs])
cw, ch = 150, 130
sheet = Image.new("RGB", (cw*12, ch*len(rows)), (40,44,60))
for y,row in enumerate(rows):
    for x,im in enumerate(row[:12]):
        t = im.copy(); t.thumbnail((cw-6, ch-6))
        sheet.paste(t, (x*cw + (cw-t.width)//2, y*ch + ch-3-t.height), t)
sheet.save(os.path.join(RAW, "_cut_review.jpg"), quality=85)

# ---- manual fixes -------------------------------------------------------
import numpy as np
from scipy import ndimage as ndi
from cut_sprites import key, bbox

def pieces(path, mode, box=None, min_area=2500):
    im = Image.open(path)
    if box: im = im.crop(box)
    rgba = key(im, mode)
    solid = rgba[...,3] > 128
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=1))
    out = []
    for i, sl in enumerate(ndi.find_objects(lab), 1):
        m = (lab[sl]==i) & solid[sl]
        if m.sum() < min_area: continue
        p = rgba[sl].copy(); p[...,3] = np.where(ndi.binary_dilation(m, iterations=2), p[...,3], 0)
        out.append((sl[1].start, Image.fromarray(p, "RGBA")))
    return [p for _, p in sorted(out, key=lambda t: t[0])]

def trim(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())

def scaled(im, f):
    return im.resize((max(1, round(im.width*f)), max(1, round(im.height*f))), Image.LANCZOS)

cdir = lambda n: os.path.join(ROOT, "art", "chars", n)
# Roxie: hurt + ko came out merged on the main sheet; use the dedicated 3-pose sheet
fix = os.path.join(RAW, "sbnew_0.jpg")
if os.path.exists(fix):
    idle2, hurt2, ko2 = pieces(fix, "green")[:3]
    f = Image.open(os.path.join(cdir("roxie"), "idle.png")).height / idle2.height
    scaled(hurt2, f).save(os.path.join(cdir("roxie"), "hurt.png"))
    scaled(ko2, f).save(os.path.join(cdir("roxie"), "ko.png"))
# Beast: hurt/ko overlap on the sheet. KO = lower part of the merged blob, hurt = idle leaning back
b = cdir("beast")
idle = Image.open(os.path.join(b, "idle.png"))
blob = pieces(os.path.join(RAW, "sbgen_11.jpg"), "magenta", (925, 384+175, 1376, 768))
ko = trim(max(blob, key=lambda p: p.width))
scaled(ko, idle.height*1.08/ko.width).save(os.path.join(b, "ko.png"))
pad = Image.new("RGBA", (idle.width+80, idle.height+20), (0,0,0,0)); pad.paste(idle, (60, 20))
trim(pad.rotate(13, resample=Image.BICUBIC, center=(60+idle.width//2, idle.height+20))).save(os.path.join(b, "hurt.png"))
# review sheet
rows = [[Image.open(os.path.join(cdir(n), k + ".png")) for k in ["idle","walk1","walk2","walk3","walk4","jump","atk1","atk2","atk3","atk4","hurt","ko"]] for n in CHARS]
sheet = Image.new("RGB", (cw*12, ch*len(rows)), (40,44,60))
for y,row in enumerate(rows):
    for x,im in enumerate(row):
        t = im.copy(); t.thumbnail((cw-6, ch-6))
        sheet.paste(t, (x*cw + (cw-t.width)//2, y*ch + ch-3-t.height), t)
sheet.save(os.path.join(RAW, "_cut_review.jpg"), quality=85)
