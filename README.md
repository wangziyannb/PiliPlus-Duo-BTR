# PiliPlus Duo + BTR

这是为 iPhone Duo 适配的哔哩哔哩第三方客户端。你可以刷推荐和动态、看视频和直播、发弹幕。这个版本把 ShionjiArt 的折叠屏布局和 lemonteaau 的「B 站线程撕裂者」放进了同一个 App，合上手机单手刷视频，展开后继续看，海外点播也可以用多线程加载。

## 在 iPhone Duo 上看视频

- **随开合切换布局。** 合上时，导航和返回按钮可以放进竖向状态栏；展开后，动态流切换为双列，视频页用更宽的区域显示相关内容。开合或旋转时会保留当前页面。
- **轻点画面看时间。** 非全屏播放时，如果系统状态栏已隐藏，轻点画面就能看到当前时间。时间随播放控件一起收起。可在「设置 → 播放器设置 → 非全屏轻触显示」中选择同时显示电量或关闭时钟。
- **HDR 和杜比视界。** 默认使用 iOS 系统播放器显示 HDR 和杜比视界，支持画中画和 AirPlay。普通点播默认使用内置 mpv 播放器。

## B 站线程撕裂者

内置播放器可以把点播视频拆成多个片段，同时从可用的 B 站 CDN 节点下载，改善海外或高延迟网络下的缓冲。在「设置 → 音视频设置 → 线程撕裂者」中，可以选择节点、调整并发数，也可以让 App 自动调整。普通视频和符合条件的番剧都支持加速。

想确认某个视频有没有用上加速，可以打开「播放信息」。mpv 会显示已完成的 Range 请求数和峰值并发；使用系统播放器看 HDR 或杜比视界时，视频走直连。

## 安装

**通过 SideStore 订阅更新**　在 iPhone 上打开安装页，点「添加到 SideStore」，然后选择 **PiliPlus Duo + BTR** 安装。也可以在 Sources（来源）中粘贴下方地址。[打开安装页](https://wangziyannb.github.io/PiliPlus-Duo-BTR/)

```text
https://wangziyannb.github.io/PiliPlus-Duo-BTR/altstore.json
```

**手动安装 IPA**　在 iPhone 上下载最新版本的 `.ipa` 到「文件」，打开 SideStore，在 My Apps 点右上角的 `+`，选择刚下载的文件。已经安装 lemonteaau 版的用户可以用同一 Apple ID 覆盖安装，沿用原有设置。[下载最新 IPA](https://github.com/wangziyannb/PiliPlus-Duo-BTR/releases/latest)

## 项目来源

本项目基于 PiliPlus，保留两条分支的贡献。PiliPlus 采用 GPL-3.0，线程撕裂者下载核心沿用 MIT 许可。[PiliPlus 原版](https://github.com/bggRGjQaUbCoE/PiliPlus) · [ShionjiArt 的 Duo 适配](https://github.com/ShionjiArt/PiliPlus) · [lemonteaau 的 BTR 集成](https://github.com/lemonteaau/PiliPlus) · [BTR 许可](docs/licenses/bilibili-thread-ripper.txt)
