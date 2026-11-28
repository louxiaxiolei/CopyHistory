import SwiftUI
import UIKit

struct ContentView: View {
    @ObservedObject private var store = HistoryStore.shared
    @StateObject private var monitor = ClipboardMonitor()
    @Environment(\.scenePhase) private var scenePhase
    @State private var query = ""
    @State private var copiedID: UUID?
    @State private var showClearConfirm = false

    private var pinnedItems: [ClipItem] { filtered.filter { $0.pinned } }
    private var normalItems: [ClipItem] { filtered.filter { !$0.pinned } }
    private var filtered: [ClipItem] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.items }
        return store.items.filter { $0.text.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.items.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("复制历史")
            .searchable(text: $query, prompt: "搜索历史")
            .toolbar {
                if !store.items.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Menu {
                            Button("清空未置顶", role: .destructive) { showClearConfirm = true }
                            Button("全部清空", role: .destructive) { store.clearAll(keepPinned: false) }
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            .confirmationDialog("清空未置顶的记录？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空", role: .destructive) { store.clearAll(keepPinned: true) }
                Button("取消", role: .cancel) {}
            }
        }
        .task { monitor.checkNow() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { monitor.checkNow() }
        }
    }

    private var list: some View {
        List {
            if !pinnedItems.isEmpty {
                Section("置顶") {
                    ForEach(pinnedItems) { item in row(item) }
                }
            }
            Section(pinnedItems.isEmpty ? "全部记录" : "历史记录") {
                if normalItems.isEmpty {
                    Text("没有更多记录").foregroundColor(.secondary)
                }
                ForEach(normalItems) { item in row(item) }
            }
            Section {
                Text("共 \(store.items.count) 条（上限 500 条，未置顶的超出自动清旧）。密码管理器标记的保密内容不会被记录。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func row(_ item: ClipItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.text)
                .lineLimit(3)
                .font(.body)
            HStack(spacing: 8) {
                if copiedID == item.id {
                    Label("已复制", systemImage: "checkmark")
                        .foregroundColor(.green)
                } else {
                    Text(item.createdAt, format: .relative(presentation: .named))
                }
                Text("\(item.text.count) 字")
                Spacer()
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture { copyBack(item) }
        .swipeActions(edge: .leading) {
            Button { store.togglePin(item) } label: {
                Label(item.pinned ? "取消置顶" : "置顶", systemImage: item.pinned ? "pin.slash" : "pin")
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) { store.delete(item) } label: {
                Label("删除", systemImage: "trash")
            }
        }
        .contextMenu {
            Button { copyBack(item) } label: { Label("复制", systemImage: "doc.on.doc") }
            Button { store.togglePin(item) } label: {
                Label(item.pinned ? "取消置顶" : "置顶", systemImage: item.pinned ? "pin.slash" : "pin")
            }
            Button(role: .destructive) { store.delete(item) } label: { Label("删除", systemImage: "trash") }
        }
    }

    private func copyBack(_ item: ClipItem) {
        UIPasteboard.general.string = item.text
        monitor.noteSelfCopy()
        withAnimation { copiedID = item.id }
        Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            if copiedID == item.id { copiedID = nil }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 44))
                .foregroundColor(.accentColor)
            Text("还没有记录")
                .font(.title3.weight(.semibold))
            Text("iOS 不允许任何 App 在后台偷听剪贴板，所以记录靠这三种方式：")
                .foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: 10) {
                Label("复制文字后，打开本 App 一下，自动记下最新一条", systemImage: "1.circle.fill")
                Label("在任何 App 里选中文字点「分享」→「保存到复制历史」", systemImage: "2.circle.fill")
                Label("把「保存剪贴板」快捷指令绑到背面轻点或操作按钮，一点就存", systemImage: "3.circle.fill")
            }
            .font(.subheadline)
            Text("现在就可以试试：去别处复制一段文字，再切回这里。")
                .font(.footnote)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
