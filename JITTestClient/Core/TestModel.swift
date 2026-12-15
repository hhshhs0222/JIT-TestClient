import SwiftUI
import UIKit

struct TestEvent: Identifiable, Equatable {
    enum Kind {
        case sent
        case callback
        case info
        case failed
    }

    let id = UUID()
    let date: Date
    let kind: Kind
    let text: String
}

@MainActor
final class TestModel: ObservableObject {
    static let launcherScheme = "jitrpoq"
    static let callbackScheme = "jittest"

    private enum Keys {
        static let autoReturn = "test.autoReturn"
        static let bundledScript = "test.useBundledScript"
        static let requireScript = "test.requireScript"
        static let customScript = "test.customScript"
    }

    @Published var events: [TestEvent] = []
    @Published var lastCallback: String?
    @Published var callbackCount = 0
    @Published var launcherInstalled = false
    @Published var lastSentURL: String?
    @Published var sendError: String?

    @Published var autoReturn: Bool {
        didSet { UserDefaults.standard.set(autoReturn, forKey: Keys.autoReturn) }
    }

    @Published var useBundledScript: Bool {
        didSet { UserDefaults.standard.set(useBundledScript, forKey: Keys.bundledScript) }
    }

    @Published var requireScript: Bool {
        didSet { UserDefaults.standard.set(requireScript, forKey: Keys.requireScript) }
    }

    @Published var customScript: String {
        didSet { UserDefaults.standard.set(customScript, forKey: Keys.customScript) }
    }

    init() {
        let defaults = UserDefaults.standard
        autoReturn = defaults.object(forKey: Keys.autoReturn) as? Bool ?? true
        useBundledScript = defaults.object(forKey: Keys.bundledScript) as? Bool ?? true
        requireScript = defaults.object(forKey: Keys.requireScript) as? Bool ?? false
        customScript = defaults.string(forKey: Keys.customScript) ?? Self.sampleScript
        log(.info, "测试客户端已启动，准备发起申请")
    }

    // MARK: - 身份信息

    var bundleID: String {
        Bundle.main.bundleIdentifier ?? "com.rpoq.jittest"
    }

    var appName: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? "JIT 测试"
    }

    var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }

    var systemText: String {
        "iOS \(UIDevice.current.systemVersion)"
    }

    var callbackURLString: String {
        "\(Self.callbackScheme)://jit-done"
    }

    // MARK: - 链接构造

    /// 实际要发给启动器的申请链接。
    var requestURL: URL? {
        var components = URLComponents()
        components.scheme = Self.launcherScheme
        components.host = "enable"

        var items: [URLQueryItem] = [
            URLQueryItem(name: "bundle", value: bundleID),
            URLQueryItem(name: "name", value: appName),
            URLQueryItem(name: "from", value: "JITTestClient")
        ]

        if autoReturn {
            items.append(URLQueryItem(name: "back", value: callbackURLString))
        } else {
            items.append(URLQueryItem(name: "auto", value: "0"))
        }

        if !trimmedScript.isEmpty {
            let base64 = Data(trimmedScript.utf8).base64EncodedString()
            items.append(URLQueryItem(name: "script64", value: base64))
        } else if useBundledScript {
            items.append(URLQueryItem(name: "scriptname", value: "jit26"))
        }

        if requireScript {
            items.append(URLQueryItem(name: "require_script", value: "1"))
        }

        components.queryItems = items
        return components.url
    }

    var requestURLText: String {
        requestURL?.absoluteString ?? "无法构造链接"
    }

    var scriptEncodedSize: Int {
        Data(trimmedScript.utf8).base64EncodedString().count
    }

    private var trimmedScript: String {
        customScript.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - 动作

    func refreshLauncherStatus() {
        guard let probe = URL(string: "\(Self.launcherScheme)://") else { return }
        let installed = UIApplication.shared.canOpenURL(probe)
        if installed != launcherInstalled {
            launcherInstalled = installed
            log(installed ? .info : .failed, installed ? "检测到 JIT RPOQ 已安装" : "未检测到 JIT RPOQ，申请会失败")
        }
    }

    func sendRequest() {
        guard let url = requestURL else {
            sendError = "链接构造失败"
            log(.failed, "链接构造失败")
            return
        }
        open(url, note: "已发送申请：\(bundleID)")
    }

    func sendLaunchOnly() {
        var components = URLComponents()
        components.scheme = Self.launcherScheme
        components.host = "launch"
        components.queryItems = [URLQueryItem(name: "bundle", value: bundleID)]
        guard let url = components.url else { return }
        open(url, note: "已发送仅启动请求")
    }

    func sendEnableLegacy() {
        var components = URLComponents()
        components.scheme = Self.launcherScheme
        components.host = "enable"
        components.queryItems = [URLQueryItem(name: "bundle", value: bundleID)]
        guard let url = components.url else { return }
        open(url, note: "已发送旧式链接（只有 bundle）")
    }

    private func open(_ url: URL, note: String) {
        sendError = nil
        lastSentURL = url.absoluteString
        log(.sent, note)

        UIApplication.shared.open(url, options: [:]) { [weak self] success in
            Task { @MainActor in
                guard let self else { return }
                if success {
                    self.log(.info, "系统已接受跳转")
                } else {
                    self.sendError = "系统拒绝跳转，多半是启动器没装或 scheme 未声明"
                    self.log(.failed, "系统拒绝跳转")
                }
            }
        }
    }

    func handle(_ url: URL) {
        let text = url.absoluteString
        lastCallback = text
        callbackCount += 1

        guard url.scheme?.lowercased() == Self.callbackScheme else {
            log(.info, "收到未知链接：\(text)")
            return
        }

        let host = url.host?.lowercased() ?? ""
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let detail = items.map { "\($0.name)=\($0.value ?? "")" }.joined(separator: ", ")

        if host == "jit-done" {
            log(.callback, detail.isEmpty ? "启动器已回跳，JIT 会话应已建立" : "启动器已回跳（\(detail)）")
        } else {
            log(.info, "收到回跳：\(host)")
        }
    }

    func clearLog() {
        events.removeAll()
        log(.info, "日志已清空")
    }

    func log(_ kind: TestEvent.Kind, _ text: String) {
        events.insert(TestEvent(date: Date(), kind: kind, text: text), at: 0)
        if events.count > 120 {
            events.removeLast(events.count - 120)
        }
    }

    static let sampleScript = """
    // 传给启动器的可选脚本（会以 Base64 通过 script64 参数发送）
    // 留空则改用启动器内置的 jit26
    """
}
