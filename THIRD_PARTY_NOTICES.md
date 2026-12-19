# Third-party notices

This repository does not contain Astroneer or its assets.

The Swift builder, CLI, tests and packaging scripts are adapted from
[Quasimorph for macOS](https://github.com/kvyb/Quasimorph-for-macOS/tree/3c5ec089d650afdf55756cb7c926991847ef0a7e).
The upstream MIT copyright notice is preserved in [LICENSE](LICENSE).

The CLI downloads these pinned components from their linked release pages:

| Component | Version | Source | License |
|---|---:|---|---|
| Sikarugir wrapper template | 1.0.11 | [Sikarugir-App/Wrapper](https://github.com/Sikarugir-App/Wrapper/releases/tag/v1.0) | Publisher terms; not covered by this repository's MIT license |
| Whisky Wine runtime | 4.8.11 (Wine 11.19) | [frankea/Whisky](https://github.com/frankea/Whisky/releases/tag/v4.8.11) | Wine and bundled component licenses |
| DXMT | 0.80, included by the Whisky runtime | [3Shain/dxmt](https://github.com/3Shain/dxmt) | [DXMT license](https://github.com/3Shain/dxmt/blob/v0.80/LICENSE) and bundled component licenses |
| DXVK and MoltenVK | Bundled with Whisky 4.8.11 for the Steam UI | [Whisky dependencies](https://github.com/frankea/Whisky/blob/main/docs/DEPENDENCIES.md) | [DXVK](https://github.com/doitsujin/dxvk/blob/master/LICENSE) and [MoltenVK](https://github.com/KhronosGroup/MoltenVK/blob/main/LICENSE) licenses |
| 7-Zip | 26.02 | [ip7z/7zip](https://github.com/ip7z/7zip/releases/tag/26.02) | LGPL-2.1-or-later with unRAR restriction; BSD portions |
| Steam installer | Pinned 2026-08-05 download | [Valve](https://store.steampowered.com/about/) | Valve terms; downloaded only for Steam mode |
| ASTRONEER client icon | App 361420 | [Steam CDN](https://shared.fastly.steamstatic.com/community_assets/images/apps/361420/4988749c9eac9dffec5ef052bec757b4d3aa2bf0.ico) | Game artwork belongs to its rights holders. Downloaded for the local app at build time. |

Exact URLs and SHA-256 values are recorded in [`Dependencies.lock.json`](Dependencies.lock.json).

Local mode copies a user's game files only into that user's local output. Steam mode lets Valve's client download the game after ownership verification. This project does not publish or provide license-bypass logic for the game.
