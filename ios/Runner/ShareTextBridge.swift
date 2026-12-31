import Flutter
import UIKit

/// Reads SMS text shared into Pockio (Share Extension, Shortcuts URL) and
/// forwards it to Flutter on the same channels Android already uses.
final class ShareTextBridge: NSObject, FlutterStreamHandler {
  static let shared = ShareTextBridge()

  static let appGroupId = "group.com.yasmen.pocketly"
  static let pendingKey = "pending_share_text"
  static let methodChannelName = "imrpo/share_text"
  static let eventChannelName = "imrpo/share_text_events"
  static let urlScheme = "com.yasmen.pocketly"

  private var eventSink: FlutterEventSink?
  private var pendingShareText: String?

  static func register(messenger: FlutterBinaryMessenger) {
    let instance = ShareTextBridge.shared
    FlutterMethodChannel(name: methodChannelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        instance.handle(call, result: result)
      }
    FlutterEventChannel(name: eventChannelName, binaryMessenger: messenger)
      .setStreamHandler(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getInitialShareText":
      let text = consumePendingText()
      result(text)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    eventSink = events
    if let text = pendingShareText, !text.isEmpty {
      events(text)
      pendingShareText = nil
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  @discardableResult
  func handle(url: URL) -> Bool {
    guard url.scheme == Self.urlScheme else { return false }
    let host = url.host ?? ""
    let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    let isImport = host == "sms-import" || path == "sms-import" || host.isEmpty
    guard isImport else { return false }

    if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
      let text = components.queryItems?.first(where: { $0.name == "text" })?.value,
      !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    {
      deliver(text)
      return true
    }

    if let stored = readAppGroupText() {
      deliver(stored)
    }
    return true
  }

  func pollAppGroup() {
    if let stored = readAppGroupText() {
      deliver(stored)
    }
  }

  private func consumePendingText() -> String? {
    if let pending = pendingShareText, !pending.isEmpty {
      pendingShareText = nil
      clearAppGroupText()
      return pending
    }
    let stored = readAppGroupText()
    clearAppGroupText()
    return stored
  }

  private func deliver(_ raw: String) {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return }
    pendingShareText = text
    eventSink?(text)
  }

  private func readAppGroupText() -> String? {
    let defaults = UserDefaults(suiteName: Self.appGroupId)
    let text = defaults?.string(forKey: Self.pendingKey)?
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard let text, !text.isEmpty else { return nil }
    return text
  }

  private func clearAppGroupText() {
    let defaults = UserDefaults(suiteName: Self.appGroupId)
    defaults?.removeObject(forKey: Self.pendingKey)
    defaults?.synchronize()
  }
}
