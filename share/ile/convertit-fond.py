#!/usr/bin/env python3
"""Convertit une petite vidéo pixel art (480 px de large au plus) en .ilf, le format léger de ile-fond."""
import subprocess, struct, sys, zlib, json
import numpy as np
src, dst = sys.argv[1:3]
s = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height,r_frame_rate", "-of", "json", src]))["streams"][0]
w, h = s["width"], s["height"]; a, b = map(int, s["r_frame_rate"].split("/")); fps = max(1, round(a / b))
if w > 480 or h > 480: sys.exit(5)
raw = np.frombuffer(subprocess.check_output(["ffmpeg", "-v", "error", "-i", src, "-filter_complex", "split[a][b];[a]palettegen=256:reserve_transparent=0:stats_mode=full[p];[b][p]paletteuse=dither=none", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"]), np.uint8).reshape(-1, h, w, 3)
if len(raw) > 2000: sys.exit(5)
v = (raw[..., 0].astype(np.uint32) << 16) | (raw[..., 1].astype(np.uint32) << 8) | raw[..., 2]
pal, idx = np.unique(v, return_inverse=True)
if len(pal) > 256: sys.exit("trop de couleurs")
idx = idx.reshape(-1, h, w).astype(np.uint8); out = []
for i, f in enumerate(idx): out.append(zlib.compress((f if i == 0 else f ^ idx[i - 1]).tobytes(), 9))
o = 4 + 8 + 1024 + 4 * (len(out) + 1); pos = [o]
for z in out: pos.append(pos[-1] + len(z))
with open(dst, "wb") as g:
    g.write(b"ILF1" + struct.pack("<4H", w, h, fps, len(out)) + np.pad(pal.astype("<u4"), (0, 256 - len(pal))).tobytes() + struct.pack(f"<{len(pos)}I", *pos) + b"".join(out))
