import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var monitor: Monitor
    @AppStorage(Settings.intervalKey) private var intervalMin: Int = 30
    @AppStorage(Settings.breakKey) private var breakSec: Int = 20
    @AppStorage(Settings.cameraKey) private var useCamera: Bool = true
    @AppStorage(Settings.langKey) private var lang: String = "zh"
    @AppStorage(ThemeColor.key) private var themeHex: String = ThemeColor.defaultHex

    private var zh: Bool { lang != "en" }

    /// 解锁后 3 分钟内免密（与桌面版一致）
    @State private var unlockedAt = Date.distantPast
    @State private var showVerify = false
    @State private var showSet = false
    @State private var showManage = false
    @State private var pendingAction: (() -> Void)?
    @State private var pinTick = 0

    /// 自定义取色：与预设色板共用一个 hex 存储
    private var customColor: Binding<Color> {
        Binding(
            get: { Color(hex: themeHex) },
            set: { guarded { themeHex = ThemeColor.toHex(UIColor($0)) } }
        )
    }

    /// 有密码就先验证（3 分钟内免密），没密码就引导先设置
    private func guarded(_ action: @escaping () -> Void) {
        if !PinStore.hasPin {
            pendingAction = action
            showSet = true
            return
        }
        if Date().timeIntervalSince(unlockedAt) < 180 {
            action()
            return
        }
        pendingAction = action
        showVerify = true
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                settingsCard
                themeCard
                pinCard
                statusRow
                actionButtons
                Text(L.t(L.privacy))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(versionText)
                    .font(.caption2)
                    .foregroundStyle(.secondary.opacity(0.7))
            }
            .padding(24)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ThemeColor.background.ignoresSafeArea())
        .fullScreenCover(isPresented: $monitor.showBreak) {
            BreakView()
        }
        .sheet(isPresented: $showVerify) {
            PinSheet(mode: .verify) {
                unlockedAt = Date()
                pendingAction?()
                pendingAction = nil
            }
        }
        .sheet(isPresented: $showSet) {
            PinSheet(mode: .set) {
                unlockedAt = Date()
                pinTick += 1
                pendingAction?()
                pendingAction = nil
            }
        }
        .sheet(isPresented: $showManage) {
            PinSheet(mode: .manage) {
                unlockedAt = Date()
                pinTick += 1
            }
        }
    }

    private var versionText: String {
        let v = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "?"
        return zh ? "护眼管家 v\(v) · iOS" : "EyeGuard v\(v) · iOS"
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L.t(L.app))
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(ThemeColor.deep)
            Text(L.t(L.subtitle))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(zh ? "注视 \(intervalMin) 分钟后休息"
                        : "Break after \(intervalMin) min of viewing")
                    .font(.headline)
                Slider(value: Binding(
                    get: { Double(intervalMin) },
                    set: { guarded { intervalMin = max(1, Int($0.rounded())) } }
                ), in: 1...60, step: 1)
                .tint(ThemeColor.color)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(zh ? "每次休息 \(breakSec) 秒" : "Each break lasts \(breakSec) s")
                    .font(.headline)
                Slider(value: Binding(
                    get: { Double(breakSec) },
                    set: { guarded { breakSec = max(5, Int($0.rounded())) } }
                ), in: 5...60, step: 1)
                .tint(ThemeColor.color)
            }

            Toggle(isOn: Binding(
                get: { useCamera },
                set: { guarded { useCamera = $0 } }
            )) {
                Text(L.t(L.camera)).font(.headline)
            }
            .tint(ThemeColor.color)
        }
        .padding(20)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
    }

    // MARK: - 主题色（预设色板 + 自定义取色）

    private var themeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(zh ? "主题色" : "Theme color")
                    .font(.headline)
                Spacer()
                Text(themeHex.uppercased())
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(ThemeColor.presets, id: \.hex) { p in
                        Button {
                            guarded { themeHex = p.hex }
                        } label: {
                            Circle()
                                .fill(Color(hex: p.hex))
                                .frame(width: 34, height: 34)
                                .overlay(
                                    Circle().strokeBorder(
                                        Color.white,
                                        lineWidth: themeHex.caseInsensitiveCompare(p.hex) == .orderedSame ? 3 : 0)
                                )
                                .overlay(
                                    Circle().strokeBorder(
                                        Color.black.opacity(0.08), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(zh ? p.zh : p.en)
                    }
                }
                .padding(.vertical, 4)
            }

            HStack(spacing: 10) {
                ColorPicker(zh ? "自定义颜色" : "Custom color",
                            selection: customColor, supportsOpacity: false)
                    .font(.subheadline)
                Spacer()
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(ThemeColor.color)
                    .frame(width: 44, height: 26)
            }
        }
        .padding(20)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
    }

    // MARK: - 家长密码

    private var pinCard: some View {
        HStack(spacing: 12) {
            Image(systemName: PinStore.hasPin ? "lock.shield.fill" : "lock.open")
                .foregroundStyle(PinStore.hasPin ? ThemeColor.color : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(zh ? (PinStore.hasPin ? "家长密码已开启" : "家长密码未设置")
                        : (PinStore.hasPin ? "Parent PIN is on" : "No parent PIN yet"))
                    .font(.subheadline.weight(.semibold))
                Text(zh ? (PinStore.hasPin ? "改设置都要输密码，3 分钟内免密"
                            : "设置后，改时长、换主题、停止监控都要密码")
                        : (PinStore.hasPin ? "Settings are locked; 3-min grace after unlock"
                            : "Lock settings and monitoring behind a PIN"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                if PinStore.hasPin { showManage = true } else { showSet = true }
            } label: {
                Text(zh ? (PinStore.hasPin ? "管理" : "去设置") : (PinStore.hasPin ? "Manage" : "Set up"))
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .background(ThemeColor.container)
            .foregroundStyle(ThemeColor.deep)
            .clipShape(Capsule())
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        .id(pinTick)
    }

    private var statusRow: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(monitor.isRunning ? ThemeColor.color : Color.gray.opacity(0.4))
                .frame(width: 10, height: 10)
            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var statusText: String {
        if !monitor.isRunning { return L.t(L.stopped) }
        return monitor.cameraOK ? L.t(L.runningCamera) : L.t(L.runningTimer)
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                if monitor.isRunning {
                    guarded { monitor.toggle() } // 停止要密码
                } else {
                    monitor.toggle()
                }
            } label: {
                Text(monitor.isRunning ? L.t(L.stop) : L.t(L.start))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.plain)
            .background(ThemeColor.color)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button {
                monitor.triggerBreak()
            } label: {
                Text(L.t(L.restNow))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
            .background(ThemeColor.container)
            .foregroundStyle(ThemeColor.deep)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button {
                lang = zh ? "en" : "zh"
            } label: {
                Text(L.t(L.language))
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .background(ThemeColor.surface)
            .foregroundStyle(ThemeColor.deep)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

#Preview {
    ContentView().environmentObject(Monitor())
}
