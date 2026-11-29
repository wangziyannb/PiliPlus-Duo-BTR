# PiliPlus Duo + BTR

面向 iPhone Duo 的 PiliPlus 集成版，合并 [ShionjiArt 的 Duo 布局和播放器](https://github.com/ShionjiArt/PiliPlus) 与 [lemonteaau 的 BTR 多线程点播](https://github.com/lemonteaau/PiliPlus)。PiliPlus 沿用 GPL-3.0。BTR 的 MIT 声明见 [下载层许可](docs/licenses/bilibili-thread-ripper.txt)。

## SideStore 安装和备份

首次覆盖前，可在旧版的「关于 → 导入/导出设置」导出 JSON。「导入/导出所有数据」可额外导出账号等信息，请将个人备份保存在仓库之外。保留旧 App，在 SideStore 的 My Apps 点加号选择未签名 IPA，沿用原 Apple ID 和 Bundle ID。应用原始标识为 `com.lemontea.piliplus`。如有需要，在新版「关于 → 导入/导出设置」导入个人 JSON 并重启。

在普通在线视频的「播放信息」里检查 mpv 的下载路径、完成的 Range 请求数和峰值并发。系统 AVPlayer 的 HDR、杜比视界、本地文件和直播另走自己的播放路径。

## 同步和发布

1. 在自己的 GitHub 仓库推送完整的 `release` 分支历史，设为默认分支。启用 Actions，将 Pages 的构建来源设为 GitHub Actions。
2. 在 Actions 权限中允许创建拉取请求。为定时同步配置 `SYNC_TOKEN` 时，使用仅限本仓库、有 Contents、Pull requests 和 Workflows 写权限的令牌，可推送包含工作流更新的上游提交并正常触发 PR 检查。未配置时使用仓库的内置 token，部分工作流变更可能需手工推送。
3. **Sync upstream releases** 每日检查两个上游的最新正式版本，也能手动运行。每个新来源创建独立 PR。用 **Create a merge commit** 合入并保留双亲历史。若 GitHub 显示冲突，在对应的 sync 分支合入 release，处理冲突后推送，重新通过 Check。
4. **iOS Release** 手动运行默认只生成测试 IPA artifact。在真机验收后，将仓库 Actions 变量 `AUTO_RELEASE` 设为 `true`。release 分支的 push 通过 Check、新版有 App 改动后，工作流构建未签名 IPA，在 Releases 发布 IPA 与 SHA-256，更新 Pages 的 `altstore.json`。正式包的更新地址从 `GITHUB_REPOSITORY` 注入。本地测试包由 SideStore 手动更新。
5. 添加源地址 `https://<账号>.github.io/<仓库名>/altstore.json`。GitHub Release 记录纳入的两个上游 tag 和 commit。

构建使用 pubspec 指定的 Flutter、上游 iOS 补丁和 Xcode 27.2。构建号取自完整 Git 历史的提交计数。
