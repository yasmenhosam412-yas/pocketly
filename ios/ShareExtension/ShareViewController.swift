import UIKit
import UniformTypeIdentifiers

/// Receives a shared SMS / bank message and opens Pockio to import it.
final class ShareViewController: UIViewController {
  private let appGroupId = "group.com.yasmen.pocketly"
  private let pendingKey = "pending_share_text"

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    extractSharedText { [weak self] text in
      self?.finish(with: text)
    }
  }

  private func extractSharedText(completion: @escaping (String?) -> Void) {
    guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
      completion(nil)
      return
    }

    let providers = items.flatMap { $0.attachments ?? [] }
    loadText(from: providers, index: 0, collected: [], completion: completion)
  }

  private func loadText(
    from providers: [NSItemProvider],
    index: Int,
    collected: [String],
    completion: @escaping (String?) -> Void
  ) {
    if index >= providers.count {
      let joined = collected
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
        .joined(separator: "\n\n")
      completion(joined.isEmpty ? nil : joined)
      return
    }

    let provider = providers[index]
    let typeIds = [
      UTType.plainText.identifier,
      UTType.utf8PlainText.identifier,
      UTType.text.identifier,
      UTType.url.identifier,
    ]

    guard let typeId = typeIds.first(where: { provider.hasItemConformingToTypeIdentifier($0) })
    else {
      loadText(from: providers, index: index + 1, collected: collected, completion: completion)
      return
    }

    provider.loadItem(forTypeIdentifier: typeId, options: nil) { [weak self] item, _ in
      var next = collected
      if let text = self?.string(from: item), !text.isEmpty {
        next.append(text)
      }
      DispatchQueue.main.async {
        self?.loadText(
          from: providers,
          index: index + 1,
          collected: next,
          completion: completion
        )
      }
    }
  }

  private func string(from item: NSSecureCoding?) -> String? {
    if let text = item as? String {
      return text
    }
    if let text = item as? NSAttributedString {
      return text.string
    }
    if let url = item as? URL {
      return url.absoluteString
    }
    if let data = item as? Data {
      return String(data: data, encoding: .utf8)
    }
    return nil
  }

  private func finish(with text: String?) {
    if let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      let defaults = UserDefaults(suiteName: appGroupId)
      defaults?.set(text, forKey: pendingKey)
      defaults?.synchronize()
      openHostApp()
    }
    extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
  }

  private func openHostApp() {
    guard let url = URL(string: "com.yasmen.pocketly://sms-import") else { return }
    extensionContext?.open(url, completionHandler: nil)
  }
}
