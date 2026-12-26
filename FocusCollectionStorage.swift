import Foundation
#if canImport(Darwin)
import Darwin
#endif

/// Recover independent, well-formed rows without silently replacing the
/// original when a legacy array contains a damaged or unknown record.
enum FocusCollectionStorage {
    private struct Row<Element: Decodable>: Decodable {
        let value: Element?
        init(from decoder: Decoder) throws {
            value = try? Element(from: decoder)
        }
    }

    static func read<Element: Decodable & Identifiable>(_ type: Element.Type, from source: String)
        -> (values: [Element], damaged: String?) {
        let decoder = JSONDecoder()
        guard let rows = try? decoder.decode([Row<Element>].self, from: Data(source.utf8)) else {
            return ([], source)
        }
        var seen = Set<Element.ID>()
        let values = rows.compactMap { row -> Element? in
            guard let value = row.value, seen.insert(value.id).inserted else { return nil }
            return value
        }
        return (values, values.count == rows.count ? nil : source)
    }

    /// Preserve the exact original bytes before the first replacement. Keep
    /// tasks and history independent, including across interrupted recoveries.
    static func preserve(_ source: String?, key: String, defaults: UserDefaults = .standard) -> Bool {
        guard let source else { return true }
        let bytes = Data(source.utf8)
        let base = key + ".unreadable.v1"
        var slot = base
        var index = 0
        while defaults.object(forKey: slot) != nil {
            if defaults.data(forKey: slot) == bytes { return true }
            index += 1
            slot = base + "." + String(index)
        }
        defaults.set(bytes, forKey: slot)
        return defaults.data(forKey: slot) == bytes
    }
}

/// The app owns focus history. Keep its authoritative collection in a
/// verified same-directory atomic file before acknowledging timer events.
/// A prior preference is only a migration source, never a fallback for a
/// locked or unreadable canonical file.
struct FocusRecordStore {
    static let legacyKey = "zilvzhong.v7.recordsJSON"
    static let taskLegacyKey = "focusclock.tasks.v1"
    private let directory: URL
    private let defaults: UserDefaults
    private let manager: FileManager
    let legacyPreferenceKey: String
    private let fileStem: String
    private let damagedStem: String

    var fileURL: URL { directory.appendingPathComponent(fileStem + ".json", isDirectory: false) }

    enum StorageError: Error {
        case invalidText
        case cannotVerifyWrite
        case incompleteExport
    }

    init(directory: URL, defaults: UserDefaults = .standard, manager: FileManager = .default,
         legacyPreferenceKey: String = FocusRecordStore.legacyKey,
         fileStem: String = "records-v1", damagedStem: String = "records-unreadable-v1") {
        self.directory = directory
        self.defaults = defaults
        self.manager = manager
        self.legacyPreferenceKey = legacyPreferenceKey
        self.fileStem = fileStem
        self.damagedStem = damagedStem
    }

    static func live() throws -> Self {
        let base = try FileManager.default.url(for: .applicationSupportDirectory,
                                             in: .userDomainMask, appropriateFor: nil, create: true)
        return Self(directory: base.appendingPathComponent("FocusPrivateRecords", isDirectory: true))
    }

    /// Task ownership is independent of historical records. Reuse the
    /// tested atomic replacement machinery with separate paths and keys.
    static func taskBoard() throws -> Self {
        let base = try FileManager.default.url(for: .applicationSupportDirectory,
                                             in: .userDomainMask, appropriateFor: nil, create: true)
        return Self(directory: base.appendingPathComponent("FocusPrivateTasks", isDirectory: true),
                    legacyPreferenceKey: Self.taskLegacyKey,
                    fileStem: "tasks-v1", damagedStem: "tasks-unreadable-v1")
    }

    func load<Element: Codable & Identifiable>(_ type: Element.Type) throws
        -> (values: [Element], damaged: String?) {
        try load(type, cleanRedundantStaging: true)
    }

    /// The actual user-triggered export is read-only. Do not export a
    /// partially recovered collection as a complete saved data copy, and
    /// do not migrate a legacy preference or clean files while preparing it.
    func verifiedValuesForExport<Element: Codable & Identifiable>(_ type: Element.Type) throws -> [Element] {
        let result = try load(type, cleanRedundantStaging: false)
        guard result.damaged == nil else { throw StorageError.incompleteExport }
        return result.values
    }

    private func load<Element: Codable & Identifiable>(_ type: Element.Type, cleanRedundantStaging: Bool) throws
        -> (values: [Element], damaged: String?) {
        let source: String
        var canonical: Data? = nil
        do {
            if !cleanRedundantStaging {
                // Export must not follow an ambiguous replacement path. A
                // genuine missing file may still use its existing preference.
                let folder = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                guard folder.isDirectory == true, folder.isSymbolicLink != true else { throw StorageError.invalidText }
                let properties = try fileURL.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                guard properties.isRegularFile == true, properties.isSymbolicLink != true else { throw StorageError.invalidText }
            }
            let bytes = try Data(contentsOf: fileURL)
            guard let text = String(data: bytes, encoding: .utf8) else { throw StorageError.invalidText }
            source = text
            canonical = bytes
        } catch {
            let ns = error as NSError
            guard ns.domain == NSCocoaErrorDomain &&
                  (ns.code == CocoaError.Code.fileReadNoSuchFile.rawValue ||
                   ns.code == CocoaError.Code.fileNoSuchFile.rawValue) else { throw error }
            if let legacy = defaults.object(forKey: legacyPreferenceKey) {
                guard let text = legacy as? String else { throw StorageError.invalidText }
                source = text
            } else {
                source = "[]"
            }
        }
        // A partially damaged UTF-8 collection is recoverable, but the
        // original must be preserved verbatim before any future replacement.
        let result = FocusCollectionStorage.read(type, from: source)
        if cleanRedundantStaging, result.damaged == nil, let canonical {
            removeRedundantStagingCopies(canonical: canonical)
        }
        return result
    }

    func save<Element: Codable & Identifiable>(_ values: [Element], preserving damaged: String?) throws {
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        try protect(directory)
        if let damaged { try preserveOriginal(Data(damaged.utf8)) }
        let bytes = try JSONEncoder().encode(values)
        try writeAtomically(bytes, to: fileURL)
        // The committed file now owns history. Do not keep a second legacy
        // preference which might resurrect deleted history on a later launch.
        defaults.removeObject(forKey: legacyPreferenceKey)
        // New history is already committed. Never make a successful
        // write look failed because optional duplicate cleanup is blocked.
        removeRedundantStagingCopies(canonical: bytes)
    }

    /// A previous process may have left its own atomic staging files.
    /// Delete only an exact byte-identical redundant copy of the current
    /// authoritative file, not a different potential recovery, malformed
    /// original, arbitrary filename, symlink or a directory.
    private func removeRedundantStagingCopies(canonical: Data) {
        guard let directoryProperties = try? directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
              directoryProperties.isDirectory == true, directoryProperties.isSymbolicLink != true,
              let properties = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
              properties.isRegularFile == true, properties.isSymbolicLink != true,
              let current = try? Data(contentsOf: fileURL), current == canonical,
              let files = try? manager.contentsOfDirectory(at: directory,
                  includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]) else { return }
        let prefix = ".pending-"
        for candidate in files {
            let name = candidate.lastPathComponent
            guard name.hasPrefix(prefix),
                  UUID(uuidString: String(name.dropFirst(prefix.count))) != nil,
                  let properties = try? candidate.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]),
                  properties.isRegularFile == true, properties.isSymbolicLink != true,
                  properties.fileSize == canonical.count,
                  let bytes = try? Data(contentsOf: candidate), bytes == canonical else { continue }
            // This path is owned solely by the app's serialized collection
            // writer; the Widget reads a different shared snapshot.
#if canImport(Darwin)
            // A path changed to a directory cannot recursively remove it.
            _ = candidate.path.withCString { Darwin.unlink($0) }
#endif
        }
    }

    private func preserveOriginal(_ bytes: Data) throws {
        var index = 0
        while true {
            let suffix = index == 0 ? "" : ".\(index)"
            let target = directory.appendingPathComponent(damagedStem + suffix + ".json")
            do {
                if try Data(contentsOf: target) == bytes { return }
                index += 1
            } catch {
                let ns = error as NSError
                guard ns.domain == NSCocoaErrorDomain && ns.code == CocoaError.Code.fileReadNoSuchFile.rawValue else { throw error }
                try writeAtomically(bytes, to: target)
                return
            }
        }
    }

    private func writeAtomically(_ bytes: Data, to destination: URL) throws {
        let temporary = directory.appendingPathComponent(".pending-" + UUID().uuidString)
        defer { try? manager.removeItem(at: temporary) }
#if os(iOS)
        try bytes.write(to: temporary, options: [.withoutOverwriting, .completeFileProtectionUntilFirstUserAuthentication])
#else
        try bytes.write(to: temporary, options: .withoutOverwriting)
#endif
        try protect(temporary)
        guard try Data(contentsOf: temporary) == bytes else { throw StorageError.cannotVerifyWrite }
        let handle = try FileHandle(forWritingTo: temporary)
        do { try handle.synchronize(); try handle.close() }
        catch { try? handle.close(); throw error }
#if canImport(Darwin)
        let result = temporary.path.withCString { source in
            destination.path.withCString { target in Darwin.rename(source, target) }
        }
        guard result == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
#else
        throw StorageError.cannotVerifyWrite
#endif
    }

    private func protect(_ url: URL) throws {
#if os(iOS)
        // Maintain the existing backup policy for focus records rather than
        // silently opting a user's history out of device backups.
        try manager.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                  ofItemAtPath: url.path)
#endif
    }
}


/// An explicitly scoped, portable copy rather than a restorable full
/// backup. Its allowlist deliberately contains no stateRaw/readiness,
/// HealthKit, cognitive estimate, chat, photos, settings or service details.
/// The task/record text is user-created and is disclosed separately.
struct FocusPortableDataExport: Encodable {
    struct Session: Codable, Identifiable {
        let id: UUID
        let title: String
        let mode: String
        let durationSeconds: Int
        let colorHex: String
        let completedAt: Date
        let plannedSeconds: Int?
        let wasInterrupted: Bool?
        let taskID: UUID?
        let taskTitleSnapshot: String?
    }

    struct Task: Codable, Identifiable {
        let id: UUID
        let title: String
        // Older saved tasks may genuinely omit these properties. Preserve
        // absence instead of inventing e.g. a new createdAt on export.
        let category: String?
        let priority: String?
        let estimatedMinutes: Int?
        let dueDate: Date?
        let isCompleted: Bool?
        let createdAt: Date?
        let mode: String?
        let colorHex: String?
    }

    let schemaVersion = 1
    let dateEncoding = "unixMilliseconds"
    let exportedAt: Date
    let focusRecords: [Session]
    let tasks: [Task]

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .millisecondsSince1970
        return try encoder.encode(self)
    }
}
