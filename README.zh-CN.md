<h1 align="center">NestLink · 窝窝连</h1>

<p align="center">
  <img src="docs/assets/chicken-dance.gif" alt="窝窝连的黄色小鸡扇着翅膀跳舞" width="240">
</p>

<p align="center">
  <a href="README.zh-CN.md"><img src="https://img.shields.io/badge/🇨🇳_简体中文-Current-blue" alt="简体中文（当前）"></a>
  <a href="README.md"><img src="https://img.shields.io/badge/🇺🇸_English-Available-green" alt="English"></a>
</p>

**一个 VPN，随时连回家——不用另装 ZeroTier 客户端。** 窝窝连是一款 Android 应用（另有 iPad 开发版），内置 ZeroTier，帮你连回家庭网络，也可以选择让上网流量经家中 NAS 的 mihomo 网关出去。

Android 同一时间只能开一个 VPN，ZeroTier 客户端和代理软件只能二选一，来回切换很麻烦。窝窝连把两者合成一条连接：点一下，手机就回到了家里的网络，NAS、家中其他设备，以及（如果你需要的）家里的上网出口都能访问。回到家时，它还能自动让开，直接使用 Wi-Fi。

所有配置都在手机上完成。新设备扫一下入网码就能填好设置，再到 ZeroTier Controller 里授权即可。项目以 [GPL-3.0-or-later](LICENSE) 许可开源。

## 获取应用

目前还没有正式发布的版本，可以这样获取 APK：

1. **CI 构建**：每次推送到 `main` 都会自动构建调试版。打开 [Android 工作流](https://github.com/raycao871218/nestlink/actions/workflows/android.yml)，选最近一次成功的运行，下载 `NestLink-Android-debug` 构建产物（需要登录 GitHub）。
2. **自行构建**：见[从源码构建](#从源码构建)。

需要 Android 8.0 或更高版本。iPad 版需要用自己的开发者账号通过 Xcode 安装，见 [iPad 说明](ios/README.zh-CN.md)。

## 首次连接

1. 让 NAS 加入一个 ZeroTier 网络。如果想用 NAS 作为上网出口，还需配置它的 mihomo 网关（[NAS 配置](nas/README.md)）。
2. 打开窝窝连 → 设置，**扫码入网**，或填写网络 ID、NAS 的 ZeroTier IPv4 地址和检测端口：NAS 上任意在监听的 TCP 端口（默认 `7890`，即 mihomo 端口；仅 ZeroTier 模式下请填一个确实开放的端口，例如 NAS 管理页面或 SSH）。如果网络使用自建根服务器，先设置 [Planet](#自建根服务器planet)。
3. 保存后点击 **连接**，允许 VPN，然后在 ZeroTier Controller 中授权此设备。等待授权时，App 会显示设备 ID，方便你在 Controller 中找到它。

只有隧道内的真实检测通过后才会显示“已连接”，不会因为分到了地址就算连上。设置只能在断开时修改，保存不会自动连接。

## 使用说明

### 两种连接方式

在设置中选择。新安装默认 **仅 ZeroTier**；这个选项出现之前就已配置好的设备，继续保持原来的 NAS 出口。选择仅保存在本机，不随入网码分享。

| | 仅 ZeroTier（默认） | ZeroTier + NAS 出口 |
|---|---|---|
| 走 VPN 的流量 | 只有 ZeroTier 子网和 Controller 托管路由 | 全部 IPv4 与 DNS，经 NAS 的 mihomo 网关 |
| 上网、DNS、IPv6 | 使用当前网络，不受影响 | 经 NAS；IPv6 被阻断 |
| 显示“已连接”的条件 | NAS 检测通过 | NAS 检测 **和** HTTPS 检测都通过 |
| NAS 需要 | 只要 ZeroTier | mihomo 网关 |

仅 ZeroTier 模式下，要访问家中其他设备，在 Controller 中添加托管路由，例如 `192.168.1.0/24 via <NAS 的 ZeroTier IP>`，并在 NAS 上开启 IP 转发。只使用下一跳在 ZeroTier 子网内的路由，忽略默认路由。

### 在家与外出

在设置中开启自动切换并填写家庭 Wi-Fi 名称，之后用首页按钮开启或暂停。

- **NAS 出口模式**：连上家庭 Wi-Fi 时，VPN 直接连局域网里 NAS 的 SOCKS5／混合代理，不启动 ZeroTier；出门后由 ZeroTier 接手。
- **仅 ZeroTier 模式**：连上家庭 Wi-Fi 时暂停 ZeroTier，直接使用家庭局域网；出门后自动连接。

Android 由前台服务跟随网络变化（[详细说明](docs/ANDROID_HOME_ROUTING.md)），iPad 使用系统的按需连接规则。读取 Wi-Fi 名称需要定位权限，也可以手动填写。家庭设置只保存在本机，不会放进二维码。

### 二维码

两种码都可以用相机扫描或从相册选图识别，全部在本机完成。两个扫码入口只接受各自的码；扫码只填入设置，由你确认后保存。

- **入网码**：**显示入网码** 分享网络 ID、NAS 地址、检测端口和 Moon，不包含设备身份、Controller Token、家庭 Wi-Fi 设置、使用方式和 Planet。**扫码入网** 也接受单独的网络 ID、`zerotier://` 链接，以及 my.zerotier.com / central.zerotier.com 的网络链接。
- **Planet 码**：见下文。

### 自建根服务器（Planet）

使用自建根服务器时，可以 **导入 planet 文件**（最多 16 KiB）、**扫码下载 Planet**，或恢复内置 Planet。保存后下次连接生效，设备身份不变。

Planet 下载码的内容是 `harborlink://planet?url=<URL 编码后的链接>&sha256=<文件 SHA-256>`。HTTPS 链接可以不带 `sha256`（也可以直接用 `https://` 链接）；HTTP 链接必须带，被篡改的文件一定会被拒绝。生成方法：

```sh
python3 tools/planet_qr.py http://example.com/planet 本地planet文件   # 输出二维码内容
```

再用任意二维码工具把内容生成为图片。下载前 App 会显示来源，最多下载 16 KiB，并校验文件格式和哈希。

## 功能特点

- **一个 VPN，内置 ZeroTier**：App 内运行未经修改的 ZeroTier One 1.16.0 核心。每台设备都是独立节点，身份在升级后保留。
- **状态如实显示**：家庭网络和互联网分开显示，依据隧道内的 NAS TCP 检测和证书校验的 HTTPS 检测。网络变化后旧结果作废；检测失败显示“连接待恢复”并自动重试。iPad 首次连接持续失败时会自动断开，恢复原网络。
- **两种连接方式**和**在家／外出自动切换**，见上文。
- **Moon 辅助节点**：最多 8 个，实时状态只在当前网络收到真实回包后才显示正常。
- **扫码配置**：入网信息和 Planet 下载都支持相机或相册，全部在本机识别。
- **中英文**：App 内切换，不丢失未保存的设置。可选的开发者模式显示设备 ID、虚拟地址、收发计数、节点路径和托管路由。
- **温暖的手绘风格**：顶部和 Android 12+ 启动画面里，一只毡笔勾边、圆滚滚的黄色小鸡迎接你；象牙白底色、蛋奶黄按钮、浅鼠尾草绿的成功标记。桌面图标支持 Android 自适应图标和单色主题图标。见[界面规范](docs/UI_STYLE.md)和[图标来源](branding/PROMPT.md)。

## 可选：NAS 网关

只有 NAS 出口模式需要。[NAS 配置](nas/README.md)复用你现有的 mihomo：增加 TUN 和 DNS 配置，并提供一个只作用于 ZeroTier 进入流量的路由脚本。前提是 Linux、Docker 主机网络、`ip` 和 `iptables`。不含任何订阅、凭据或个人网络 ID，所有示例值都需替换成你自己的。

## 项目结构

```text
app/       Android 应用（Java、NDK；内置 ZeroTier 与 hev-socks5-tunnel）
ios/       iPad 应用：SwiftUI 主程序、Packet Tunnel 扩展、共享代码（XcodeGen project.yml）
nas/       NAS 网关参考：mihomo 补充配置与路由脚本
tests/     Java 核心与二维码测试
tools/     测试脚本、素材脚本、Planet 二维码生成工具
vendor/    ZeroTierOne 与 hev-socks5-tunnel 源码
docs/      验证记录、界面规范、Android 在家与外出
```

## 从源码构建

Android 需要 JDK 17、Android SDK / Build Tools 34、NDK 27.2.12479018、CMake 3.22.1（Gradle 8.8 由 wrapper 提供）。在未纳入版本管理的 `local.properties` 中设置 `sdk.dir`，或配置 `ANDROID_HOME`：

```sh
./gradlew :app:assembleDebug :app:lintDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

Windows 原生构建请使用本地盘或映射盘路径。iPad 版需要 Xcode、XcodeGen，以及开通 Network Extensions 的付费开发者账号，见 [iPad 说明](ios/README.zh-CN.md)。

## 开发与测试

```sh
python3 tools/test_core.py   # Java 核心：数据包桥接、路由、设置、二维码、Planet
python3 tools/test_qr.py     # 二维码识别（需先完成一次 Gradle 构建）
python3 tools/test_i18n.py   # 中英文资源一致性
sh tools/test_ios.sh         # iOS 共享逻辑与 C++ 桥接（macOS）
```

GitHub Actions 在每次推送和 PR 时运行翻译、核心、构建、lint 和二维码检查。验证记录区分自动化检查与真机验收：[Android](docs/VALIDATION.md) · [iPad](ios/VALIDATION.md) · [双端对照](ios/ANDROID_PARITY.md)。

## 当前限制

- 单个 ZeroTier 网络，仅 IPv4；NAS 的 ZeroTier 地址须在设备所在子网内。不支持纯 IPv6 的底层网络，暂不应用 Controller 下发的 DNS。
- 没有始终开启、开机连接和系统级断线保护；断开后恢复原网络。
- Moon 只辅助节点发现，不替代 Controller 授权或 NAS 出口。
- 卸载或清除应用数据会删除设备身份，需要重新授权。
- 近期功能（连接方式、Planet 下载）已通过自动化测试，仍待真机验收。
- 为支持带校验的 HTTP Planet 下载，Android 开启了明文流量，iOS 设置了 `NSAllowsArbitraryLoads`；上架应用商店前需重新评估。

## 开源与隐私

仓库只包含源代码、公开模板和示例。设备身份、签名密钥、`local.properties`、NAS 的 `naslink.env` 和 iOS 签名设置都被 Git 忽略。入网码从不包含身份或 Token，家庭 Wi-Fi 设置和自定义 Planet 只保存在本机。与 ZeroTier Inc. 无关联。

应用代码以 [GPL-3.0-or-later](LICENSE) 许可；第三方组件保留各自许可，不构建上游非自由 Controller。见 [THIRD_PARTY.md](THIRD_PARTY.md)。
