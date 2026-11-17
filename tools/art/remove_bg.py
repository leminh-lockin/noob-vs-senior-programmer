import argparse
from collections import deque
import os
from pathlib import Path

from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument("source", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("--mode", choices=("key", "rembg"), default="key")
args = parser.parse_args()
image = Image.open(args.source).convert("RGBA")
if args.mode == "rembg":
    os.environ.setdefault("U2NET_HOME", "C:/AITools/models/rembg")
    from rembg import new_session, remove
    if not (Path(os.environ["U2NET_HOME"]) / "isnet-anime.onnx").is_file():
        parser.error("Install the documented IS-Net anime ONNX weight in U2NET_HOME first")
    image = remove(image, session=new_session("isnet-anime"))
else:
    pixels = image.load()
    width, height = image.size
    red, green, blue, _ = pixels[0, 0]
    visited = set()
    edge = deque([(x, y) for x in range(width) for y in (0, height - 1)] +
                 [(x, y) for x in (0, width - 1) for y in range(height)])
    while edge:
        x, y = edge.popleft()
        if (x, y) in visited or not (0 <= x < width and 0 <= y < height):
            continue
        visited.add((x, y))
        r, g, b, a = pixels[x, y]
        distance = max(abs(r-red), abs(g-green), abs(b-blue))
        if distance < 48:
            pixels[x, y] = (r, g, b, min(a, max(0, (distance - 21) * 9)))
            edge.extend(((x-1, y), (x+1, y), (x, y-1), (x, y+1)))
bounds = image.getbbox()
if not bounds:
    parser.error("Background removal produced an empty image")
image.crop(bounds).save(args.output)
