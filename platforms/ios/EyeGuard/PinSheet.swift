import SwiftUI

/// 家长密码弹层：验证 / 设置 / 管理。逻辑与 Windows / Android 端一致。
struct PinSheet: View {
    enum Mode { case verify, set, change, manage }

    let mode: Mode
    /// verify 模式验证成功后要执行的动作
    var onSuccess: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var pin = ""
    @State private var confirm = ""
    @State private var error = ""
    @State private var stage: Mode // set/change 时先输新密码再确认

    init(mode: Mode, onSuccess: (() -> Void)? = nil) {
        self.mode = mode
        self.onSuccess = onSuccess
        _stage = State(initialValue: mode)
    }

    private var zh: Bool { Settings.isZh }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Spacer(minLength: 12)

                Image(systemName: "lock.shield")
                    .font(.system(size: 44))
                    .foregroundStyle(ThemeColor.color)

                Text(title)
                    .font(.headline)

                Group {
                    if stage == .verify || stage == .manage {
                        SecureField(zh ? "输入家长密码" : "Enter parent PIN",
                                    text: $pin)
                            .keyboardType(.numberPad)
                    } else {
                        SecureField(zh ? "设置新密码（4~8 位数字）" : "New PIN (4–8 digits)",
                                    text: $pin)
                            .keyboardType(.numberPad)
                        SecureField(zh ? "再输一遍确认" : "Confirm PIN",
                                    text: $confirm)
                            .keyboardType(.numberPad)
                    }
                }
                .textFieldStyle(.roundedBorder)
                .font(.title3.monospacedDigit())
                .padding(.horizontal, 8)

                if !error.isEmpty {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Button(action: submit) {
                    Text(submitTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(.plain)
                .background(ThemeColor.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 8)

                if mode == .manage && PinStore.hasPin {
                    Button(role: .destructive) {
                        PinStore.remove()
                        dismiss()
                    } label: {
                        Text(zh ? "删除密码（恢复无锁）" : "Remove PIN")
                            .font(.subheadline)
                    }
                }

                Spacer()
            }
            .padding(24)
            .navigationTitle(zh ? "家长密码" : "Parent PIN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(zh ? "取消" : "Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var title: String {
        switch stage {
        case .verify: return zh ? "此操作需要家长密码" : "Parent PIN required"
        case .set: return zh ? "先设一个家长密码，防止孩子改设置" : "Set a parent PIN first"
        case .manage: return zh ? "输入当前密码后可修改" : "Enter current PIN to change"
        }
    }

    private var submitTitle: String {
        switch stage {
        case .verify: return zh ? "解锁" : "Unlock"
        case .manage: return zh ? "进入修改" : "Continue"
        default: return zh ? "保存密码" : "Save PIN"
        }
    }

    private func submit() {
        error = ""
        let digits = pin.trimmingCharacters(in: .whitespaces)

        switch stage {
        case .verify:
            if PinStore.verify(digits) {
                onSuccess?()
                dismiss()
            } else {
                error = zh ? "密码不对" : "Wrong PIN"
                pin = ""
            }

        case .set, .change:
            guard (4 ... 8).contains(digits.count), digits.allSatisfy(\.isNumber) else {
                error = zh ? "密码要 4~8 位数字" : "Use 4–8 digits"
                return
            }
            guard confirm.trimmingCharacters(in: .whitespaces) == digits else {
                error = zh ? "两次输入不一致" : "PINs do not match"
                confirm = ""
                return
            }
            PinStore.set(digits)
            pin = ""; confirm = ""
            dismiss()

        case .manage:
            if PinStore.verify(digits) {
                stage = .change
                pin = ""; confirm = ""
            } else {
                error = zh ? "密码不对" : "Wrong PIN"
                pin = ""
            }
        }
    }
}
