# 复制历史 CopyHistory

iOS 剪贴板文字历史工具。iOS 不允许后台监听剪贴板，所以通过三条路径收集：

1. **打开 App 自动抓取**：每次回到前台时用 changeCount 检查剪贴板有没有新文字，有就记下（密码管理器标记的保密/临时内容跳过）。
2. **分享扩展**：任何 App 里分享文字/链接 →「保存到复制历史」。
3. **快捷指令动作**：「保存剪贴板」App Intent，可绑背面轻点/操作按钮。

功能：搜索、点按复制回去、置顶、左滑置顶/右滑删除、清空（可保留置顶）、最多存 500 条未置顶记录。

- Bundle ID：com.lord.copyhistory（分享扩展 com.lord.copyhistory.share）
- App Group：group.com.lord.copyhistory（主 App 与扩展共用 history.json；拿不到容器时主 App 退回自身沙盒）
- iOS 16+，XcodeGen 工程，CI 产未签名 IPA，用户自行签名安装。
