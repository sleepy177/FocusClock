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
    var fileURL: URL { directory.appendingPathComponent("conversation-v2.json", isDirectory: false) }

    enum StorageError: Error {
        case malformedLegacy
        case cannotVerifyWrite
        case cannotProtectFile
    }

    init(directory: URL, defaults: UserDefaults = .standard, manager: FileManager = .default,
         synchronizeReplacement: ((URL) throws -> Void)? = nil) {
        self.directory = directory
        self.defaults = defaults
        self.manager = manager
        self.synchronizeReplacement = synchronizeReplacement ?? Self.synchronizeFile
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
        // A verified authoritative file has won. Interrupted, uncommitted
        // staging copies can otherwise retain old private messages forever.
        // Never remove them on a corrupt/unreadable canonical load; only
        // the single app owner uses this private store, not the widget.
        try? removeAbandonedStagingCopies()
        return messages
    }

    func save(_ messages: [MoriChatMessage]) throws {
        try prepareDirectory()
        let bytes = try JSONEncoder().encode(messages)
        // Prepare and verify the private replacement in the same directory,
        // entirely before the atomic rename. Failure never removes the old file.
        let temporary = directory.appendingPathComponent(".pending-" + UUID().uuidString, isDirectory: false)
        defer { try? manager.removeItem(at: temporary) }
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
        try? removeAbandonedStagingCopies()
    }

    /// Explicit clear writes an authoritative empty file, not an absence
    /// that could cause migration to resurrect the old preference.
    func clear() throws {
        try prepareDirectory()
        // On a confirmed deletion, remove any abandoned private staging
        // copies from interrupted writes as well. Only our own prefix is
        // eligible, never other application data.
        try removeAbandonedStagingCopies()
        try save([])
    }

    private func removeAbandonedStagingCopies() throws {
        // Only this store's reserved temporary-write prefix in its dedicated
        // directory; the authoritative file and unrelated app data stay.
        let staging = try manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        for file in staging where file.lastPathComponent.hasPrefix(".pending-") {
            try manager.removeItem(at: file)
        }
    }

    private static func synchronizeFile(_ url: URL) throws {
        let handle = try FileHandle(forWritingTo: url)
        do { try handle.synchronize(); try handle.close() }
        catch { try? handle.close(); throw error }
    }

    private func prepareDirectory() throws {
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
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
