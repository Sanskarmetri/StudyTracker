import Foundation
import Darwin

/// Watches a directory for file changes. Watching the directory (instead of the file)
/// survives atomic writes, which replace the file via rename.
final class DirectoryWatcher {
    private var source: DispatchSourceFileSystemObject?
    private let queue = DispatchQueue(label: "com.sanskarmetri.studytracker.directory-watcher")
    private let onChange: () -> Void

    init?(directoryURL: URL, onChange: @escaping () -> Void) {
        self.onChange = onChange
        let descriptor = open(directoryURL.path, O_EVTONLY)
        guard descriptor >= 0 else { return nil }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.write, .rename, .delete, .attrib, .extend],
            queue: queue
        )
        source.setEventHandler { [weak self] in
            self?.onChange()
        }
        source.setCancelHandler {
            close(descriptor)
        }
        source.resume()
        self.source = source
    }

    deinit {
        source?.cancel()
    }
}
