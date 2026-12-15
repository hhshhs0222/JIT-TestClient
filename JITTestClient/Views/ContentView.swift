import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var model: TestModel
    @State private var copied = false
    @State private var showScriptEditor = false

    private let accent = Color(red: 0.95, green: 0.66, blue: 0.24)
    private let mint = Color(red: 0.25, green: 0.88, blue: 0.69)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.07, blue: 0.07), Color(red: 0.03, green: 0.04, blue: 0.05)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    header
                    statusCard
                    actionCard
                    paramsCard
                    linkCard
                    logCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { model.refreshLauncherStatus() }
    }

    // MARK: - 顶部身份

    private var header: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(colors: [accent.opacity(0.9), accent.opacity(0.55)],
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                )
                .frame(width: 56, height: 56)
                .overlay(
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.72))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(model.appName)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
                Text(model.bundleID)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("v\(model.versionText)")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                Text(model.systemText)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.32))
            }
        }
        .padding(.bottom, 4)
    }

    // MARK: - 状态

    private var statusCard: some View {
        Card(title: "状态") {
            HStack(spacing: 10) {
                Circle()
                    .fill(model.launcherInstalled ? mint : Color(red: 0.95, green: 0.4, blue: 0.36))
                    .frame(width: 8, height: 8)
                Text(model.launcherInstalled ? "JIT RPOQ 已安装，可以发起申请" : "未检测到 JIT RPOQ")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.86))
                Spacer()
                Button {
                    model.refreshLauncherStatus()
                } label: {
                    Text("重测")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.1)))
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                Text("已收到回跳")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.55))
                Spacer()
                Text("\(model.callbackCount) 次")
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(model.callbackCount > 0 ? mint : .white.opacity(0.5))
            }

            if let callback = model.lastCallback {
                Text(callback)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - 动作

    private var actionCard: some View {
        Card(title: "发起申请") {
            ActionButton(title: "申请开启 JIT", systemImage: "bolt.fill", tint: accent) {
                model.sendRequest()
            }

            HStack(spacing: 10) {
                ActionButton(title: "仅启动应用", systemImage: "play.fill", tint: .white.opacity(0.86), compact: true) {
                    model.sendLaunchOnly()
                }
                ActionButton(title: "旧式链接", systemImage: "clock.arrow.circlepath", tint: .white.opacity(0.86), compact: true) {
                    model.sendEnableLegacy()
                }
            }

            if let error = model.sendError {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(red: 0.95, green: 0.42, blue: 0.38))
            }
        }
    }

    // MARK: - 参数

    private var paramsCard: some View {
        Card(title: "申请参数") {
            toggleRow("完成时回跳本应用", detail: "back=\(model.callbackURLString)", isOn: $model.autoReturn)
            toggleRow("要求必须运行脚本", detail: "require_script=1", isOn: $model.requireScript)
            if model.customScript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                toggleRow("使用内置 jit26", detail: "scriptname=jit26", isOn: $model.useBundledScript)
            }

            Divider().overlay(Color.white.opacity(0.08))

            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showScriptEditor.toggle() }
            } label: {
                HStack {
                    Text("自定义脚本")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.86))
                    Spacer()
                    Text(model.scriptEncodedSize > 0 ? "Base64 \(model.scriptEncodedSize) 字符" : "未填写")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.4))
                    Image(systemName: showScriptEditor ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }

            if showScriptEditor {
                TextEditor(text: $model.customScript)
                    .font(.system(size: 12, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .frame(height: 130)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.black.opacity(0.35))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
    }

    private func toggleRow(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.86))
                Text(detail)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.38))
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(accent)
        }
    }

    // MARK: - 链接

    private var linkCard: some View {
        Card(title: "当前申请链接") {
            Text(model.requestURLText)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.white.opacity(0.6))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 10) {
                ActionButton(title: copied ? "已复制" : "复制链接", systemImage: "doc.on.doc", tint: .white.opacity(0.8), compact: true) {
                    UIPasteboard.general.string = model.requestURLText
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { copied = false }
                }
                ActionButton(title: "清空日志", systemImage: "trash", tint: .white.opacity(0.8), compact: true) {
                    model.clearLog()
                }
            }
        }
    }

    // MARK: - 日志

    private var logCard: some View {
        Card(title: "事件日志") {
            if model.events.isEmpty {
                Text("暂无事件")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.35))
            } else {
                VStack(spacing: 8) {
                    ForEach(model.events) { event in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(color(for: event.kind))
                                .frame(width: 6, height: 6)
                                .padding(.top, 5)
                            Text(timeText(event.date))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.32))
                            Text(event.text)
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
        }
    }

    private func color(for kind: TestEvent.Kind) -> Color {
        switch kind {
        case .sent: return accent
        case .callback: return mint
        case .info: return .white.opacity(0.45)
        case .failed: return Color(red: 0.95, green: 0.42, blue: 0.38)
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

// MARK: - 组件

struct Card<Content: View>: View {
    private let title: String?
    private let content: Content

    init(title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.38))
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
    }
}

struct ActionButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    var compact: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: compact ? 12 : 14, weight: .semibold))
                Text(title)
                    .font(.system(size: compact ? 13 : 15, weight: .semibold))
            }
            .foregroundStyle(compact ? Color.white.opacity(0.88) : Color.black.opacity(0.8))
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? 10 : 13)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(compact ? Color.white.opacity(0.08) : tint)
            )
        }
        .buttonStyle(.plain)
    }
}
