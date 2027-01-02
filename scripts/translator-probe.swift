import Foundation
import Translation

@main
struct TranslatorProbe {
    static func main() async throws {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments == ["apple"] {
            for language in ["en", "ru"] {
                let status = await LanguageAvailability().status(from: .init(identifier: "ka"), to: .init(identifier: language))
                print("ka-\(language) \(status)")
            }
            return
        }
        guard arguments.count == 1 else { throw CocoaError(.fileNoSuchFile) }
        let folder = URL(filePath: arguments[0], directoryHint: .isDirectory)
        let weights = folder.appending(path: "weights.bin")
        let vocabulary = folder.appending(path: "vocabulary.json")
        while let text = readLine() {
            let translation = try await Opus.shared.translate(text, weights: weights, vocabulary: vocabulary)
            FileHandle.standardOutput.write(try JSONEncoder().encode(translation) + Data([10]))
        }
    }
}
