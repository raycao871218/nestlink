[English](README.md) | **简体中文**

# NestLink · 窝窝连

内置 ZeroTier，通过家中 NAS 的 mihomo 网关访问家庭内网和互联网。只占用一个 VPN，无需另开 ZeroTier 客户端。

- **Android 8.0+**：支持一键连接、扫码配置、Moon 节点与连接检测。
- **iPad 原型**：SwiftUI + Packet Tunnel，实际联网与部分真机交互仍待验收。见 [iPad 说明](ios/README.zh-CN.md)与[验证记录](ios/VALIDATION.md)。
- 支持英语、简体中文，详细诊断可在开发者模式查看。

<img src="docs/nestlink-zh.png" alt="NestLink 连接界面" width="320" />

## 快速开始（Android）

1. NAS 加入 ZeroTier 网络，配置 mihomo 网关，见 [NAS 配置](nas/README.md)。
2. 在 App 设置中扫码，或填写网络 ID、NAS 的 ZeroTier IPv4 地址和检测端口；Moon 可选。
3. 点击连接，允许 VPN，并在 ZeroTier Controller 授权新设备。

使用方式（Android 与 iPad 设置中选择；仅保存在本机，不随二维码分享；旧配置默认 NAS 出口）：
- **ZeroTier + NAS 出口**（默认）：全部 IPv4 与 DNS 经 NAS 的 mihomo 网关，NAS 与 HTTPS 检测均需通过。
- **仅 ZeroTier**：只有 ZeroTier 子网与 Controller 托管路由（下一跳须在 ZeroTier 子网内，忽略默认路由）走 VPN；上网、DNS、IPv6 仍走当前网络，只检测 NAS。开启“在家与外出”时，家庭 Wi-Fi 下暂停 ZeroTier。访问家中其他设备需在 Controller 添加托管路由，如 `192.168.1.0/24 via <NAS 的 ZeroTier IP>`，并在 NAS 开启转发。

自建根服务器可在设置中导入二进制 `planet` 文件（最多 16 KiB）、**扫码下载 Planet**，或恢复内置 Planet。二维码内容为下载链接：`harborlink://planet?url=<编码后的地址>&sha256=<十六进制>`（也可直接是 `https://` 地址）。HTTPS 可不带 SHA-256；HTTP 必须带，防止传输中被替换。用 `python3 tools/planet_qr.py https://example.com/planet 本地planet文件` 生成链接，再用任意二维码工具生成图片。App 下载前显示来源，最多 16 KiB（未锁定 SHA-256 的链接不允许跳转到 HTTP），校验格式与 SHA-256，只填入设置草稿。为支持 HTTP，Android 开启了明文流量，iOS 在 `ios/AppInfo.plist` 中设置了 `NSAllowsArbitraryLoads`；上架前需重新评估。Android 需先断开；iPad 需先暂停连接和自动切换。点击保存后下次连接生效，取消不修改。文件仅保存在本机，不随入网二维码分享；设备身份保持不变。

NAS TCP 与 HTTPS 检测均通过后显示已连接；检测结果仅代表指定服务和测试站点当时可达。

```text
设备 → NestLink VPN → ZeroTier → NAS → 家庭内网 / 互联网
```

## 构建 Android

需要 JDK 17、Gradle 8.8、Android SDK / Build Tools 34、NDK 27.2.12479018、CMake 3.22.1。
配置 `ANDROID_HOME`，或在 `local.properties` 中设置 `sdk.dir`。

```sh
./gradlew :app:assembleDebug :app:lintDebug
python3 tools/test_core.py
python3 tools/test_qr.py
python3 tools/test_i18n.py
```

APK：`app/build/outputs/apk/debug/app-debug.apk`。Windows 原生构建请使用本地盘或映射盘路径。
iPad 构建与签名见 [iPad 说明](ios/README.zh-CN.md)。

## 当前限制

- 单网络、同子网 IPv4 NAS 网关；VPN 内阻断 IPv6，暂不支持纯 IPv6 底层网络。
- Android 暂无始终开启、开机连接和系统级断线阻断；断开 VPN 后恢复原网络。
- Moon 辅助节点发现，不替代 Controller 授权或 NAS 出口。
- 升级保留配置与设备身份；卸载或清除数据后需重新授权。

## 许可

应用代码采用 **GPL-3.0-or-later**；第三方组件保留各自许可，不构建上游非自由 Controller。与 ZeroTier Inc. 无隶属关系。

[Android 验证记录](docs/VALIDATION.md) · [第三方声明](THIRD_PARTY.md) · [图标来源](branding/PROMPT.md)
