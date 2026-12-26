import Foundation
#if canImport(Darwin)
import Darwin
#endif

/// The local history model owns its stable ID and private routing provenance.
/// Neither is required by, or sent to, the AI provider.
struct MoriChatMessage: Codable, Identifiable, Equatable {
    let id: UUID
    let role: String
    let content: String
    let localOnly: Bool
    /// Canonical, consented HTTPS endpoint for online content. Earlier
    /// unmarked history remains readable locally, but cannot be forwarded
    /// silently because its original recipient is unknown.
    let recipientEndpoint: String?

    init(role: String, content: String, localOnly: Bool = false,
         recipientEndpoint: String? = nil, id: UUID = UUID()) {
        self.id = id
        self.role = role
        self.content = content
        self.localOnly = localOnly
        self.recipientEndpoint = localOnly ? nil : recipientEndpoint
    }

    enum CodingKeys: String, CodingKey { case id, role, content, localOnly, recipientEndpoint }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        role = try c.decode(String.self, forKey: .role)
        content = try c.decode(String.self, forKey: .content)
        let local = try c.decodeIfPresent(Bool.self, forKey: .localOnly) ?? false
        localOnly = local
        recipientEndpoint = local ? nil : (try c.decodeIfPresent(String.self, forKey: .recipientEndpoint))
    }
}

/// Actual protected device-local storage. A successfully decoded canonical
/// file wins even if a previous migration was interrupted before dropping its
/// duplicate legacy preference. A missing file and a read failure are distinct.
struct MoriConversationStore {
    static let legacyKey = "mori.chat.conversation.v1"
    private let directory: URL
    private let defaults: UserDefaults
    private let manager: FileManager
    private let synchronizeReplacement: (URL) throws -> Void
    private let removeStaging: (URL) throws -> Void
    var fileURL: URL { directory.appendingPathComponent("conversation-v2.json", isDirectory: false) }

    enum StorageError: Error {
        case malformedLegacy
        case cannotVerifyWrite
        case cannotProtectFile
        case cannotVerifyStaging
    }

    enum ClearOutcome: Equatable { case complete, cleanupUnconfirmed }

    init(directory: URL, defaults: UserDefaults = .standard, manager: FileManager = .default,
         synchronizeReplacement: ((URL) throws -> Void)? = nil,
         removeStaging: ((URL) throws -> Void)? = nil) {
        self.directory = directory
        self.defaults = defaults
        self.manager = manager
        self.synchronizeReplacement = synchronizeReplacement ?? Self.synchronizeFile
        self.removeStaging = removeStaging ?? Self.unlinkStaging
    }

    static func live() throws -> MoriConversationStore {
        let base = try FileManager.default.url(for: .applicationSupportDirectory,
                                              in: .userDomainMask, appropriateFor: nil, create: true)
        return MoriConversationStore(directory: base.appendingPathComponent("MoriPrivateHistory", isDirectory: true))
    }

    func load() throws -> [MoriChatMessage] {
        let canonical: Data
        do {
            canonical = try Data(contentsOf: fileURL)
        } catch {
            let ns = error as NSError
            // Do not fall back on a corrupt, locked or permission-denied
            // canonical file: doing so could revive a previously cleared log.
            guard ns.domain == NSCocoaErrorDomain && ns.code == CocoaError.Code.fileReadNoSuchFile.rawValue else { throw error }
            guard let legacy = defaults.object(forKey: Self.legacyKey) else { return [] }
            guard let json = legacy as? String, let bytes = json.data(using: .utf8) else {
                throw StorageError.malformedLegacy
            }
            let messages = try JSONDecoder().decode([MoriChatMessage].self, from: bytes)
            // Only a fully checked protected atomic commit may remove the
            // old duplicate. Decode or write failure leaves it untouched.
            try save(messages)
            return messages
        }
        let messages = try JSONDecoder().decode([MoriChatMessage].self, from: canonical)
        try prepareDirectory()
        try protect(fileURL)
        defaults.removeObject(forKey: Self.legacyKey)
        // A complete verified canonical file may prove an exact copy
        // redundant. An interrupted *different* staging file may contain
        // unique recovery evidence; do not silently discard that content.
        removeRedundantStagingCopies(canonical: canonical)
        return messages
    }

    func save(_ messages: [MoriChatMessage]) throws {
        try prepareDirectory()
        let bytes = try JSONEncoder().encode(messages)
        // Prepare and verify the private replacement in the same directory,
        // entirely before the atomic rename. Failure never removes the old file.
        let temporary = directory.appendingPathComponent(".pending-" + UUID().uuidString, isDirectory: false)
        defer { try? Self.unlinkStaging(temporary) }
#if os(iOS)
        try bytes.write(to: temporary, options: [.withoutOverwriting, .completeFileProtectionUntilFirstUserAuthentication])
#else
        try bytes.write(to: temporary, options: .withoutOverwriting)
#endif
        try protect(temporary)
        guard try Data(contentsOf: temporary) == bytes else { throw StorageError.cannotVerifyWrite }
        // Surface a real synchronization failure before replacing the last
        // verified history, and before the caller accepts the new message.
        // This is a file-data synchronization step, not a power-loss promise.
        try synchronizeReplacement(temporary)
#if canImport(Darwin)
        // POSIX same-directory rename atomically replaces the destination
        // and preserves the already-set protection and resource attributes.
        let status = temporary.path.withCString { source in
            fileURL.path.withCString { destination in Darwin.rename(source, destination) }
        }
        guard status == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
#else
        // The actual product and its Foundation host check use Darwin.
        throw StorageError.cannotVerifyWrite
#endif
        // At this point the verified file has been atomically committed.
        // Even if preferences are interrupted, the canonical file wins.
        defaults.removeObject(forKey: Self.legacyKey)
        // This cleanup happens after successful commit and is opportunistic;
        // a cleanup failure must never make a committed save look rolled back.
        removeRedundantStagingCopies(canonical: bytes)
    }

    /// Explicit clear, never a normal read/save, is permission to discard
    /// the store's own distinct staging contents as well. Preflight every
    /// reserved name before touching any; an unknown directory/link/name
    /// is not a verified app file. Commit the authoritative empty file
    /// only after this verified removal phase has succeeded.
    @discardableResult
    func clear() throws -> ClearOutcome {
        try prepareDirectory()
        let staging = try verifiedStagingForClear()
        for file in staging {
            guard isOwnedRegularStaging(file) else { throw StorageError.cannotVerifyStaging }
            try removeStaging(file)
        }
        guard try verifiedStagingForClear().isEmpty else { throw StorageError.cannotVerifyStaging }
        try save([])
        // The empty canonical has committed. If something arrived after
        // the preflight, distinguish incomplete cleanup from failed commit:
        // the caller must not restore old visible messages to the file.
        guard defaults.object(forKey: Self.legacyKey) == nil,
              let remaining = try? verifiedStagingForClear(), remaining.isEmpty else {
            return .cleanupUnconfirmed
        }
        return .complete
    }

    private func reservedStagingFiles() throws -> [URL] {
        let files = try manager.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        return files.filter { $0.lastPathComponent.hasPrefix(".pending-") }
    }

    private func isOwnedRegularStaging(_ file: URL) -> Bool {
        let prefix = ".pending-"
        let name = file.lastPathComponent
        guard name.hasPrefix(prefix), UUID(uuidString: String(name.dropFirst(prefix.count))) != nil,
              let values = try? file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
              values.isRegularFile == true, values.isSymbolicLink != true else { return false }
        return true
    }

    private func verifiedStagingForClear() throws -> [URL] {
        let staging = try reservedStagingFiles()
        guard staging.allSatisfy({ isOwnedRegularStaging($0) }) else { throw StorageError.cannotVerifyStaging }
        return staging
    }

    private func removeRedundantStagingCopies(canonical: Data) {
        guard let properties = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
              properties.isRegularFile == true, properties.isSymbolicLink != true,
              let current = try? Data(contentsOf: fileURL), current == canonical,
              let staging = try? reservedStagingFiles() else { return }
        for file in staging where isOwnedRegularStaging(file) {
            guard let values = try? file.resourceValues(forKeys: [.fileSizeKey]),
                  values.fileSize == canonical.count,
                  let bytes = try? Data(contentsOf: file), bytes == canonical,
                  isOwnedRegularStaging(file) else { continue }
            try? removeStaging(file)
        }
    }

    private static func unlinkStaging(_ url: URL) throws {
#if canImport(Darwin)
        // Non-recursive unlink, even if a file type changes after the
        // verification. Never recursively delete a replacement directory.
        guard url.path.withCString({ Darwin.unlink($0) }) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
#else
        throw StorageError.cannotVerifyStaging
#endif
    }

    private static func synchronizeFile(_ url: URL) throws {
        let handle = try FileHandle(forWritingTo: url)
        do { try handle.synchronize(); try handle.close() }
        catch { try? handle.close(); throw error }
    }

    private func prepareDirectory() throws {
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let values = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isDirectory == true, values.isSymbolicLink != true else { throw StorageError.cannotProtectFile }
        try protect(directory)
    }

    private func protect(_ url: URL) throws {
#if os(iOS)
        // Accessible to accepted background replies after first device
        // unlock, encrypted at rest by iOS Data Protection. The directory
        // and each new same-directory replacement are excluded from backup.
        try manager.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                  ofItemAtPath: url.path)
        var target = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try target.setResourceValues(values)
        guard try target.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true else {
            throw StorageError.cannotProtectFile
        }
#endif
    }
}

/// Tiny pure policy shared by the actual composer and non-rendering host
/// check. Transient unmeasured geometry or visual exit must not disrupt it.
enum MoriDockRecovery: Equatable {
    case none, cancelDrag, restoreBottom

    static func resolve(live: Bool, measured: Bool, hasRoom: Bool,
                        parked: Bool, dragging: Bool) -> MoriDockRecovery {
        guard live, measured, !hasRoom else { return .none }
        if parked { return .restoreBottom }
        if dragging { return .cancelDrag }
        return .none
    }
}
