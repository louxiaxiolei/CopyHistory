import Foundation
import Combine

/// 一条复制记录
struct ClipItem: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var text: String
    var createdAt: Date = Date()
    var pinned: Bool = false
}

/// 历史存储：App 与分享扩展共用一份（App Group 里的 history.json）。
/// 拿不到 App Group 容器时退回各自沙盒目录，保证主 App 永远可用。
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()
    static let appGroupID = "group.com.lord.copyhistory"
    private let cap = 500

    @Published private(set) var items: [ClipItem] = []

    init() { load() }

    private var directory: URL {
        if let g = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) {
            return g
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private var fileURL: URL { directory.appendingPathComponent("history.json") }

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else {
            items = []
            return
        }
        items = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: fileURL, options: [.atomic])
        }
    }

    private func resort() {
        items.sort { a, b in
            if a.pinned != b.pinned { return a.pinned }
            return a.createdAt > b.createdAt
        }
    }

    /// 新增一条：与最新一条相同则忽略；正文已在历史里则更新时间移到最前。
    /// 返回是否真的新增/更新了记录。
    @discardableResult
    func add(text raw: String) -> Bool {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return false }
        load()
        if let first = items.first(where: { !$0.pinned }) ?? items.first, first.text == t {
            return false
        }
        let existing = items.first(where: { $0.text == t })
        items.removeAll { $0.text == t }
        let item = ClipItem(text: t, pinned: existing?.pinned ?? false)
        items.insert(item, at: 0)
        resort()
        // 上限只裁剪未置顶的
        var normalCount = 0
        items = items.filter { item in
            if item.pinned { return true }
            normalCount += 1
            return normalCount <= cap
        }
        save()
        return true
    }

    func togglePin(_ item: ClipItem) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[i].pinned.toggle()
        resort()
        save()
    }

    func delete(_ item: ClipItem) {
        items.removeAll { $0.id == item.id }
        save()
    }

    func clearAll(keepPinned: Bool) {
        if keepPinned {
            items.removeAll { !$0.pinned }
        } else {
            items = []
        }
        save()
    }
}
