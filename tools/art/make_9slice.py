import argparse
import json
from pathlib import Path

from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument("source", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("--border", type=int, default=16)
args = parser.parse_args()
image = Image.open(args.source).convert("RGBA")
width, height = image.size
if args.border < 1 or args.border * 2 >= min(width, height):
    parser.error("border must leave a stretchable center")
image.save(args.output)
args.output.with_suffix(".json").write_text(json.dumps({
    "SliceCenter": [args.border, args.border, width - args.border, height - args.border]
}) + "\n", encoding="utf-8")
