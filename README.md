<h1 align="center">NestLink · 窝窝连</h1>

<p align="center">
  <img src="docs/assets/chicken-dance.gif" alt="The round yellow NestLink chicken flapping its wings and dancing" width="240">
</p>

<p align="center">
  <a href="README.zh-CN.md"><img src="https://img.shields.io/badge/🇨🇳_简体中文-Available-green" alt="Simplified Chinese"></a>
  <a href="README.md"><img src="https://img.shields.io/badge/🇺🇸_English-Current-blue" alt="English (current)"></a>
</p>

**One VPN to reach home from anywhere—no separate ZeroTier client required.** NestLink is an Android app (with an iPad development build) that embeds ZeroTier, connects you to your home network, and can optionally send your internet traffic out through the mihomo gateway on your NAS.

Android allows only one VPN at a time, so running a ZeroTier client and a proxy app side by side means juggling the two. NestLink folds them into a single connection: tap once and your phone is back on the home network, with the NAS, other home devices, and (if you want) your home internet exit all reachable. At home, it can step aside automatically and use the Wi-Fi directly.

Everything is configured on the phone. A join QR code fills in the settings for each new device; you still authorize it in your ZeroTier controller. The project is released under the [GPL-3.0-or-later](LICENSE) license.

## Get the app

There is no published release yet. Two ways to get an APK:

1. **From CI**: every push to `main` builds a debug APK. Open the [Android workflow](https://github.com/raycao871218/nestlink/actions/workflows/android.yml), pick the latest successful run, and download the `NestLink-Android-debug` artifact (requires a GitHub sign-in).
2. **From source**: see [Building from source](#building-from-source).

Android 8.0 or later is required. The iPad build is installed from Xcode with your own developer team; see the [iPad guide](ios/README.zh-CN.md).

## First connection

1. Join your NAS to a ZeroTier network. If you want the NAS as your internet exit, also set up its mihomo gateway ([NAS guide](nas/README.md)).
2. Open NestLink → settings. **Scan to join**, or enter the network ID, the NAS ZeroTier IPv4 address and a check port: any TCP port the NAS listens on (default `7890`, the mihomo port; in ZeroTier-only mode use one that is actually open, such as the NAS web UI or SSH). If your network uses self-hosted root servers, set the [Planet](#custom-root-servers-planet) first.
3. Save, tap **Connect**, allow the VPN, and authorize this device in your ZeroTier controller. While it waits, the app shows the device ID so you can find it in the controller.

“Connected” only appears after real checks pass through the tunnel—never just because an address was assigned. Settings can be edited only while disconnected, and saving never connects by itself.

## Using NestLink

### Two ways to connect

Choose in settings. New installations start with **ZeroTier only**; devices that were already set up before this option existed keep the NAS gateway they were using. The choice stays on this device and is not included in join codes.

| | ZeroTier only (default) | ZeroTier + NAS gateway |
|---|---|---|
| Through the VPN | Only the ZeroTier subnet and controller-managed routes | All IPv4 traffic and DNS, via the NAS mihomo gateway |
| Internet, DNS, IPv6 | Your current network, unchanged | Via the NAS; IPv6 is blocked |
| Shows “Connected” when | NAS check passes | NAS check **and** HTTPS check pass |
| NAS needs | Just ZeroTier | The mihomo gateway |

In ZeroTier-only mode, reach other devices at home by adding a managed route in your controller, such as `192.168.1.0/24 via <NAS ZeroTier IP>`, and enabling IP forwarding on the NAS. Only routes whose next hop is inside the ZeroTier subnet are used; default routes are ignored.

### At home and away

Turn on automatic switching in settings and enter your home Wi-Fi name; the home-screen button then starts or pauses it.

- **NAS gateway mode**: on your home Wi-Fi, the VPN talks to the NAS SOCKS5/mixed proxy on the LAN directly, without starting ZeroTier. Elsewhere, ZeroTier takes over.
- **ZeroTier-only mode**: on your home Wi-Fi, ZeroTier pauses and you use the home LAN directly. Elsewhere, it connects.

Android's foreground service follows network changes ([details](docs/ANDROID_HOME_ROUTING.md)); iPad uses the system's On Demand rules. Reading the Wi-Fi name needs location permission, or you can type it in. Home settings stay on the device and never go into QR codes.

### QR codes

Both kinds of code can be scanned with the camera or picked from a photo, decoded entirely on the device. Each scanner accepts only its own kind, and scanning only fills in settings for you to review and save.

- **Join codes**: **Show QR code** shares the network ID, NAS address, check port and Moon helpers—never the device identity, controller tokens, home Wi-Fi settings, the usage mode or the Planet. **Scan to join** also accepts a bare network ID, `zerotier://` links and my.zerotier.com / central.zerotier.com network links.
- **Planet codes**: see below.

### Custom root servers (Planet)

For self-hosted root servers, **import a planet file** (up to 16 KiB), **scan to download** one, or restore the built-in Planet. Changes apply on the next connection and keep the device identity.

A Planet download code holds `harborlink://planet?url=<URL-encoded link>&sha256=<file SHA-256>`. HTTPS links may skip `sha256` (a bare `https://` link works too); plain HTTP links must include it, so a tampered file is always rejected. Create one with:

```sh
python3 tools/planet_qr.py http://example.com/planet path/to/planet   # prints the code text
```

Then turn the text into a QR image with any generator. The app shows the source before downloading, fetches at most 16 KiB, and checks the file format and hash.

## Features

- **One VPN, embedded ZeroTier**: the unmodified ZeroTier One 1.16.0 core runs inside the app. Each device is its own node with an identity that survives upgrades.
- **Honest status**: separate home-network and internet indicators, backed by a NAS TCP check and a certificate-verified HTTPS check through the tunnel. Stale results are discarded when the network changes, and failed checks show a recovery state and retry. On iPad, a first connection that keeps failing disconnects and restores your normal network.
- **Two connection modes** and **automatic home/away switching**, as described above.
- **Moon helpers**: up to 8, with live status that only reports “online” after real replies on the current network.
- **QR setup** for join details and Planet downloads, with camera or photo, all on the device.
- **English and Simplified Chinese**, switchable in the app without losing unsaved settings. Optional developer mode shows the device ID, virtual address, traffic counters, peer paths and managed routes.
- **A cozy hand-drawn look**: a round yellow chicken in felt-pen outlines greets you in the header and on the Android 12+ splash screen, with warm ivory surfaces, custard-yellow buttons and pale sage success badges. The launcher icon supports Android adaptive and monochrome themed icons. See the [UI style](docs/UI_STYLE.md) and [icon provenance](branding/PROMPT.md).

## Optional: NAS gateway

Only the NAS-gateway mode needs this. The [NAS guide](nas/README.md) reuses your existing mihomo instance: it adds a TUN and DNS section, plus a routing script scoped to traffic arriving from ZeroTier. It assumes Linux, Docker host networking, `ip` and `iptables`. Contains no subscriptions, credentials or personal network IDs; replace every example value with your own.

## Project structure

```text
app/       Android app (Java, NDK; embeds ZeroTier and hev-socks5-tunnel)
ios/       iPad app: SwiftUI app, Packet Tunnel extension, shared code (XcodeGen project.yml)
nas/       NAS gateway reference: mihomo additions and routing script
tests/     Java core and QR tests
tools/     Test runners, artwork scripts, Planet QR helper
vendor/    ZeroTierOne and hev-socks5-tunnel sources
docs/      Validation records, UI style, Android home switching
```

## Building from source

Android needs JDK 17, Android SDK / Build Tools 34, NDK 27.2.12479018 and CMake 3.22.1 (the Gradle wrapper provides Gradle 8.8). Set `ANDROID_HOME` or `sdk.dir` in the untracked `local.properties`:

```sh
./gradlew :app:assembleDebug :app:lintDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

On Windows, use a local or mapped drive for native builds. For the iPad app (Xcode, XcodeGen and a paid developer team with Network Extensions), see the [iPad guide](ios/README.zh-CN.md).

## Development and testing

```sh
python3 tools/test_core.py   # Java core: packet bridge, routing, settings, QR, Planet
python3 tools/test_qr.py     # QR decoding (run after a Gradle build)
python3 tools/test_i18n.py   # English/Chinese resource parity
sh tools/test_ios.sh         # iOS shared logic and C++ bridge (macOS)
```

GitHub Actions runs the translation, core, build, lint and QR checks on every push and pull request. Validation records separate automated checks from on-device acceptance: [Android](docs/VALIDATION.md) · [iPad](ios/VALIDATION.md) · [platform comparison](ios/ANDROID_PARITY.md).

## Current limits

- One ZeroTier network, IPv4 only; the NAS ZeroTier address must be in the device's subnet. IPv6-only physical networks are not supported, and controller-pushed DNS is not applied yet.
- No always-on VPN, boot connection or system-level kill switch. Disconnecting restores the original network.
- Moon helpers aid discovery; they do not replace controller authorization or the NAS gateway.
- Uninstalling or clearing app data removes the device identity, so it must be authorized again.
- Recent features (connection modes, Planet download) pass automated tests but still await on-device acceptance.
- Supporting pinned HTTP Planet downloads enables cleartext traffic on Android and `NSAllowsArbitraryLoads` on iOS. Review this before any app store release.

## Open source and privacy

This repository contains source code, public templates and examples only. Device identities, signing keys, `local.properties`, the NAS `naslink.env` and iOS signing settings are ignored by Git. Join codes never include identities or tokens, and home Wi-Fi settings and custom Planets stay on the device. Not affiliated with ZeroTier Inc.

Application code is licensed under [GPL-3.0-or-later](LICENSE). Third-party components keep their licenses; the upstream nonfree controller is not built. See [THIRD_PARTY.md](THIRD_PARTY.md).
