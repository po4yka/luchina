import Foundation

/// Identifies the file of a background task. The system keeps this text while the app does not run.
struct PackageTask: Codable, Sendable {
    let id: String
    let version: Int
    let path: String
    let size: Int64

    init(_ manifest: PackageManifest, _ file: PackageManifest.File) {
        id = manifest.id
        version = manifest.version
        path = file.path
        size = file.size
    }

    init?(_ task: URLSessionTask) {
        guard let text = task.taskDescription, let value = try? JSONDecoder().decode(Self.self, from: Data(text.utf8)) else { return nil }
        self = value
    }

    var description: String? { (try? JSONEncoder().encode(self)).map { String(decoding: $0, as: UTF8.self) } }
}

/// Receives the files. The system deletes a file after `didFinishDownloadingTo`, so this type moves it immediately.
final class PackageTransfers: NSObject, URLSessionDownloadDelegate {
    enum Event: Sendable {
        case progress(PackageTask, Int64)
        case finished(PackageTask)
        /// Without an error, the system stopped the task because the user closed the app.
        case failed(PackageTask, PackageError?)
        case delivered(String)
    }

    private let folder: PackageFolder
    private let report: AsyncStream<Event>.Continuation

    init(folder: PackageFolder, report: AsyncStream<Event>.Continuation) {
        self.folder = folder
        self.report = report
    }

    private func accepted(_ task: URLSessionTask) -> Bool {
        (task.response as? HTTPURLResponse).map { [200, 206].contains($0.statusCode) } ?? true
    }

    func urlSession(_: URLSession, downloadTask task: URLSessionDownloadTask, didWriteData _: Int64,
                    totalBytesWritten written: Int64, totalBytesExpectedToWrite expected: Int64) {
        guard let file = PackageTask(task), accepted(task) else { return }
        if written > file.size || expected > file.size {
            report.yield(.failed(file, .damaged))
            task.cancel()
        } else {
            report.yield(.progress(file, written))
        }
    }

    func urlSession(_: URLSession, downloadTask task: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let file = PackageTask(task) else { return }
        guard accepted(task) else { report.yield(.failed(file, .server)); return }
        do {
            guard try FileManager.default.attributesOfItem(atPath: location.path)[.size] as? Int64 == file.size else {
                report.yield(.failed(file, .damaged))
                return
            }
            try folder.receive(location, id: file.id, version: file.version, path: file.path)
            report.yield(.finished(file))
        } catch {
            report.yield(.failed(file, .storage))
        }
    }

    func urlSession(_: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        guard let error = error as NSError?, let file = PackageTask(task) else { return }
        let isCancelled = error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled
        // The app itself also cancels tasks. Only a stop by the system has a reason.
        // `PackageStore` saves the data of its own stop. A second write here could keep a folder that a cancel deletes.
        if isCancelled, error.userInfo[NSURLErrorBackgroundTaskCancelledReasonKey] == nil { return }
        if let data = error.userInfo[NSURLSessionDownloadTaskResumeData] as? Data {
            folder.saveResume(data, id: file.id, version: file.version, path: file.path)
        }
        report.yield(.failed(file, isCancelled ? nil : PackageError(transfer: error)))
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        if let id = session.configuration.identifier { report.yield(.delivered(id)) }
    }
}

extension PackageError {
    init(transfer error: any Error) {
        self = switch (error as? URLError)?.code {
        case .notConnectedToInternet, .timedOut, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
             .callIsActive, .cannotFindHost, .dnsLookupFailed: .offline
        case .cannotWriteToFile, .cannotCreateFile, .cannotOpenFile, .cannotMoveFile, .cannotCloseFile, .cannotRemoveFile: .storage
        default: (error as? POSIXError)?.code == .ENOSPC ? .noSpace : .server
        }
    }
}
