import SwiftUI

/// 首次授权引导：说明为什么要辅助功能权限、怎么给；权限到位后自动变成「已就绪」。
struct OnboardingView: View {
    let isTrusted: Bool
    let onOpenSettings: () -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage ?? NSImage())
                    .resizable()
                    .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("onboarding.title"))
                        .font(.title2.weight(.semibold))
                    Text(L10n.text("onboarding.subtitle"))
                        .foregroundStyle(.secondary)
                }
            }

            if isTrusted {
                Label(L10n.text("onboarding.ready"), systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.headline)
                Text(L10n.text("onboarding.readyDetail"))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(L10n.text("onboarding.why"))
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 8) {
                    step(1, L10n.text("onboarding.step1"))
                    step(2, L10n.text("onboarding.step2"))
                    step(3, L10n.text("onboarding.step3"))
                }
                Label(L10n.text("onboarding.waiting"), systemImage: "hourglass")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                if isTrusted {
                    Button(L10n.text("onboarding.done"), action: onDone)
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button(L10n.text("onboarding.later"), action: onDone)
                    Button(L10n.text("onboarding.openSettings"), action: onOpenSettings)
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .frame(width: 18, height: 18)
                .background(Circle().fill(Color.accentColor.opacity(0.2)))
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
