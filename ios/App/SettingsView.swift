// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI
import UniformTypeIdentifiers
import CryptoKit

struct SettingsView: View {
    @ObservedObject var vpn: VPNController
    @Environment(\.dismiss) private var dismiss
    @AppStorage("language") private var language = "en"
    @AppStorage("developer") private var developer = false
    @State private var draft = ConnectionSettings()
    @State private var error: String?
    @State private var importingPlanet = false
    @State private var scanning = false
    @State private var showingCode = false
    @State private var code = ""
    @State private var pending: QRPayload?
    @State private var scanned: QRPayload?
    @State private var loaded = false
    @State private var applyAfterDisconnect: QRPayload?
    @State private var scanningPlanet = false
    @State private var scannedPlanet: PlanetLink?
    @State private var pendingPlanet: PlanetLink?
    @State private var downloadingPlanet = false
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(tr("语言", language)).font(.headline)
                        Picker("Language / 语言", selection: $language) {
                            Text("English").tag("en")
                            Text("简体中文").tag("zh")
                        }.pickerStyle(.segmented).accessibilityIdentifier("settings.language")
                    }.padding(.vertical, 8)
                }
                Section {
                    Picker(tr("使用方式", language), selection: $draft.routing) {
                        Text(tr("ZeroTier + NAS 出口", language)).tag(RoutingMode.nasGateway)
                        Text(tr("仅 ZeroTier", language)).tag(RoutingMode.zerotierOnly)
                    }.pickerStyle(.inline).labelsHidden().disabled(vpn.serviceEnabled).accessibilityIdentifier("settings.routing")
                } header: { Text(tr("使用方式", language)) }
                footer: {
                    Text(tr(draft.routing.usesNASGateway
                            ? "全部 IPv4 流量和 DNS 经 NAS 的 mihomo 网关上网，可访问家庭网络。"
                            : "只有 ZeroTier 虚拟网络和 Controller 下发的路由走隧道；上网、DNS 与 IPv6 仍使用当前网络，不经过 NAS。", language))
                }
                Section {
                    LabeledContent {
                        TextField(tr("16 位 ZeroTier 网络 ID", language), text: $draft.network)
                            .multilineTextAlignment(.trailing).disabled(vpn.serviceEnabled).accessibilityIdentifier("settings.network")
                    } label: { Text(tr("ZeroTier 网络", language)) }
                    LabeledContent {
                        TextField(tr("NAS 的 ZeroTier IPv4 地址", language), text: $draft.gateway)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing).disabled(vpn.serviceEnabled).accessibilityIdentifier("settings.gateway")
                    } label: { Text(tr("NAS 虚拟 IPv4", language)) }
                    LabeledContent {
                        TextField(tr("NAS 检测端口", language), text: $draft.port)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing).disabled(vpn.serviceEnabled).accessibilityIdentifier("settings.port")
                    } label: { Text(tr("NAS 检测端口", language)) }
                    NavigationLink {
                        MoonManagerView(text: $draft.moons, vpn: vpn)
                    } label: {
                        LabeledContent(tr("Moon 辅助节点", language), value: "\((try? MoonEntry.parse(draft.moons).count) ?? 0)")
                    }.accessibilityIdentifier("settings.moons")
                } header: { Text(tr("连接配置", language)) }
                footer: {
                    if vpn.serviceEnabled { Text(tr("暂停连接和自动切换后可编辑设置。", language)) }
                }
                Section {
                    NavigationLink {
                        HomeRoutingSettingsView(home: $draft.home, routing: draft.routing, vpn: vpn)
                    } label: {
                        LabeledContent(tr("在家与外出", language), value: tr(draft.home.enabled ? "自动切换" : "手动连接", language))
                    }.accessibilityIdentifier("settings.homeRouting")
                }
                planetSection
                Section(tr("入网二维码", language)) {
                    Button { scanning = true } label: { Label(tr("扫码入网", language), systemImage: "qrcode.viewfinder") }
                    Button {
                        do { code = try QRPayload.encode(draft); showingCode = true }
                        catch { self.error = error.localizedDescription }
                    } label: { Label(tr("显示入网码", language), systemImage: "qrcode") }
                }
                Section {
                    Toggle(tr("开发者模式", language), isOn: $developer)
                        .onChange(of: developer) { _, enabled in if !enabled { vpn.snapshot.removeValue(forKey: "peers") } }
                    if developer {
                        Text(tr("开发者工具可从首页右上角打开。", language)).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    DisclosureGroup(tr("连接指南", language)) {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(tr("1. NAS 加入同一 ZeroTier 网络，并启用 mihomo 网关。", language))
                            Text(tr("2. 扫码或填写网络 ID、NAS 虚拟 IPv4 和检测端口。", language))
                            Text(tr("3. 允许系统 VPN 配置，并在 ZeroTier 管理端授权此设备。", language))
                            Text(tr("二维码只填入设置；不会自动连接，也不替代 Controller 授权。", language))
                            Text(tr("Moon 帮助节点发现，不自动成为 NAS 出口。", language))
                        }.font(.callout).padding(.vertical, 12)
                    }.accessibilityIdentifier("settings.guide")
                } footer: {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(tr(draft.routing.usesNASGateway
                                ? "连接后 IPv4 流量和 DNS 经过 NAS，当前不转发 IPv6。首次出口检测持续失败会自动断开。"
                                : "仅 ZeroTier 模式只检测 NAS 端口；首次检测持续失败会自动断开。", language))
                        Text("NestLink " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") + " · GPL-3.0-or-later")
                    }.padding(.top, 8)
                }
            }
            .formStyle(.grouped).scrollContentBackground(.hidden).background(nestCream)
            .scrollDismissesKeyboard(.immediately)
            .font(.body).foregroundStyle(sketchInk)
            .textInputAutocapitalization(.never).autocorrectionDisabled()
            .navigationTitle(tr("连接设置", language)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("取消", language)) { dismiss() }.accessibilityIdentifier("settings.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("保存", language)) {
                        guard !vpn.serviceEnabled, !vpn.busy else { return }
                        do {
                            try draft.validate(); draft.moons = try MoonEntry.canonical(draft.moons); vpn.settings = draft
                            UserDefaults.standard.set(draft.dictionary, forKey: "connection"); dismiss()
                        } catch { self.error = error.localizedDescription }
                    }.disabled(vpn.serviceEnabled || vpn.busy).accessibilityIdentifier("settings.save")
                }
            }
            .onAppear { if !loaded { draft = vpn.settings; loaded = true } }
            .sheet(isPresented: $scanning, onDismiss: { pending = scanned; scanned = nil }) {
                ScanJoinView(language: language) { payload in scanned = payload; scanning = false }
            }
            .onChange(of: vpn.serviceEnabled) { _, active in
                if !active, let payload = applyAfterDisconnect { draft = payload.applying(to: draft); applyAfterDisconnect = nil }
            }
            .apply(planetFlows)
            .sheet(isPresented: $showingCode) { JoinCodeView(payload: code, language: language) }
            .alert(tr("检查连接设置", language), isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button(tr("关闭", language), role: .cancel) { error = nil }
            } message: { Text(tr(error ?? "", language)) }
            .alert(tr("确认入网信息", language), isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
                Button(tr(vpn.serviceEnabled ? "断开并填入设置" : "填入设置", language)) {
                    if let pending {
                        if vpn.serviceEnabled { applyAfterDisconnect = pending; vpn.disconnect() }
                        else { draft = pending.applying(to: draft) }
                    }
                    pending = nil
                }
                Button(tr("取消", language), role: .cancel) { pending = nil }
            } message: {
                if let pending {
                    Text("\(tr("ZeroTier 网络", language)): \(pending.network)\n\(tr("NAS 网关", language)): \(pending.gateway ?? tr("保留现有设置", language))\n\(tr("Moon 辅助节点", language)): \(pending.moons.map { String((try? MoonEntry.parse($0).count) ?? 0) } ?? tr("保留现有设置", language))\n\n\(tr("请确认后填入设置，再保存和连接。", language))")
                }
            }
        }.tint(nestForest)
    }
}

extension SettingsView {
    @ViewBuilder fileprivate var planetSection: some View {
            Section {
                Text(tr(draft.customPlanet.isEmpty ? "Planet：内置" : "Planet：自定义", language))
                if let data = Data(base64Encoded: draft.customPlanet), !data.isEmpty {
                    Text("SHA-256 " + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined().prefix(12))
                        .font(.caption.monospaced()).foregroundStyle(.secondary)
                }
                Button(tr("导入 planet 文件", language)) { importingPlanet = true }
                    .disabled(vpn.serviceEnabled || vpn.busy).accessibilityIdentifier("settings.planet.import")
                Button { scanningPlanet = true } label: {
                    HStack {
                        Label(tr("扫码下载 Planet", language), systemImage: "qrcode.viewfinder")
                        Spacer()
                        if downloadingPlanet { ProgressView() }
                    }
                }.disabled(vpn.serviceEnabled || vpn.busy || downloadingPlanet).accessibilityIdentifier("settings.planet.scan")
                Button(tr("恢复内置 Planet", language)) { draft.customPlanet = ""; draft.planetRevision = UUID().uuidString }
                    .disabled(vpn.serviceEnabled || vpn.busy || downloadingPlanet).accessibilityIdentifier("settings.planet.reset")
            } header: { Text("Planet") } footer: {
                Text(tr("从根服务器管理员处获取二进制 planet 文件（最多 16 KiB），或扫描其提供的下载二维码。保存后下次连接生效。Planet 仅保存在本机，不随二维码分享。", language))
            }
    }
    /// File import and scan-to-download both fill only the draft; Save applies them.
    fileprivate func planetFlows<Content: View>(_ content: Content) -> some View {
        content
        .fileImporter(isPresented: $importingPlanet, allowedContentTypes: [.item]) { result in
            do {
                guard !vpn.serviceEnabled, !vpn.busy else { throw SettingsError.message("暂停连接和自动切换后可编辑设置。") }
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                draft.customPlanet = try PlanetSettings.read(url).base64EncodedString()
                draft.planetRevision = UUID().uuidString
            } catch { self.error = error.localizedDescription }
        }
        .sheet(isPresented: $scanningPlanet, onDismiss: { pendingPlanet = scannedPlanet; scannedPlanet = nil }) {
            ScanCodeView(language: language, title: "扫码下载 Planet", hint: "将 Planet 下载二维码放入相机画面，或从图片识别。") { code in
                scannedPlanet = try PlanetLink.parse(code); scanningPlanet = false
            }
        }
        .alert(tr("扫码下载 Planet", language), isPresented: Binding(get: { pendingPlanet != nil }, set: { if !$0 { pendingPlanet = nil } })) {
            Button(tr("下载", language)) { if let link = pendingPlanet { downloadPlanet(link) }; pendingPlanet = nil }
            Button(tr("取消", language), role: .cancel) { pendingPlanet = nil }
        } message: {
            if let link = pendingPlanet {
                Text(planetConfirmation(link))
            }
        }
    }
    fileprivate func planetConfirmation(_ link: PlanetLink) -> String {
        let pin = link.sha256.map { "SHA-256 " + String($0.prefix(12)) + "…"
            + (link.insecure ? "\n" + tr("HTTP 未加密传输：仅当文件与此 SHA-256 一致时才会接受。", language) : "") }
            ?? tr("此二维码未附带 SHA-256 校验，仅检查文件格式。请只使用根服务器管理员提供的二维码。", language)
        return String(format: tr("从 %@ 下载 Planet？", language), link.host) + "\n" + link.url.absoluteString
            + "\n\n" + pin + "\n\n" + tr("文件在本机校验，保存后下次连接生效。", language)
    }
    /// Fills only the draft; nothing is applied until Save, matching file import.
    fileprivate func downloadPlanet(_ link: PlanetLink) {
        guard !vpn.serviceEnabled, !vpn.busy else { error = "暂停连接和自动切换后可编辑设置。"; return }
        downloadingPlanet = true
        Task {
            defer { downloadingPlanet = false }
            do {
                let data = try await PlanetDownloader().download(link)
                guard !vpn.serviceEnabled else { throw SettingsError.message("暂停连接和自动切换后可编辑设置。") }
                draft.customPlanet = data.base64EncodedString(); draft.planetRevision = UUID().uuidString
            } catch let failure as SettingsError { error = failure.localizedDescription }
            catch { self.error = "无法下载 Planet，请检查链接和当前网络。" }
        }
    }
}

private extension View {
    /// Applies a group of modifiers defined elsewhere, keeping `body` small enough to type-check quickly.
    func apply<Result: View>(_ transform: (Self) -> Result) -> Result { transform(self) }
}

struct MoonManagerView: View {
    @Binding var text: String
    @ObservedObject var vpn: VPNController
    @AppStorage("language") private var language = "en"
    @AppStorage("developer") private var developer = false
    @State private var world = ""
    @State private var seed = ""
    @State private var error: String?
    private var entries: [MoonEntry] { (try? MoonEntry.parse(text)) ?? [] }
    private func state(_ entry: MoonEntry) -> (String, Bool, Int) {
        guard vpn.active else { return ("未连接", false, -1) }
        guard vpn.snapshotFresh, let states = vpn.snapshot["moons"] as? [String: [String: Any]], let result = states[entry.world] else { return ("检测中", false, -1) }
        let key = result["state"] as? String ?? ""
        let label = ["online": "连接正常", "undiscovered": "尚未发现", "notMoon": "尚未确认为 Moon", "waiting": "等待当前网络回包", "unavailable": "暂无可用路径"][key] ?? "检测中"
        return (label, key == "online", result["latency"] as? Int ?? -1)
    }
    var body: some View {
        Form {
            Section(tr("已配置的节点", language)) {
                if entries.isEmpty { Text(tr("尚未配置 Moon", language)).foregroundStyle(.secondary) }
                ForEach(entries) { entry in
                    let status = state(entry)
                    HStack {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(entry.display).font(.system(.body, design: .monospaced))
                            Label(tr(status.0, language), systemImage: status.1 ? "checkmark.circle.fill" : "circle.dotted")
                                .foregroundStyle(status.1 ? nestForest : .secondary).font(.caption)
                            if status.2 >= 0 { Text("\(status.2) ms").font(.caption).foregroundStyle(.secondary) }
                            if developer { Text("World: \(entry.world)\nSeed: \(entry.seed)").font(.system(.caption, design: .monospaced)).textSelection(.enabled) }
                        }
                        Spacer()
                        Button(role: .destructive) { text = entries.filter { $0.id != entry.id }.map(\.line).joined(separator: "\n") } label: {
                            Label(tr("移除", language), systemImage: "trash").labelStyle(.iconOnly)
                        }.disabled(vpn.serviceEnabled)
                    }
                }
            }
            Section {
                TextField("Moon ID", text: $world)
                if developer { TextField(tr("Seed ID（可选）", language), text: $seed) }
                Button(tr("添加辅助节点", language)) {
                    do {
                        let extra = world.trimmingCharacters(in: .whitespacesAndNewlines) + (developer && !seed.isEmpty ? " " + seed : "")
                        text = try MoonEntry.canonical(text + "\n" + extra); world = ""; seed = ""; error = nil
                    } catch { self.error = error.localizedDescription }
                }.disabled(world.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } header: { Text(tr("添加 Moon", language)) }
            footer: { Text(tr("最多 8 个节点。完整 World 与自定义 Seed 可在开发者模式中配置。", language)) }
            .disabled(vpn.serviceEnabled)
            if let error { Section { Text(tr(error, language)).foregroundStyle(.red) } }
        }.scrollContentBackground(.hidden).background(nestCream).font(.body).navigationTitle(tr("Moon 辅助节点", language))
            .scrollDismissesKeyboard(.immediately)
            .textInputAutocapitalization(.never).autocorrectionDisabled()
    }
}
