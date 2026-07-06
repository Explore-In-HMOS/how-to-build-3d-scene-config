import { Scene, Color } from '@kit.ArkGraphics3D';
import { PieceGroups, SceneConfig, argbToColor, primeSceneTree,
  organizePieces, setupLightAndCamera, buildResourceInventory } from '../scene/SceneSetup';

@Entry
@Component
struct Index {


  @State scene: Scene | null = null;
  // The two color groups, populated after the scene is organized.
  private groups: PieceGroups = new PieceGroups();
  // Visibility cycle: 0 = both shown, 1 = black hidden, 2 = white hidden.
  @State private visibilityState: number = 0;

  // Reads node names, prefixes, and the light color from the resource files.
  // Must be called inside the Scene.load callback: reading resources
  // synchronously before Scene.load prevents the scene tree from populating.
  private readConfig(): SceneConfig {
    let config: SceneConfig = new SceneConfig();
    try {
      let rm = this.getUIContext().getHostContext()!.resourceManager;
      config.whiteName = rm.getStringByNameSync('group_white_name');
      config.blackName = rm.getStringByNameSync('group_black_name');
      config.whitePrefix = rm.getStringByNameSync('piece_prefix_white');
      config.blackPrefix = rm.getStringByNameSync('piece_prefix_black');
      config.lightName = rm.getStringByNameSync('light_node_name');
      config.cameraName = rm.getStringByNameSync('camera_node_name');
      config.lightColor = argbToColor(rm.getColorByNameSync('scene_light_color'));
    } catch (err) {
      console.error('readConfig failed, using defaults:', err instanceof Error ? err.message : String(err));
    }
    return config;
  }

  aboutToAppear(): void {
    Scene.load($rawfile('ChessSet.glb'))
      .then(async (result: Scene) => {
        // Prime the lazily-populated scene tree before traversing it.
        primeSceneTree(result);

        // Read configuration after load (reading synchronously before
        // Scene.load interferes with the scene tree populating).
        let config: SceneConfig = this.readConfig();

        this.groups = await organizePieces(result, config);
        await setupLightAndCamera(result, config);
        await buildResourceInventory(result);
        this.scene = result;
      })
      .catch((error: Error) => {
        console.error('Scene load failed:', error.message);
      });


  }

  // Advances the visibility cycle and applies it to the two group nodes. Because
  // visibility is set on the group node, all 16 children toggle at once.
  private cycleVisibility(): void {
    this.visibilityState = (this.visibilityState + 1) % 3;
    if (this.groups.white) {
      this.groups.white.visible = this.visibilityState !== 2;
    }
    if (this.groups.black) {
      this.groups.black.visible = this.visibilityState !== 1;
    }
  }

  build() {
    Column() {
      if (this.scene) {
        Component3D({ scene: this.scene, modelType: ModelType.SURFACE } as SceneOptions)
          .renderWidth('100%')
          .renderHeight('100%')
      }
    }
    .height('100%')
    .width('100%')
    .onClick(() => {
      this.cycleVisibility();
    })
  }
}