import SwiftUI

private struct KeepsAwake: ViewModifier {
    private final class Owner {}

    @Environment(Session.self) private var session
    @State private var owner = Owner()
    let active: Bool

    func body(content: Content) -> some View {
        content
            .onChange(of: active) {
                KeepAwake.set(active, for: owner)
                if active { session.lock() }
            }
            .onDisappear { KeepAwake.set(false, for: owner) }
    }
}

extension View {
    func keepsAwake(while active: Bool) -> some View {
        modifier(KeepsAwake(active: active))
    }

    func runsWhileVisible(start: @escaping () -> Void = {}, stop: @escaping () -> Void) -> some View {
        onAppear(perform: start)
            .onDisappear(perform: stop)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in stop() }
    }
}

struct LargeActionLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).accessibilityHidden(true)
            Text(title).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .font(.title2.bold())
        .foregroundStyle(.white)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 88)
    }
}

extension AppLocale {
    func decimal(_ value: Double, fraction: ClosedRange<Int> = 0 ... 0) -> String {
        let scale = pow(10, Double(fraction.upperBound))
        return ((value * scale).rounded() / scale + 0).formatted(.number.grouping(.never).precision(.fractionLength(fraction)).locale(locale))
    }
}
