"""Bake the sky from 4K HDRIs and the PPM produced by bake_cloud_volume.cpp."""
import argparse
import io
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image, ImageFilter

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("ceiling", type=Path, help="Approaching Storm 4K HDR panorama")
parser.add_argument("banks", type=Path, help="Mud Road Pure Sky 4K HDR panorama")
parser.add_argument("volume", type=Path, help="Offline cloud volume rendered to PPM")
args = parser.parse_args()


def expose(path, is_ceiling):
    data = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", str(path), "-frames:v", "1",
        "-pix_fmt", "gbrpf32le", "-f", "rawvideo", "pipe:1"
    ])
    g, b, r = np.frombuffer(data, np.float32).reshape(3, 2048, 4096)[:, :990]
    luminance = np.log2(np.maximum(0.00001, 0.65*g + 0.09*b + 0.26*r))
    lo, hi = (np.quantile(luminance[60:880], [.012, .997]) if is_ceiling else
              np.quantile(luminance, [.01, .97]))
    base = np.clip((luminance-lo)/(hi-lo), 0, 1)
    image = Image.fromarray(np.uint8(255*base))
    soft = np.asarray(image.filter(ImageFilter.GaussianBlur(39)))/255
    fine = np.asarray(image.filter(ImageFilter.GaussianBlur(4)))/255
    return np.clip(base + (base-soft)*.42 + (base-fine)*.27, 0, 1)


ceiling = expose(args.ceiling, True)
banks = expose(args.banks, False)
photos = np.uint8(255*np.stack([ceiling, banks, np.zeros_like(ceiling)], axis=-1))
# Preserve the photographic master grade used by this pass.
master = io.BytesIO()
Image.fromarray(photos).save(master, format="JPEG", quality=97, subsampling=0)
master.seek(0)
atlas = np.array(Image.open(master))
volume = np.asarray(Image.open(args.volume).convert("RGB"))
height, width = atlas.shape[:2]
for half in range(2):
    low, high = half*height//2, (half+1)*height//2
    strip = np.asarray(Image.fromarray(volume[:, :, half]).resize(
        (width, high-low-6), Image.Resampling.LANCZOS))
    atlas[low+3:high-3, :, 2] = strip
    atlas[low:low+3, :, 2] = strip[0]
    atlas[high-3:high, :, 2] = strip[-1]
out = Path(__file__).resolve().parents[2] / "art/arena/cloud_cover.jpg"
Image.fromarray(atlas).save(out, subsampling=0, quality=97, optimize=True)
