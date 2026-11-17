"""Queue deterministic checkpoint variants in the local ComfyUI API."""
import argparse
import json
import time
from pathlib import Path

import requests

STYLE = Path(__file__).with_name("style.json")
API = "http://127.0.0.1:8188"


def workflow(style, subject, seed, size):
    model = ["4", 0]
    clip = ["4", 1]
    graph = {"4": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": style["model"]}}}
    if style.get("lora"):
        graph["5"] = {"class_type": "LoraLoader", "inputs": {"model": model, "clip": clip,
            "lora_name": style["lora"], "strength_model": .65, "strength_clip": .65}}
        model, clip = ["5", 0], ["5", 1]
    for key, prompt in (("6", style["prompt_prefix"] + ", " + subject), ("7", style["negative_prompt"])):
        graph[key] = {"class_type": "CLIPTextEncode", "inputs": {"clip": clip, "text": prompt}}
    graph["8"] = {"class_type": "EmptyLatentImage", "inputs": {"width": size, "height": size, "batch_size": 1}}
    graph["9"] = {"class_type": "KSampler", "inputs": {"model": model, "positive": ["6", 0],
        "negative": ["7", 0], "latent_image": ["8", 0], "seed": seed, "steps": 15,
        "cfg": 6, "sampler_name": "euler", "scheduler": "normal", "denoise": 1}}
    graph["10"] = {"class_type": "VAEDecode", "inputs": {"samples": ["9", 0], "vae": ["4", 2]}}
    graph["11"] = {"class_type": "SaveImage", "inputs": {"images": ["10", 0], "filename_prefix": "factory"}}
    return graph


def generate(session, graph, destination):
    request = session.post(API + "/prompt", json={"prompt": graph}, timeout=20)
    if not request.ok:
        raise RuntimeError(request.text)
    prompt_id = request.json()["prompt_id"]
    deadline = time.monotonic() + 300
    while time.monotonic() < deadline:
        response = session.get(API + "/history/" + prompt_id, timeout=20)
        response.raise_for_status()
        match = response.json().get(prompt_id)
        if match:
            try:
                image = match["outputs"]["11"]["images"][0]
            except (KeyError, IndexError) as err:
                raise RuntimeError(str(match.get("status"))) from err
            output = session.get(API + "/view", params=image, timeout=30)
            output.raise_for_status()
            destination.write_bytes(output.content)
            return
        time.sleep(1)
    raise TimeoutError(prompt_id)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("subject")
    parser.add_argument("out", type=Path)
    parser.add_argument("--seed", type=int, default=2801)
    parser.add_argument("--count", type=int, default=6)
    parser.add_argument("--size", type=int, default=640)
    args = parser.parse_args()
    style = json.loads(STYLE.read_text(encoding="utf-8-sig"))
    args.out.mkdir(parents=True, exist_ok=True)
    with requests.Session() as session:
        for seed in range(args.seed, args.seed + args.count):
            destination = args.out / f"{seed}.png"
            if not destination.exists():
                generate(session, workflow(style, args.subject, seed, args.size), destination)
            print(destination, flush=True)


if __name__ == "__main__":
    main()
