import AppIntents
import UIKit

/// 「保存剪贴板」动作：可在快捷指令里调用，绑定背面轻点/操作按钮后一点即存，
/// 是 iOS 上最接近「复制即记录」的办法（系统不允许后台监听剪贴板）。
struct SaveClipboardIntent: AppIntent {
    static var title: LocalizedStringResource = "保存剪贴板到复制历史"
    static var description = IntentDescription("把当前剪贴板里的文字存进「复制历史」。")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = await MainActor.run { UIPasteboard.general.string ?? "" }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .result(dialog: "剪贴板里没有文字")
        }
        let added = HistoryStore.shared.add(text: trimmed)
        if added {
            return .result(dialog: "已保存到复制历史")
        }
        return .result(dialog: "这条已经在历史里了")
    }
}

struct CopyHistoryShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SaveClipboardIntent(),
            phrases: ["用 \(.applicationName) 保存剪贴板", "保存剪贴板到 \(.applicationName)"],
            shortTitle: "保存剪贴板",
            systemImageName: "doc.on.clipboard"
        )
    }
}
