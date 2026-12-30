import AuthenticationServices
import Flutter
import UIKit
import XCTest
@testable import Runner

@available(iOS 26.0, *)
final class RunnerTests: XCTestCase {
  @MainActor
  func testColdConnectionForwardsOnlyCredentialActivitiesWithValidTokens() async {
    let token = UUID()
    let imported = expectation(description: "Cold activity reaches importer")
    var importedTokens: [UUID] = []
    let handoff = CredentialExchangeHandoff { token in
      importedTokens.append(token)
      imported.fulfill()
      return "{\"fixture\":\"cold\"}"
    }
    let sceneDelegate = TestSceneDelegate(handoff: handoff)
    let unrelated = NSUserActivity(activityType: NSUserActivityTypeBrowsingWeb)
    unrelated.userInfo = [ASCredentialImportToken: UUID()]
    let malformed = NSUserActivity(activityType: ASCredentialExchangeActivity)
    malformed.userInfo = [ASCredentialImportToken: "not a UUID"]

    sceneDelegate.forwardConnectionActivities([unrelated, malformed, activity(token)])

    await fulfillment(of: [imported], timeout: 2)
    let messenger = TestMessenger()
    handoff.connect(to: messenger)
    XCTAssertEqual(importedTokens, [token])
    XCTAssertEqual(messenger.getPending(), ["{\"fixture\":\"cold\"}"])
  }

  @MainActor
  func testWarmContinuationPushesToReadyDart() async throws {
    let token = UUID()
    let handoff = CredentialExchangeHandoff { receivedToken in
      XCTAssertEqual(receivedToken, token)
      return "{\"fixture\":\"warm\"}"
    }
    let messenger = TestMessenger()
    handoff.connect(to: messenger)
    XCTAssertEqual(messenger.getPending(), [])
    let pushed = expectation(description: "Warm result reaches Dart")
    messenger.onImport = { pushed.fulfill() }
    let sceneDelegate = TestSceneDelegate(handoff: handoff)
    let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first)

    sceneDelegate.scene(scene, continue: activity(token))

    await fulfillment(of: [pushed], timeout: 2)
    XCTAssertEqual(messenger.pushedPayloads, ["{\"fixture\":\"warm\"}"])
    XCTAssertEqual(messenger.getPending(), [])
  }

  @MainActor
  func testColdAndWarmDeliveryOfSameTokenImportsOnce() async throws {
    let token = UUID()
    let imported = expectation(description: "First import completes")
    var importCount = 0
    let handoff = CredentialExchangeHandoff { _ in
      importCount += 1
      if importCount == 1 { imported.fulfill() }
      return "{\"fixture\":\"once\"}"
    }
    let sceneDelegate = TestSceneDelegate(handoff: handoff)
    let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first)

    sceneDelegate.forwardConnectionActivities([activity(token)])
    sceneDelegate.scene(scene, continue: activity(token))

    await fulfillment(of: [imported], timeout: 2)
    let messenger = TestMessenger()
    handoff.connect(to: messenger)
    XCTAssertEqual(messenger.getPending(), ["{\"fixture\":\"once\"}"])
    XCTAssertEqual(messenger.getPending(), [])
    XCTAssertEqual(importCount, 1)
    XCTAssertTrue(messenger.pushedPayloads.isEmpty)
  }

  @MainActor
  func testResultsBeforeDartReadinessAreOnlyReturnedByGetPending() async {
    let firstToken = UUID()
    let secondToken = UUID()
    let firstResult = expectation(description: "Import completes before channel registration")
    let secondResult = expectation(description: "Import completes before Dart handshake")
    let handoff = CredentialExchangeHandoff { token in
      if token == firstToken {
        firstResult.fulfill()
        return "{\"fixture\":1}"
      }
      XCTAssertEqual(token, secondToken)
      secondResult.fulfill()
      return "{\"fixture\":2}"
    }
    let sceneDelegate = TestSceneDelegate(handoff: handoff)
    sceneDelegate.forwardConnectionActivities([activity(firstToken)])
    await fulfillment(of: [firstResult], timeout: 2)

    let messenger = TestMessenger()
    handoff.connect(to: messenger)
    sceneDelegate.forwardConnectionActivities([activity(secondToken)])
    await fulfillment(of: [secondResult], timeout: 2)

    XCTAssertTrue(messenger.pushedPayloads.isEmpty)
    XCTAssertEqual(messenger.getPending(), ["{\"fixture\":1}", "{\"fixture\":2}"])
    XCTAssertEqual(messenger.getPending(), [])
    XCTAssertTrue(messenger.pushedPayloads.isEmpty)
  }

  func testInfoPlistDeclaresCredentialExchangeActivity() {
    let activityTypes = Bundle.main.object(
      forInfoDictionaryKey: "NSUserActivityTypes"
    ) as? [String]
    XCTAssertTrue(activityTypes?.contains(ASCredentialExchangeActivity) == true)
  }

  private func activity(_ token: UUID) -> NSUserActivity {
    let activity = NSUserActivity(activityType: ASCredentialExchangeActivity)
    activity.userInfo = [ASCredentialImportToken: token]
    return activity
  }
}

private final class TestSceneDelegate: SceneDelegate {
  private let handoff: CredentialExchangeHandoff

  init(handoff: CredentialExchangeHandoff) {
    self.handoff = handoff
    super.init()
  }

  override var credentialExchangeHandoff: CredentialExchangeHandoff? { handoff }
}

private final class TestMessenger: NSObject, FlutterBinaryMessenger {
  private let channelName = "lumenpass/credential_exchange"
  private let codec = FlutterStandardMethodCodec.sharedInstance()
  private var handler: FlutterBinaryMessageHandler?
  private(set) var pushedPayloads: [String] = []
  var onImport: (() -> Void)?

  func getPending() -> [String]? {
    var result: [String]?
    let message = codec.encode(FlutterMethodCall(methodName: "getPending", arguments: nil))
    handler?(message) { reply in
      if let reply {
        result = self.codec.decodeEnvelope(reply) as? [String]
      }
    }
    return result
  }

  func send(onChannel channel: String, message: Data?) {
    XCTAssertEqual(channel, channelName)
    guard let message else { return XCTFail("Missing Flutter method call") }
    let call = codec.decodeMethodCall(message)
    XCTAssertEqual(call.method, "onImport")
    guard let payload = call.arguments as? String else { return XCTFail("Missing payload") }
    pushedPayloads.append(payload)
    onImport?()
  }

  func send(onChannel channel: String, message: Data?, binaryReply: FlutterBinaryReply?) {
    send(onChannel: channel, message: message)
    binaryReply?(nil)
  }

  func setMessageHandlerOnChannel(
    _ channel: String,
    binaryMessageHandler handler: FlutterBinaryMessageHandler?
  ) -> FlutterBinaryMessengerConnection {
    XCTAssertEqual(channel, channelName)
    self.handler = handler
    return 1
  }

  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {
    handler = nil
  }
}
