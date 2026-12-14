import Foundation

/// One screenshot file. Identified by its file URL; holds no image data.
struct Screenshot: Identifiable, Equatable {
    let url: URL
    let createdAt: Date
    /// Last content change; a new value means the cached thumbnail is stale (e.g. edited in Preview).
    let modifiedAt: Date

    var id: URL { url }
}
