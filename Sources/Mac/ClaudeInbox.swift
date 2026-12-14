import Foundation

/// Lets Claude manage the plan while the app runs. The MCP server in `mcp/` drops each request
/// as a file into `claude/requests` beside the data; the answer goes to `claude/replies` under
/// the same name. Files, not a network port: only what can already reach the app's own data
/// can ask.
@MainActor
final class ClaudeInbox {
    /// A request older than this was given up on by its sender (the app was not running).
    private static let patience: TimeInterval = 30

    private let store: DayStore
    private let requests: URL
    private let replies: URL
    private var source: DispatchSourceFileSystemObject?

    /// Off in unit tests, like iCloud.
    static func make(for store: DayStore) -> ClaudeInbox? {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              let folder = DayStore.defaultFileURL?.deletingLastPathComponent().appendingPathComponent("claude")
        else { return nil }
        return ClaudeInbox(store: store, folder: folder)
    }

    init(store: DayStore, folder: URL) {
        self.store = store
        requests = folder.appendingPathComponent("requests")
        replies = folder.appendingPathComponent("replies")
        for folder in [requests, replies] {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        let descriptor = open(requests.path, O_EVTONLY)
        guard descriptor >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write, queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.readRequests() }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        self.source = source
        readRequests()
    }

    deinit { source?.cancel() }

    private func readRequests() {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: requests, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        for file in files where file.pathExtension == "json" {
            defer { try? FileManager.default.removeItem(at: file) }
            let written = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
            guard let written, written.timeIntervalSinceNow > -Self.patience else { continue }
            let reply: ClaudeReply
            if let data = try? Data(contentsOf: file), let request = try? JSONDecoder().decode(ClaudeRequest.self, from: data) {
                reply = store.answer(request)
            } else {
                reply = ClaudeReply(error: "Worktide could not read the request.")
            }
            try? JSONEncoder().encode(reply).write(to: replies.appendingPathComponent(file.lastPathComponent), options: .atomic)
        }
    }
}
