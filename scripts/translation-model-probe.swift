import Foundation

@main
struct TranslationModelProbe {
    struct Sample: Decodable {
        let id: String
        let ka: String
        let en: String
        let ru: String
    }

    struct Output: Encodable {
        let id: String
        let model: String
        let source: String
        let target: String
        let milliseconds: Int
        let text: String
    }

    static func main() async throws {
        guard CommandLine.arguments.count >= 3 else { throw TranslationFailure.invalid }
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let corpus = try JSONDecoder().decode([Sample].self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2])))
        let ids = Set(CommandLine.arguments.dropFirst(3))
        let samples = corpus.filter { ids.isEmpty || ids.contains($0.id) }
        guard !samples.isEmpty, ids.isSubset(of: Set(samples.map(\.id))) else { throw TranslationFailure.invalid }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var english = [String: String]()
        for model in [TravelModel.tbilisi, .madlad, .translategemma] {
            let package = root.appending(path: model.id)
            let files = package.appending(path: "files")
            let data = try Data(contentsOf: package.appending(path: "manifest.json"))
            guard var manifest = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw PackageError.invalid }
            var entries = [PackageManifest.File]()
            for url in try FileManager.default.contentsOfDirectory(at: files, includingPropertiesForKeys: nil) {
                let hash = try packageHash(url)
                entries.append(.init(path: url.lastPathComponent, size: hash.size, sha256: hash.sha256))
            }
            manifest["size"] = entries.reduce(Int64(0)) { $0 + $1.size }
            manifest["files"] = try JSONSerialization.jsonObject(with: encoder.encode(entries))
            let checked = try PackageManifest.read(JSONSerialization.data(withJSONObject: manifest), app: "0.10.0")
            guard checked.id == model.id else { throw PackageError.invalid }
            for sample in samples {
                let target = model == .tbilisi ? "en" : "ru"
                var inputs = [("ka", sample.ka, target)]
                if let pivot = english[sample.id] { inputs += [("en", pivot, "ru"), ("ru", sample.ru, "ka")] }
                for (source, input, destination) in inputs {
                    let start = Date()
                    let result = try await TravelInference.shared.translate(input, from: source, to: destination, model: model, folder: files)
                    if model == .tbilisi { english[sample.id] = result }
                    let row = Output(id: sample.id, model: model.id, source: source, target: destination,
                                     milliseconds: Int(-start.timeIntervalSinceNow * 1000), text: result)
                    print(String(decoding: try encoder.encode(row), as: UTF8.self))
                }
            }
        }
    }
}
