import UIKit

/// 剪贴板抓取：iOS 不允许后台监听剪贴板，只能在 App 回到前台时检查一次。
/// 用 changeCount 判断有没有新内容，没变化就不读，避免无谓触发系统的粘贴提示横幅。
/// 密码管理器标记为保密/临时的内容（1Password 等会打标）不记录。
@MainActor
final class ClipboardMonitor: ObservableObject {
    private let countKey = "lastPasteboardChangeCount"
    private let baselineKey = "pasteboardBaselineSet"

    func checkNow() {
        let pb = UIPasteboard.general
        let defaults = UserDefaults.standard
        let current = pb.changeCount
        if !defaults.bool(forKey: baselineKey) {
            defaults.set(current, forKey: countKey)
            defaults.set(true, forKey: baselineKey)
            return
        }
        guard current != defaults.integer(forKey: countKey) else { return }
        defaults.set(current, forKey: countKey)
        guard pb.hasStrings else { return }
        let types = Set(pb.types)
        if types.contains("org.nspasteboard.ConcealedType")
            || types.contains("org.nspasteboard.TransientType") {
            return
        }
        guard let s = pb.string else { return }
        HistoryStore.shared.add(text: s)
    }

    /// App 自己把历史内容写回剪贴板后调用：把基线对齐，避免下次打开时把自己刚复制的当新记录。
    func noteSelfCopy() {
        UserDefaults.standard.set(UIPasteboard.general.changeCount, forKey: countKey)
        UserDefaults.standard.set(true, forKey: baselineKey)
    }
}
