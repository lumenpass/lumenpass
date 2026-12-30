import AuthenticationServices
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  let credentialExchangeHandoff = CredentialExchangeHandoff { token in
    guard #available(iOS 26.0, *) else { return nil }
    let data = try await ASCredentialImportManager().importCredentials(token: token)
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    return String(decoding: try encoder.encode(data), as: UTF8.self)
  }

  // Called once the implicit FlutterEngine (created by the storyboard
  // FlutterViewController) is initialized. With the UIScene lifecycle the
  // engine is created after application launch events, so plugins and
  // application-level channels must be registered here rather than in
  // application:didFinishLaunchingWithOptions:.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AutoFillBridgePlugin") {
      AutoFillBridgePlugin.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NativeBannerPlugin") {
      NativeBannerPlugin.register(with: registrar)
    }

    let runtimeInfoChannel = FlutterMethodChannel(
      name: "app.runtime.info",
      binaryMessenger: messenger
    )
    runtimeInfoChannel.setMethodCallHandler { call, result in
      guard call.method == "getInfo" else {
        result(FlutterMethodNotImplemented)
        return
      }

      result([
        "bundleIdentifier": Bundle.main.bundleIdentifier ?? "",
        "version": Bundle.main.object(
          forInfoDictionaryKey: "CFBundleShortVersionString"
        ) as? String ?? "",
        "buildNumber": Bundle.main.object(
          forInfoDictionaryKey: "CFBundleVersion"
        ) as? String ?? "",
      ])
    }

    credentialExchangeHandoff.connect(to: messenger)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if url.scheme == "lumenpass", url.host == "autofill" {
      // Extension may have set this before calling UIApplication.open; keep it
      // latched so Flutter can react on the next resume even if the URL was
      // already consumed by the system.
      LumenPassSharedStore.markPendingAutofillUnlock()
    }
    return super.application(app, open: url, options: options)
  }
}

/// Shared across scenes so a token is claimed only once per app process.
@MainActor
final class CredentialExchangeHandoff {
  typealias Importer = @MainActor (UUID) async throws -> String?

  private let importer: Importer
  private var claimedTokens: Set<UUID> = []
  private var pendingPayloads: [String] = []
  private var channel: FlutterMethodChannel?
  private var dartReady = false

  init(importer: @escaping Importer) {
    self.importer = importer
  }

  func connect(to messenger: FlutterBinaryMessenger) {
    channel?.setMethodCallHandler(nil)
    dartReady = false
    let channel = FlutterMethodChannel(
      name: "lumenpass/credential_exchange",
      binaryMessenger: messenger
    )
    self.channel = channel

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "getPending", let self else {
        result(FlutterMethodNotImplemented)
        return
      }

      // Dart registers its handler before calling getPending. Drain the
      // backlog here; subsequent completions go through onImport instead.
      let pending = self.pendingPayloads
      self.pendingPayloads.removeAll()
      self.dartReady = true
      result(pending)
    }
  }

  /// Returns whether this activity belongs to Credential Exchange.
  @discardableResult
  func handle(_ activity: NSUserActivity) -> Bool {
    guard #available(iOS 26.0, *), activity.activityType == ASCredentialExchangeActivity else {
      return false
    }
    guard let token = activity.userInfo?[ASCredentialImportToken] as? UUID,
          claimedTokens.insert(token).inserted else {
      return true
    }

    Task {
      do {
        guard let payload = try await importer(token) else { return }
        if dartReady, let channel {
          channel.invokeMethod("onImport", arguments: payload)
        } else {
          pendingPayloads.append(payload)
        }
      } catch {
        let nsError = error as NSError
        debugPrint("[CXP] Credential import failed: \(nsError.domain) (\(nsError.code))")
      }
    }
    return true
  }
}
