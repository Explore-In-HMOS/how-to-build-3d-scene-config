# How to Build 3D Scene Config

HarmonyOS smart watch codelab for 3D scene setup and resource management with ArkGraphics 3D. It loads a bundled glTF chess set, walks the node tree, creates two empty group nodes and re-parents the pieces into them by name prefix (White/Black), adds a directional light and a camera with the forward lightweight pipeline, builds an inventory of meshes and materials, and shows `destroy()` on a throwaway material. Tapping the screen cycles visibility: both sides, black hidden, white hidden. Part of the [Explore-In-HMOS sample catalog](https://github.com/Explore-In-HMOS/hmos-index).

## Project

| | |
|---|---|
| Platform | Smart wearable (HarmonyOS watch), `deviceTypes: ["wearable"]` (the `ohosTest` module declares `phone`) |
| Language | ArkTS with ArkUI, Stage model, single page |
| SDK | HarmonyOS 6.0.1(21), target and compatible (`build-profile.json5`); API 21 is required for `createCamera` with `CameraParameters` |
| Kits | ArkGraphics 3D (`Scene`, `SceneResourceFactory`, `Container`, `Node`, `Light`, `Camera`, `RenderingPipelineType`, `SceneResourceType`), ArkUI (`Component3D`); resources read through the host context's `resourceManager` |
| Permissions | None |
| Assets | `entry/src/main/resources/rawfile/ChessSet.glb` |
| Tests | Template only (`assertContain`) |
| Tested on | Huawei Watch 5 |

## Layout

| Path | Role |
|---|---|
| `entry/src/main/ets/pages/Index.ets` | `Scene.load`, then `readConfig`, organize, light and camera, inventory; `Component3D`; tap handler `cycleVisibility` |
| `entry/src/main/ets/scene/SceneSetup.ets` | `primeSceneTree`, `organizePieces`, `setupLightAndCamera` (with `lookAt`), `buildResourceInventory`, `SceneConfig`, `PieceGroups`, `argbToColor` |
| `entry/src/main/resources/base/element/string.json` | Group names, piece name prefixes, light and camera node names |
| `entry/src/main/resources/base/element/color.json` | `scene_light_color` |

## How the scene is organized

- Read resources only inside the `Scene.load` callback; the code notes that reading them before the load keeps the tree from populating.
- `primeSceneTree` walks the whole tree once first because children containers fill lazily.
- The pieces sit under `scene.root.children.get(0)` (the wrapper). `organizePieces` copies the wrapper's children into an array before calling `append`, because `append` moves the node and shifts indices.
- The group nodes are appended to the wrapper before that copy, and their names (`WhitePieces`, `BlackPieces`) start with the piece prefixes, so the loop also tries to append each group into itself. Create the groups after collecting the pieces, or skip them, when changing this code.
- Visibility is set on the group node, so all 16 children follow.
- The ArkGraphics 3D module is missing from the wearable emulator image (`SystemCapability.ArkUi.Graphics3D`); run on hardware.

## Build and run

1. Open the repository root in DevEco Studio 6.0.1 or later; the first sync runs `ohpm install`.
2. Signing: `signingConfigs` in `build-profile.json5` is empty on purpose. Use File > Project Structure > Signing Configs > Automatically generate signature, or a manual profile with the watch UDID.
3. Build: Build > Build Hap(s), or `hvigorw assembleHap --mode module -p product=default` with the DevEco command line tools.
4. Run on a physical watch. Device setup: [Run on a Smart Wearable](https://github.com/Explore-In-HMOS/hmos-index/blob/main/docs/GETTING_STARTED.md#5-run-on-a-smart-wearable).

## Conventions

- Write "HarmonyOS", never "HarmonyOS NEXT" or "Harmony OS", in code, strings and docs.
- The first line of `README.md` is the catalog index note; keep it first. README titles use "How To ..." with every word capitalized.
- Keep node names and prefixes in `string.json`, not in code.
- Never commit signing material (`*.p12`, `*.cer`, `*.p7b`).
- License: MIT, `Copyright (c) 2026 Explore-In-HMOS`.
