# Factory Cartridge art report

Factory Cartridge uses the visual language of an industrial arcade cabinet. The palette is warm ink, oxide red, stamped amber, and ivory. Plates use clipped corners, offset shadows, pin highlights, and a subtle enamel grain. The menu uses Bangers headlines, Roboto supporting text, and a monospace editor. The arena lighting and cabinet props follow the same palette.

## Delivered assets

- Panel, secondary button, and primary button plates, each with Roblox SliceCenter metadata.
- An original terminal illustration and a locally generated enamel grain swatch. The swatch is baked into the three plates.
- A 1,512-triangle cabinet kit with palette materials, FBX, and a Blender render. Matching native parts appear in the Studio arena pending mesh upload.
- Compressed PNG-derived UI textures in the place, a button sound, hover and press states, and larger compact-layout controls.

See [the catalog](assets.md), [upload list](UPLOAD_ME.md), and [the versioned style](../tools/art/style.json).

## Review

Scores are style, small-size readability, silhouette, and artifact cleanliness on a 1–10 scale. Review sheets and unselected variants stay in `C:/AITools`.

| Terminal round | Six scores in seed order | Decision |
| --- | --- | --- |
| 6100–6105 | 8/8/7/6, 7/6/8/3, 7/7/7/5, 7/7/8/4, 7/7/7/4, 6/5/6/2 | Reworked the prompt. Several signs had malformed lettering or the cabinet was cropped. |
| 6200–6205 | 7/8/8/6, 6/5/5/4, 7/6/6/4, 8/8/6/7, 8/7/7/7, 7/6/6/4 | Reworked as a bold screenprint to improve edges and reduce stray markings. |
| 6300–6305 | **9/9/9/9**, 7/6/6/6, 7/8/9/5, 8/8/7/6, 6/5/5/7, 7/7/7/5 | Chose 6300. It reads at small size and has a complete ink silhouette. |

Enamel seeds 6800–6805 scored 7/6/5/7, 6/7/8/7, 7/6/6/6, 8/7/7/7, **9/8/8/9**, and 8/7/7/7 as material swatches. I cropped a clean field from 6804.

I reviewed the six textured layout variants of each plate. Each set was scored in variant order below.

| Plate | Scores in variant order | Chosen |
| --- | --- | --- |
| Panel | 8/8/8/9, **9/9/9/9**, 8/9/8/9, 8/8/8/9, 8/8/8/9, 8/8/8/9 | 1 |
| Button | 8/8/8/9, 8/9/8/9, **9/9/9/9**, 8/8/8/9, 8/8/8/9, 8/8/8/9 | 2 |
| Primary | 8/8/8/9, **9/9/9/9**, 8/9/8/9, 8/8/8/9, 8/8/8/9, 8/8/8/9 | 1 |

Cabinet renders 0–5 scored 8/9/8/9, **9/9/9/9**, 9/8/8/9, 8/8/8/9, 8/8/8/9, and 8/9/8/9. Variant 1 has the clearest screen surround and control deck. I rerendered the six after enabling material nodes to verify their exported palette.

## Local tools and exceptions

- ComfyUI 0.46.0 NVIDIA portable, served on `127.0.0.1:8188`. The pipeline generated 24 images from the Comfy-Org SD 1.5 FP16 checkpoint. SDXL and LCM download attempts hit TLS failures, so I used the lighter tier and prompt styling. [Model and license](https://huggingface.co/Comfy-Org/stable-diffusion-1.5)
- Python 3.13 venv with requests, Pillow, rembg, Hugging Face Hub, and zstandard. The Apache-2.0 ONNX segmentation model ran but obscured the screenprint, so I used the edge-connected color key. [Segmentation model](https://huggingface.co/skytnt/anime-seg)
- Real-ESRGAN Vulkan is installed. It lost the device on this machine and emitted a blank image. The wrapper detects this and falls back to Pillow. The illustration already had enough source pixels for its 208-pixel runtime texture. [Official Real-ESRGAN releases](https://github.com/xinntao/Real-ESRGAN/releases)
- Existing Blender 5.1.2 rendered headlessly and exported the kit. Dedicated VRAM was below 12 GB, so image-to-3D was skipped.
- Roblox upload was skipped because the Open Cloud key was absent. PNGs and the FBX are ready for upload.
