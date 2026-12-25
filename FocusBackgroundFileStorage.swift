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
