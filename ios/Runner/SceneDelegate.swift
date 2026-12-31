import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    for context in connectionOptions.urlContexts {
      ShareTextBridge.shared.handle(url: context.url)
    }
    ShareTextBridge.shared.pollAppGroup()
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    for context in URLContexts {
      ShareTextBridge.shared.handle(url: context.url)
    }
    super.scene(scene, openURLContexts: URLContexts)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    ShareTextBridge.shared.pollAppGroup()
    super.sceneDidBecomeActive(scene)
  }
}
