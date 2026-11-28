import UIKit
import UniformTypeIdentifiers

/// 分享扩展：在任何 App 里对文字/链接点「分享」→「保存到复制历史」，
/// 内容写入与主 App 共用的 App Group 存储。
final class ShareViewController: UIViewController {
    private let label = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        label.text = "正在保存…"
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
        Task { await collectAndSave() }
    }

    private func collectAndSave() async {
        var texts: [String] = []
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        for item in items {
            if let s = item.attributedContentText?.string,
               !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                texts.append(s)
            }
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let s = await loadText(provider, UTType.plainText.identifier) {
                    texts.append(s)
                } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                          let s = await loadText(provider, UTType.url.identifier) {
                    texts.append(s)
                }
            }
        }
        var saved = 0
        for t in texts where HistoryStore.shared.add(text: t) {
            saved += 1
        }
        label.text = saved > 0 ? "已保存 \(saved) 条到复制历史 ✓" : "没有可保存的文字"
        try? await Task.sleep(nanoseconds: 700_000_000)
        extensionContext?.completeRequest(returningItems: nil)
    }

    private func loadText(_ provider: NSItemProvider, _ typeID: String) async -> String? {
        await withCheckedContinuation { cont in
            provider.loadItem(forTypeIdentifier: typeID, options: nil) { obj, _ in
                switch obj {
                case let s as String:
                    cont.resume(returning: s)
                case let u as URL:
                    cont.resume(returning: u.absoluteString)
                case let d as Data:
                    cont.resume(returning: String(data: d, encoding: .utf8))
                default:
                    cont.resume(returning: nil)
                }
            }
        }
    }
}
