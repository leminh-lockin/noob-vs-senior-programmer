# Roblox asset upload list

The environment had no `ROBLOX_API_KEY`. The local place loads its bundled UI images without Roblox asset IDs.

- Upload `assets/final/panel.png`, `assets/final/button.png`, `assets/final/primary.png`, and `assets/final/hero.png` as images for the experience owner.
- Import `assets/final/cabinet.fbx` as a model. Use its preview to check orientation and materials. The Studio build already includes a native cabinet.
- Record the IDs in [roblox_ids.json](../tools/art/roblox_ids.json) and [assets.md](assets.md), then run the packer and rebuild the place.
