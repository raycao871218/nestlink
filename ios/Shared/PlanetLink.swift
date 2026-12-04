// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import CryptoKit

/// Planet download link from a QR code. Parsing never opens the URL. Accepted forms:
/// `harborlink://planet?url=<encoded http(s) URL>[&sha256=<64 hex>]` or a bare https URL.
/// HTTPS may omit the SHA-256 pin; plain HTTP is accepted only with it, so an unencrypted
/// download can never yield a file other than the pinned one. Must match Android.
struct PlanetLink: Equatable {
    let url: URL
    let sha256: String?
    var host: String { url.host ?? "" }
    var insecure: Bool { url.scheme?.lowercased() == "http" }

    static func parse(_ raw: String) throws -> PlanetLink {
        let invalid = SettingsError.message("二维码中没有有效的 Planet 下载链接（HTTP 链接需附带 SHA-256）。")
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count <= 4096, let parts = URLComponents(string: text) else { throw invalid }
        func web(_ value: String?, pinned: Bool) throws -> URL {
            guard let value, value.count <= 2048, let c = URLComponents(string: value),
                  c.scheme?.lowercased() == "https" || pinned && c.scheme?.lowercased() == "http", let host = c.host, !host.isEmpty,
                  c.user == nil, c.password == nil, let url = c.url else { throw invalid }
            return url
        }
        if parts.scheme?.lowercased() == "https" { return PlanetLink(url: try web(text, pinned: false), sha256: nil) }
        guard parts.scheme?.lowercased() == "harborlink", parts.host?.lowercased() == "planet",
              parts.path.isEmpty || parts.path == "/", parts.fragment == nil,
              let items = parts.percentEncodedQueryItems, !items.isEmpty else { throw invalid }
        var fields: [String: String] = [:]
        for item in items {
            guard ["url", "sha256"].contains(item.name), fields[item.name] == nil,
                  // Match Java's URLDecoder: '+' is a space in query values.
                  let value = item.value?.replacingOccurrences(of: "+", with: " ").removingPercentEncoding else { throw invalid }
            fields[item.name] = value
        }
        if let hash = fields["sha256"] {
            guard hash.count == 64, hash.allSatisfy({ $0.isASCII && $0.isHexDigit }) else { throw invalid }
        }
        return PlanetLink(url: try web(fields["url"], pinned: fields["sha256"] != nil), sha256: fields["sha256"]?.lowercased())
    }
    /// Validates the structure and, when pinned, the exact SHA-256.
    func verify(_ data: Data) throws {
        try PlanetSettings.validate(data)
        if let sha256, sha256 != Self.hash(data) {
            throw SettingsError.message("下载的 Planet 与二维码中的 SHA-256 不一致。")
        }
    }
    static func hash(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }
    static func encode(_ url: URL, planet: Data?) throws -> String {
        var c = URLComponents(); c.scheme = "harborlink"; c.host = "planet"
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        var query = "url=" + (url.absoluteString.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")
        if let planet { query += "&sha256=" + hash(planet) }
        c.percentEncodedQuery = query
        guard let text = c.string else { throw SettingsError.message("无法生成 Planet 二维码") }
        _ = try parse(text); return text
    }
}

/// Downloads a Planet: 15 s timeout, at most 16 KiB, no cookies or cache. An unpinned (HTTPS)
/// link may only redirect to HTTPS; a pinned link may use HTTP because verify() checks the hash.
/// HTTP needs NSAllowsArbitraryLoads in the app's Info.plist.
final class PlanetDownloader: NSObject, URLSessionTaskDelegate {
    private var pinned = false
    func download(_ link: PlanetLink) async throws -> Data {
        pinned = link.sha256 != nil
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15; config.timeoutIntervalForResource = 30
        config.httpCookieStorage = nil; config.urlCache = nil
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let failed = SettingsError.message("无法下载 Planet，请检查链接和当前网络。")
        let (bytes, response) = try await session.bytes(from: link.url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw failed }
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            if data.count > PlanetSettings.maxSize { throw SettingsError.message("无法读取有效的 Planet 文件（最多 16 KiB），不支持 Moon 文件。") }
        }
        try link.verify(data)
        return data
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        let scheme = request.url?.scheme?.lowercased()
        completionHandler(scheme == "https" || pinned && scheme == "http" ? request : nil)
    }
}
