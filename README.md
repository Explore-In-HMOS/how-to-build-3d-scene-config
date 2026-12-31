> **Note:** To access all shared projects, get information about environment setup, and view other guides, please visit [Explore-In-HMOS Index](https://github.com/Explore-In-HMOS/hmos-index).
>
> **Catalog:** See this project with related samples on the [catalog website](https://explore-in-hmos.github.io/projects/how-to-build-3d-scene-config/), or [browse all samples](https://explore-in-hmos.github.io/). New here? Read the [introduction article](https://medium.com/huawei-developers/600-open-source-samples-for-building-harmonyos-apps-24bbb370caf6).

# How to Build 3D Scene Config

A wearable 3D scene setup and resource management sample for HarmonyOS smart wearables. The app loads a bundled glTF chess set, inspects the scene node tree, organizes the 32 pieces into logical color groups at runtime, configures a wearable-appropriate light and camera, builds a resource inventory, and lets the user toggle the visibility of each group with a single tap. The codelab teaches how to load, traverse, reorganize, and render a 3D scene efficiently on a watch using ArkGraphics 3D.

# Preview

<div>
  <img src="screenshots/1.png" width="24%">
  <img src="screenshots/2.png" width="24%">
  <img src="screenshots/3.png" width="24%">
</div>

# Use Cases

- **3D Scene Loading and Inspection**: Demonstrates how to load a glTF model with `Scene.load` and traverse the resulting node tree with `Container` and `NodeType`, distinguishing geometry, light, and camera nodes.
- **Runtime Node Organization**: Shows how to create empty group nodes and re-parent existing nodes into them with `Container.append`, building a logical hierarchy that did not exist in the source asset.
- **Wearable-Efficient Rendering and Resource Management**: Illustrates choosing the lightweight forward rendering pipeline for wearable GPUs, classifying scene resources by `SceneResourceType`, and releasing resources explicitly with `destroy`.

**Target APIs**

| Module | Method | Role |
|---|---|---|
| Scene | `load` | Loads the glTF model into a 3D scene |
| Scene | `getResourceFactory` | Obtains the factory used to create scene resources |
| SceneResourceFactory | `createNode` | Creates the empty group nodes for the two sides |
| SceneResourceFactory | `createLight` | Creates the directional light (the asset has none) |
| SceneResourceFactory | `createCamera` | Creates the camera using the API 21 parameter overload |
| SceneResourceFactory | `createMaterial` | Creates a throwaway material for the lifecycle demo |
| Container | `append` / `get` / `count` | Traverses and re-parents nodes in the scene tree |
| Node | `children` / `nodeType` / `visible` | Tree navigation and group visibility toggling |
| SceneResource | `name` / `resourceType` / `destroy` | Inspects and releases scene resources |
| SceneResourceType | (enum) | Classifies resources when building the inventory |
| SceneNodeParameters | `name` | Names group, light, and camera nodes at creation |
| SceneResourceParameters | `name` | Names the material created for the lifecycle demo |
| RenderingPipelineType | `FORWARD_LIGHTWEIGHT` | Selects the wearable-appropriate render pipeline |

# Technology

## Stack
- **Languages**: ArkTS, ArkUI
- **Frameworks**: HarmonyOS SDK 6.0.1(21)
- **Tools**: DevEco Studio Version 6.0.1.251
- **Libraries & Kits**:
  - `@kit.ArkGraphics3D` — Scene, SceneResourceFactory, Container, Node, Camera, Light, and related 3D scene types
  - `@kit.ArkUI` — Component3D for rendering the scene, tap gesture handling
  - `@kit.LocalizationKit` — resourceManager for reading node names and the light color from resource files

## Required Permissions
None. The application loads a bundled asset from `rawfile` and renders locally; it does not access the network or run background tasks.

# Directory Structure
```
entry/src/main/
├── ets/
│   ├── pages/
│   │   └── Index.ets               // Main UI page: loads the scene, orchestrates setup, handles taps
│   └── scene/
│       └── SceneSetup.ets          // Scene logic: organize, light/camera, resource inventory, math helpers
└── resources/
    ├── rawfile/
    │   └── ChessSet.glb            // Bundled chess set asset (33 nodes, 3 materials)
    └── base/element/
        ├── string.json             // Node names and name prefixes
        └── color.json              // Directional light color
```
# Constraints and Restrictions

## Supported Device
- Huawei Watch 5
## Requirements
- A physical wearable device. The wearable emulator image does not include `SystemCapability.ArkUi.Graphics3D`; importing `@kit.ArkGraphics3D` on that emulator fails at module load, so ArkGraphics 3D apps must be run on real hardware.
- HarmonyOS API level 21 or higher (the `createCamera` overload with `CameraParameters` and `RenderingPipelineType` requires API 21).

# License

How to Build 3D Scene Config is distributed under the terms of the [MIT License](./LICENSE).