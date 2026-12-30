import Flutter
import UIKit

// UI lifecycle moved here from AppDelegate as part of the UIScene migration.
// UIKit no longer delivers application:didBecomeActive / willResignActive to
// the AppDelegate once the app declares a scene manifest, so the App Switcher
// privacy cover lives on the scene callbacks instead.
class SceneDelegate: FlutterSceneDelegate {
  private var privacyBlurView: UIVisualEffectView?

  var credentialExchangeHandoff: CredentialExchangeHandoff? {
    (UIApplication.shared.delegate as? AppDelegate)?.credentialExchangeHandoff
  }

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    forwardConnectionActivities(connectionOptions.userActivities)
  }

  func forwardConnectionActivities(_ activities: Set<NSUserActivity>) {
    guard let handoff = credentialExchangeHandoff else { return }
    for activity in activities {
      handoff.handle(activity)
    }
  }

  override func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    if credentialExchangeHandoff?.handle(userActivity) != true {
      super.scene(scene, continue: userActivity)
    }
  }

  override func sceneWillEnterForeground(_ scene: UIScene) {
    super.sceneWillEnterForeground(scene)
    hidePrivacyBlur()
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    hidePrivacyBlur()
  }

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    showPrivacyBlur()
  }

  // MARK: - App Switcher Privacy Cover
  //
  // iOS snapshots the app window during scene deactivation to use as the
  // App Switcher / Recents thumbnail. Installing a blur overlay at that
  // moment ensures the captured snapshot does not expose vault contents.

  private func showPrivacyBlur() {
    guard privacyBlurView == nil, let window = window else { return }
    let effect = UIBlurEffect(style: .systemMaterial)
    let blurView = UIVisualEffectView(effect: effect)
    blurView.frame = window.bounds
    blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    blurView.tag = 0x10BEBEEF
    window.addSubview(blurView)
    window.bringSubviewToFront(blurView)
    privacyBlurView = blurView
  }

  private func hidePrivacyBlur() {
    privacyBlurView?.removeFromSuperview()
    privacyBlurView = nil
  }
}
