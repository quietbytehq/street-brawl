import sys, numpy as np
from PIL import Image
from scipy import ndimage
src, outdir, cid, cols = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
im = np.asarray(Image.open(src).convert('RGB')).astype(float)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
# magenta-ness: high r and b, low g
mag = np.minimum(r, b) - g
alpha = np.clip((150 - mag) / 70.0, 0, 1)            # 1 = character, 0 = background
alpha = ndimage.minimum_filter(alpha, size=3)          # eat the 1px magenta fringe
fg = alpha > 0.5
fg = ndimage.binary_opening(fg, iterations=1)
rows = []
H, W = fg.shape
for rr in range(2):
    for cc in range(cols):
        cell = np.zeros_like(fg)
        cell[rr*H//2:(rr+1)*H//2, cc*W//cols:(cc+1)*W//cols] = fg[rr*H//2:(rr+1)*H//2, cc*W//cols:(cc+1)*W//cols]
        lab, n = ndimage.label(ndimage.binary_dilation(cell, iterations=4))
        sizes = ndimage.sum(cell, lab, range(1, n + 1))
        li = int(np.argmax(sizes)) + 1
        keep = np.zeros_like(fg)
        for k2 in range(1, n + 1):
            if sizes[k2 - 1] > 0.12 * sizes.max():
                keep |= lab == k2
        rows.append(keep)
print(cid, len(rows))
# despill: pull magenta out of edge pixels
spill = np.clip(np.minimum(r, b) - g, 0, None) * (1 - alpha) * 0.0
out = im.copy()
m = np.minimum(r, b) - g
edge = (alpha > 0) & (alpha < 1) | (m > 30)
lim = g + 25
out[..., 0] = np.where(edge, np.minimum(r, np.maximum(lim, r * 0.6)), r)
out[..., 2] = np.where(edge, np.minimum(b, np.maximum(lim, b * 0.6)), b)
for k, keep in enumerate(rows):
    a = (alpha * keep * 255).astype(np.uint8)
    ys, xs = np.nonzero(a > 10)
    sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    rgba = np.dstack([out[sl].astype(np.uint8), a[sl]])
    Image.fromarray(rgba).save(f'{outdir}/walk{k+1}.png')
