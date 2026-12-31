import MessageUI
import SwiftUI

struct MessageComposer: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let text: String
    var recipients: [String] = []
    var completion: (@MainActor (MessageComposeResult) -> Void)?
    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss, completion: completion) }
    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.messageComposeDelegate = context.coordinator
        controller.body = text
        controller.recipients = recipients
        return controller
    }

    func updateUIViewController(_: MFMessageComposeViewController, context _: Context) {}

    @MainActor final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        let dismiss: DismissAction
        private var completion: (@MainActor (MessageComposeResult) -> Void)?
        init(dismiss: DismissAction, completion: (@MainActor (MessageComposeResult) -> Void)?) {
            self.dismiss = dismiss
            self.completion = completion
        }

        nonisolated func messageComposeViewController(_: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            Task { @MainActor in
                let callback = completion
                completion = nil
                callback?(result)
                dismiss()
            }
        }
    }
}
