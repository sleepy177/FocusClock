import Foundation

/// Only a known app-generated background filename may be removed. A
/// failed read/removal is not evidence of deletion; do not unlink its index.
enum FocusBackgroundFileStorage {
    static func ownedImageURL(filename: String, directory: URL) -> URL? {
        let prefix = "zilvzhong_bg_", suffix = ".jpg"
        guard filename.hasPrefix(prefix), filename.hasSuffix(suffix),
              UUID(uuidString: String(filename.dropFirst(prefix.count).dropLast(suffix.count))) != nil
              else { return nil }
        return directory.appendingPathComponent(filename, isDirectory: false)
    }

    static func removeOwnedImage(filename: String, directory: URL,
                                 manager: FileManager = .default) -> Bool {
        guard let url = ownedImageURL(filename: filename, directory: directory) else { return false }
        do {
            let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            // Never recursively remove a directory or a symlink in place of
            // an image. Keep its index until the actual problem is resolved.
            guard values.isRegularFile == true, values.isSymbolicLink != true else { return false }
            try manager.removeItem(at: url)
            return true
        } catch {
            let error = error as NSError
            // FileManager distinguishes known absence from other read/write
            // failures. Do not use fileExists(false) to infer absence.
            return error.domain == NSCocoaErrorDomain &&
                (error.code == CocoaError.Code.fileNoSuchFile.rawValue ||
                 error.code == CocoaError.Code.fileReadNoSuchFile.rawValue)
        }
    }
}

/// True pixel bounds, not UIKit points multiplied by the screen's scale.
/// One selected background can use near native phone/tablet detail; all
/// gallery previews remain small and the imported compressed file is bounded.
enum FocusBackgroundPhotoBudget {
    static let maximumActivePixels = 2_880
    static let maximumThumbnailPixels = 320
    static let maximumThumbnailCount = 8
    static let maximumSourceBytes = 200 * 1_024 * 1_024
    static let maximumSourcePixelCount = 96_000_000
    static let maximumSourceDimension = 65_536
    static let maximumEncodedBytes = 24 * 1_024 * 1_024

    static func permitsSource(width: Int, height: Int) -> Bool {
        guard width > 0, height > 0, width <= maximumSourceDimension, height <= maximumSourceDimension else { return false }
        // Division avoids multiplying arbitrary corrupt image metadata.
        return width <= maximumSourcePixelCount / height
    }

    static func permitsSourceBytes(_ bytes: Int) -> Bool {
        bytes > 0 && bytes <= maximumSourceBytes
    }

    static func permitsOutput(width: Int, height: Int, limit: Int) -> Bool {
        width > 0 && height > 0 && limit > 0 && max(width, height) <= limit
    }

    static func targetPixelSize(width: Int, height: Int, limit: Int) -> Int? {
        guard permitsSource(width: width, height: height), limit > 0 else { return nil }
        return min(max(width, height), limit)
    }
}

/// Local-only generation for selected-photo loads, and permanent
/// process-local invalidation of a known physically removed file's ID.
/// A failed index commit may preserve a retryable row, but can never give
/// a late thumbnail/active-image callback permission to display deleted data.
struct FocusBackgroundPhotoLoadGate {
    struct Selection: Equatable {
        let id: String
        let filename: String
        let generation: UUID
    }

    private(set) var selection: Selection?
    private(set) var removedIDs: Set<String> = []

    mutating func beginSelection(id: String, filename: String) -> Selection? {
        guard !removedIDs.contains(id) else { return nil }
        let request = Selection(id: id, filename: filename, generation: UUID())
        selection = request
        return request
    }

    mutating func cancelSelection() { selection = nil }

    func canAcceptSelection(_ request: Selection, currentFilename: String?) -> Bool {
        selection == request && canAcceptThumbnail(id: request.id, filename: request.filename,
                                                    currentFilename: currentFilename)
    }

    func canAcceptThumbnail(id: String, filename: String, currentFilename: String?) -> Bool {
        !removedIDs.contains(id) && currentFilename == filename
    }

    mutating func markFileRemoved(id: String) {
        removedIDs.insert(id)
        if selection?.id == id { selection = nil }
    }
}
