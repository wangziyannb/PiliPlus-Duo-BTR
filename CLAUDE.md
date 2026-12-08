# 集成版维护说明

构建、同步和 SideStore 源由 [.github/workflows](.github/workflows) 中的工作流维护。集成主线为 `release`，两条上游历史都通过 merge commit 保留。在独立的 Flutter SDK 和 pub 缓存中应用 iOS 补丁。个人资料、签名和设备备份应保存在 Git 仓库之外。
