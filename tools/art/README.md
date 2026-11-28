# Factory Cartridge art tools

Run these commands from the repository root with the local ComfyUI server on `127.0.0.1:8188`. Use the Windows venv interpreter at `C:/AITools/art-venv/Scripts/python.exe`. The install log and raw review batches live under `C:/AITools`.

| Tool | Example arguments |
| --- | --- |
| `gen_image.py` | `"an isolated cabinet screenprint" C:/AITools/variants/example --count 6 --seed 7000 --size 512` |
| `remove_bg.py` | `source.png cutout.png --mode key` or `--mode rembg` |
| `upscale.py` | `cutout.png larger.png --scale 2` |
| `make_9slice.py` | `source.png assets/final/button.png --border 16` |
| `pack_ui.py` | `--variants C:/AITools/ui-variants --texture assets/final/enamel-grain.png --select 1 2 1` |
| `blender_run.ps1` | `-Script tools/art/cabinet_mesh.py -Output C:/AITools/meshes -Variant 1` |

On Windows, run the wrapper as `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools/art/blender_run.ps1 -Script tools/art/cabinet_mesh.py -Output C:/AITools/meshes -Variant 1`.

The art settings live in `style.json`. ComfyUI loads SD 1.5 FP16 from `C:/AITools/models/checkpoints`. The background tool uses either an edge-connected color mask or the Apache-2.0 SkyTNT IS-Net ONNX at `C:/AITools/models/rembg/isnet-anime.onnx`. The upscaler validates Vulkan output and falls back to Pillow when the driver fails. Pillow, requests, rembg, and zstandard come from PyPI.

Run `pack_ui.py` without arguments after editing an approved PNG or its JSON sidecar. It rebuilds the local Studio texture module. Keep `CabinetPixels.luau` in sync with the PNGs. Uploaded asset IDs belong in `tools/art/roblox_ids.json`; rerun the packer to propagate them.

Model licenses: [SD 1.5](https://huggingface.co/Comfy-Org/stable-diffusion-1.5), [IS-Net](https://huggingface.co/skytnt/anime-seg), and [Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN). Uploadable PNG and FBX sources live in assets/final.
