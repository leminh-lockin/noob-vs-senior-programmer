"""Upscale through the local Vulkan executable with a validated Pillow fallback."""
import argparse
import subprocess
from pathlib import Path

from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument("source", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("--scale", type=int, choices=(2, 3, 4), default=2)
args = parser.parse_args()
exe = Path("C:/AITools/upscaler/realesrgan-ncnn-vulkan.exe")
source = Image.open(args.source)
expected = tuple(side * args.scale for side in source.size)
try:
    process = subprocess.run([str(exe), "-i", str(args.source.resolve()), "-o",
                              str(args.output.resolve()), "-n", "realesr-animevideov3",
                              "-s", str(args.scale), "-t", "128"],
                             cwd=exe.parent, check=True, capture_output=True, timeout=110)
    if b"failed" in process.stderr.lower():
        raise OSError("Vulkan reported a device failure")
    with Image.open(args.output) as output:
        if output.size != expected or not output.convert("RGBA").getbbox():
            raise OSError("Vulkan produced an empty or incomplete image")
except (OSError, subprocess.SubprocessError) as err:
    print(f"Using Pillow Lanczos: {err}")
    source.resize(expected, Image.Resampling.LANCZOS).save(args.output)
