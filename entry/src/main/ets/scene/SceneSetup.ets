import { Scene, Node, NodeType, Container, SceneResourceFactory,
  CameraParameters, RenderingPipelineType, Camera, Light, LightType,
  Vec3, Quaternion, Color, SceneResource, SceneResourceType,
  Geometry, Mesh, Material, MaterialType } from '@kit.ArkGraphics3D';

// References to the two color groups, kept so the UI can toggle them.
export class PieceGroups {
  white: Node | null = null;
  black: Node | null = null;
}

// Accumulates unique resource names, keyed by SceneResourceType.
export class ResourceInventory {
  meshes: string[] = [];
  materials: string[] = [];

  addUnique(list: string[], name: string): void {
    if (list.indexOf(name) < 0) {
      list.push(name);
    }
  }
}

// Holds the configuration values read from the resource files.
export class SceneConfig {
  whiteName: string = 'WhitePieces';
  blackName: string = 'BlackPieces';
  whitePrefix: string = 'White';
  blackPrefix: string = 'Black';
  lightName: string = 'mainLight';
  cameraName: string = 'mainCamera';
  lightColor: Color = { r: 1, g: 1, b: 1, a: 1 };
}

// Converts an ARGB color resource value (0xAARRGGBB) to the 0..1 RGBA that
// ArkGraphics 3D expects.
export function argbToColor(argb: number): Color {
  let a: number = ((argb >> 24) & 0xff) / 255;
  let r: number = ((argb >> 16) & 0xff) / 255;
  let g: number = ((argb >> 8) & 0xff) / 255;
  let b: number = (argb & 0xff) / 255;
  return { r: r, g: g, b: b, a: a };
}

// Walks the whole tree once right after load. This first traversal also forces
// the lazily-populated children containers to materialize, which the organize
// and inventory steps depend on. Returns the total node count.
export function primeSceneTree(scene: Scene): number {
  if (!scene.root) {
    return 0;
  }
  return countNodes(scene.root);
}

function countNodes(node: Node): number {
  let total: number = 1;
  let children: Container<Node> = node.children;
  let count: number = children.count();
  for (let i = 0; i < count; i++) {
    let child: Node | null = children.get(i);
    if (child) {
      total += countNodes(child);
    }
  }
  return total;
}


function findSceneWrapper(scene: Scene): Node | null {
  if (!scene.root) {
    return null;
  }
  return scene.root.children.get(0);
}

// Creates two empty group nodes under the wrapper and moves each piece into the
// group matching its name prefix. Pieces are collected into an array before
// moving, because append() removes a node from its current container and shifts
// the remaining indices, which would corrupt an in-place traversal.
export async function organizePieces(scene: Scene, config: SceneConfig): Promise<PieceGroups> {
  let groups: PieceGroups = new PieceGroups();
  try {
    let wrapper: Node | null = findSceneWrapper(scene);
    if (!wrapper) {
      return groups;
    }

    let factory: SceneResourceFactory = scene.getResourceFactory();
    let whiteGroup: Node = await factory.createNode({ name: config.whiteName });
    let blackGroup: Node = await factory.createNode({ name: config.blackName });
    wrapper.children.append(whiteGroup);
    wrapper.children.append(blackGroup);

    let pieces: Node[] = [];
    let wrapperChildren: Container<Node> = wrapper.children;
    let count: number = wrapperChildren.count();
    for (let i = 0; i < count; i++) {
      let child: Node | null = wrapperChildren.get(i);
      if (child) {
        pieces.push(child);
      }
    }

    for (let piece of pieces) {
      if (piece.name.startsWith(config.whitePrefix)) {
        whiteGroup.children.append(piece);
      } else if (piece.name.startsWith(config.blackPrefix)) {
        blackGroup.children.append(piece);
      }
    }

    groups.white = whiteGroup;
    groups.black = blackGroup;
  } catch (err) {
    console.error('organizePieces failed:', err instanceof Error ? err.message : String(err));
  }
  return groups;
}

// ---- Vector and quaternion math for orienting the camera and light ----
function sub(l: Vec3, r: Vec3): Vec3 {
  return { x: l.x - r.x, y: l.y - r.y, z: l.z - r.z };
}
function dot(l: Vec3, r: Vec3): number {
  return l.x * r.x + l.y * r.y + l.z * r.z;
}
function normalize(l: Vec3): Vec3 {
  let d: number = Math.sqrt(dot(l, l));
  return { x: l.x / d, y: l.y / d, z: l.z / d };
}
function cross(l: Vec3, r: Vec3): Vec3 {
  return { x: l.y * r.z - l.z * r.y, y: l.z * r.x - l.x * r.z, z: l.x * r.y - l.y * r.x };
}
function scaleQuat(l: Quaternion, d: number): Quaternion {
  return { x: l.x * d, y: l.y * d, z: l.z * d, w: l.w * d };
}

// Positions a node at `eye` and rotates it to face `center`, with `up` as the
// up axis. Used to aim both the camera and the directional light at the board.
function lookAt(node: Node, eye: Vec3, center: Vec3, up: Vec3): void {
  let t: number = 0;
  let q: Quaternion = { x: 0, y: 0, z: 0, w: 0 };
  let f: Vec3 = normalize(sub(center, eye));
  let m0: Vec3 = normalize(cross(f, up));
  let m1: Vec3 = cross(m0, f);
  let m2: Vec3 = { x: -f.x, y: -f.y, z: -f.z };
  if (m2.z < 0) {
    if (m0.x > m1.y) {
      t = 1.0 + m0.x - m1.y - m2.z;
      q = { x: t, y: m0.y + m1.x, z: m2.x + m0.z, w: m1.z - m2.y };
    } else {
      t = 1.0 - m0.x + m1.y - m2.z;
      q = { x: m0.y + m1.x, y: t, z: m1.z + m2.y, w: m2.x - m0.z };
    }
  } else {
    if (m0.x < -m1.y) {
      t = 1.0 - m0.x - m1.y + m2.z;
      q = { x: m2.x + m0.z, y: m1.z + m2.y, z: t, w: m0.y - m1.x };
    } else {
      t = 1.0 + m0.x + m1.y + m2.z;
      q = { x: m1.z - m2.y, y: m2.x - m0.z, z: m0.y - m1.x, w: t };
    }
  }
  node.position = eye;
  node.rotation = scaleQuat(q, 0.5 / Math.sqrt(t));
}

// Creates a directional light (the asset ships without one) and a camera using
// the lightweight forward pipeline suited to wearable GPUs, then aims both at
// the board center from a corner viewpoint.
export async function setupLightAndCamera(scene: Scene, config: SceneConfig): Promise<void> {
  try {
    let factory: SceneResourceFactory = scene.getResourceFactory();

    let light: Light = await factory.createLight({ name: config.lightName }, LightType.DIRECTIONAL);
    light.color = config.lightColor;
    light.intensity = 3.0;
    light.enabled = true;
    lookAt(light, { x: 2, y: 5, z: 2 }, { x: 0, y: 0, z: 0 }, { x: 0, y: 1, z: 0 });

    let camOptions: CameraParameters = { renderingPipeline: RenderingPipelineType.FORWARD_LIGHTWEIGHT };
    let camera: Camera = await factory.createCamera({ name: config.cameraName }, camOptions);
    camera.fov = 1.0;
    camera.nearPlane = 0.1;
    camera.farPlane = 100;
    camera.enabled = true;
    lookAt(camera, { x: 5, y: 5, z: 5 }, { x: 0, y: 0, z: 0 }, { x: 0, y: 1, z: 0 });
  } catch (err) {
    console.error('setupLightAndCamera failed:', err instanceof Error ? err.message : String(err));
  }
}

// Records the mesh of each geometry node and the material of each sub-mesh,
// de-duplicated by name.
function collectResources(node: Node, inv: ResourceInventory): void {
  if (node.nodeType === NodeType.GEOMETRY) {
    let mesh: Mesh = (node as Geometry).mesh;
    if (mesh) {
      inv.addUnique(inv.meshes, (mesh as SceneResource).name);
      let subs = mesh.subMeshes;
      if (subs) {
        for (let s of subs) {
          if (s.material) {
            inv.addUnique(inv.materials, (s.material as SceneResource).name);
          }
        }
      }
    }
  }
  let children: Container<Node> = node.children;
  let count: number = children.count();
  for (let i = 0; i < count; i++) {
    let child: Node | null = children.get(i);
    if (child) {
      collectResources(child, inv);
    }
  }
}

// Builds an inventory of the scene's unique meshes and materials. On a wearable,
// GPU-side resources are not garbage-collected, so this also demonstrates the
// explicit destroy() lifecycle on a throwaway resource.
export async function buildResourceInventory(scene: Scene): Promise<ResourceInventory> {
  let inv: ResourceInventory = new ResourceInventory();
  try {
    if (!scene.root) {
      return inv;
    }
    collectResources(scene.root, inv);

    let factory: SceneResourceFactory = scene.getResourceFactory();
    let temp: Material = await factory.createMaterial({ name: 'tempMaterial' }, MaterialType.SHADER);
    (temp as SceneResource).destroy();
  } catch (err) {
    console.error('buildResourceInventory failed:', err instanceof Error ? err.message : String(err));
  }
  return inv;
}