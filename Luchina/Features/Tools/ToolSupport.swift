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
                // Without Auto-Lock, an open plan would stay open on an unattended iPhone.
                if active { session.lock() }
            }
            .onDisappear { KeepAwake.set(false, for: owner) }
    }
}

extension View {
    /// Holds off Auto-Lock, which would stop the tool, and locks the private plan.
    func keepsAwake(while active: Bool) -> some View {
        modifier(KeepsAwake(active: active))
    }

    /// Stops the hardware when the user leaves the screen or the app.
    func runsWhileVisible(start: @escaping () -> Void = {}, stop: @escaping () -> Void) -> some View {
        onAppear(perform: start)
            .onDisappear(perform: stop)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in stop() }
    }
}

/// A large action. A Label in a form clips large text and hides its symbol on the filled button.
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
        // Adding zero removes the sign of a value that rounds to zero.
        let scale = pow(10, Double(fraction.upperBound))
        return ((value * scale).rounded() / scale + 0).formatted(.number.grouping(.never).precision(.fractionLength(fraction)).locale(locale))
    }
}
