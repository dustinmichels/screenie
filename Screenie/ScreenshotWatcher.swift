import Foundation
import UniformTypeIdentifiers

/// Finds screenshots in one folder.
///
/// Primary source is Spotlight (`NSMetadataQuery` on `kMDItemIsScreenCapture`). Because
/// Spotlight may be disabled or lag seconds behind a new file, a kqueue `DispatchSource` on
/// the folder also rescans its direct children on every entry add/remove/rename, keeping
/// files that carry the `kMDItemIsScreenCapture` xattr. Both sources are merged; the scan is
/// authoritative for direct children, the query adds anything deeper. Neither costs CPU idle.
/// Screen recordings are left out (see `isRecording`).
///
/// Main-thread only: `NSMetadataQuery` runs on the run loop it was started from.
final class ScreenshotWatcher {
    let folder: URL

    /// Maximum number of items kept; only the newest are read from each source.
    let limit: Int

    /// Called on the main thread with the newest `limit` items, newest first, whenever the
    /// merged list changes.
    var onChange: (([Screenshot]) -> Void)?

    private(set) var items: [Screenshot] = []

    /// True while the folder can't be listed for lack of permission: a denied (or not yet
    /// answered) Desktop/Documents/Downloads privacy prompt, or POSIX permissions.
    private(set) var isAccessDenied = false

    /// Called on the main thread when `isAccessDenied` changes.
    var onAccessChange: ((Bool) -> Void)?

    private let query = NSMetadataQuery()
    /// `folder.path` plus a trailing slash, for the in-scope check on query results.
    private let folderPrefix: String
    private var observers: [NSObjectProtocol] = []
    private var folderSource: DispatchSourceFileSystemObject?
    private var followUpScan: DispatchWorkItem?
    private var queryItems: [Screenshot] = []
    private var scanItems: [Screenshot] = []

    private static let screenCaptureXattr = "com.apple.metadata:kMDItemIsScreenCapture"

    init(folder: URL, limit: Int = 50) {
        self.folder = folder
        self.limit = limit
        folderPrefix = folder.path.hasSuffix("/") ? folder.path : folder.path + "/"
        query.predicate = NSPredicate(format: "kMDItemIsScreenCapture == 1")
        query.searchScopes = [folder]
        query.sortDescriptors = [NSSortDescriptor(key: "kMDItemContentCreationDate", ascending: false)]

        // The query keeps its results sorted and current, so both notifications rebuild
        // from it; the update's added/removed/changed userInfo is not needed.
        for name in [Notification.Name.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate] {
            observers.append(
                NotificationCenter.default.addObserver(
                    forName: name, object: query, queue: .main
                ) { [weak self] _ in self?.reloadQuery() })
        }
    }

    deinit {
        stop()
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    func start() {
        query.start()
        watchFolder()
        rescanFolder()
    }

    func stop() {
        query.stop()
        folderSource?.cancel()
        folderSource = nil
        followUpScan?.cancel()
        followUpScan = nil
    }

    /// Drops `urls` from both sources and publishes once, for files the app itself removed;
    /// the directory event or Spotlight update that follows then changes nothing.
    func remove(_ urls: [URL]) {
        let paths = Set(urls.map(\.path))
        queryItems.removeAll { paths.contains($0.url.path) }
        scanItems.removeAll { paths.contains($0.url.path) }
        publish()
    }

    /// Retries a folder that couldn't be read or watched, e.g. after the user allowed access in
    /// System Settings or created a missing folder. No-op while access and watching work.
    func retryAccess() {
        guard isAccessDenied || folderSource == nil else { return }
        watchFolder()
        rescanFolder()
    }

    // MARK: Spotlight

    private func reloadQuery() {
        query.disableUpdates()
        defer { query.enableUpdates() }

        // Read lazily so skipped dot-files don't eat into the limit. Spotlight ignores a scope
        // it can't read (privacy denial, missing folder) and searches the whole disk instead,
        // so results outside `folder` are dropped.
        queryItems = Array(
            (0..<query.resultCount).lazy.compactMap { index -> Screenshot? in
                guard let result = self.query.result(at: index) as? NSMetadataItem,
                    let path = result.value(forAttribute: NSMetadataItemPathKey) as? String,
                    path.hasPrefix(self.folderPrefix),
                    !Self.isHidden(relativePath: path.dropFirst(self.folderPrefix.count))
                else { return nil }
                // Explicit `isDirectory` skips the stat `URL(fileURLWithPath:)` does per result.
                let url = URL(fileURLWithPath: path, isDirectory: false)
                guard !Self.isRecording(url) else { return nil }
                let createdAt = result.value(forAttribute: "kMDItemContentCreationDate") as? Date ?? .distantPast
                let modifiedAt = result.value(forAttribute: "kMDItemContentModificationDate") as? Date ?? createdAt
                return Screenshot(url: url, createdAt: createdAt, modifiedAt: modifiedAt)
            }.prefix(limit))
        publish()
    }

    // MARK: Folder fallback

    private func watchFolder() {
        guard folderSource == nil else { return }
        let fd = open(folder.path, O_EVTONLY)
        guard fd >= 0 else { return }
        // `.write` on a directory fires when entries are added, removed, or renamed.
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd, eventMask: [.write, .delete, .rename], queue: .main
        )
        source.setEventHandler { [weak self] in
            guard let self, let source = folderSource else { return }
            // The folder itself was deleted or moved: the descriptor no longer names `folder`.
            // Dropping the source lets `retryAccess()` watch a folder recreated at the path.
            if !source.data.isDisjoint(with: [.delete, .rename]) {
                source.cancel()
                folderSource = nil
            }
            folderDidChange()
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        folderSource = source
    }

    /// Rescans now, then once more shortly after the last event: copy-style writers create the
    /// file before setting its xattrs, which fires no further directory event.
    private func folderDidChange() {
        rescanFolder()
        followUpScan?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.rescanFolder() }
        followUpScan = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private func rescanFolder() {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .creationDateKey, .contentModificationDateKey]
        // The first listing of a TCC-protected folder (Desktop, Documents, Downloads) shows the
        // privacy prompt; a denial then fails with `fileReadNoPermission` (POSIX EPERM).
        let contents: [URL]
        do {
            contents = try FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles
            )
            setAccessDenied(false)
        } catch {
            setAccessDenied((error as? CocoaError)?.code == .fileReadNoPermission)
            contents = []
        }
        let found = contents.compactMap { url -> Screenshot? in
            guard let values = try? url.resourceValues(forKeys: keys),
                values.isRegularFile == true,
                // Cheap xattr miss rules out most files before the UTType lookup.
                Self.isScreenCapture(url),
                !Self.isRecording(url)
            else { return nil }
            let createdAt = values.creationDate ?? .distantPast
            return Screenshot(url: url, createdAt: createdAt, modifiedAt: values.contentModificationDate ?? createdAt)
        }
        scanItems = Array(found.sorted { $0.createdAt > $1.createdAt }.prefix(limit))
        publish()
    }

    private func setAccessDenied(_ denied: Bool) {
        guard denied != isAccessDenied else { return }
        isAccessDenied = denied
        onAccessChange?(denied)
    }

    /// True if any component of a path relative to `folder` is hidden, like the folder scan's
    /// `.skipsHiddenFiles`: macOS writes `.Screenshot …` first and renames it once the capture is
    /// finished, and a folder like `~` holds `.Trash`, where trashed screenshots would reappear.
    private static func isHidden(relativePath: Substring) -> Bool {
        relativePath.hasPrefix(".") || relativePath.contains("/.")
    }

    /// Screen recordings (`.mov` from ⌘⇧5) are deliberately not listed: thumbnails, copy, and the
    /// popover are built for still images. Decided by file extension, so it costs no file I/O.
    private static func isRecording(_ url: URL) -> Bool {
        UTType(filenameExtension: url.pathExtension)?.conforms(to: .audiovisualContent) ?? false
    }

    /// Reads the bplist-encoded boolean macOS stores in the `kMDItemIsScreenCapture` xattr
    /// (42 bytes). One `getxattr` into a stack buffer: this runs for every file on each scan.
    private static func isScreenCapture(_ url: URL) -> Bool {
        url.withUnsafeFileSystemRepresentation { path -> Bool in
            guard let path else { return false }
            return withUnsafeTemporaryAllocation(of: UInt8.self, capacity: 64) { buffer -> Bool in
                let size = getxattr(path, screenCaptureXattr, buffer.baseAddress, buffer.count, 0, 0)
                // Missing, or too large (ERANGE) to be an encoded boolean.
                guard size > 0 else { return false }
                let data = Data(buffer.prefix(size))
                return (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? Bool == true
            }
        }
    }

    // MARK: Merge

    private func publish() {
        // Prefer Spotlight's content creation date where both sources agree, but the later
        // modification date: Spotlight reindexes an edited file seconds after the scan sees it.
        let fromQuery = Dictionary(queryItems.map { ($0.url.path, $0) }, uniquingKeysWith: { first, _ in first })
        var merged = scanItems.map { scanned in
            guard let queried = fromQuery[scanned.url.path] else { return scanned }
            return Screenshot(
                url: queried.url, createdAt: queried.createdAt,
                modifiedAt: max(queried.modifiedAt, scanned.modifiedAt)
            )
        }
        let folderPath = folder.path
        merged += queryItems.filter { $0.url.deletingLastPathComponent().path != folderPath }
        merged.sort { $0.createdAt > $1.createdAt }
        let items = Array(merged.prefix(limit))

        guard items != self.items else { return }
        self.items = items
        onChange?(items)
    }
}
