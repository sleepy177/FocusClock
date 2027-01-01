import Foundation
import CloudKit

/// Transport only: callers must explicitly authorize synchronization and
/// persist pending changes before sending. Never accepts HealthKit samples.
actor FocusCloudSync {
    static let containerIdentifier = "iCloud.com.focusclock.user.app"
    struct HistoryPayload: Codable, Identifiable {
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

    enum SyncError: Error { case accountUnavailable, invalidPayload }
    private let container: CKContainer
    init(container: CKContainer = CKContainer(identifier: FocusCloudSync.containerIdentifier)) {
        self.container = container
    }

    func accountAvailable() async throws -> Bool {
        try await container.accountStatus() == .available
    }

    /// One immutable history row per UUID. Existing rows and tombstones
    /// are never overwritten by a stale upload.
    func uploadHistory(_ payload: HistoryPayload) async throws {
        guard try await accountAvailable() else { throw SyncError.accountUnavailable }
        let db = container.privateCloudDatabase
        let id = CKRecord.ID(recordName: "history-" + payload.id.uuidString.lowercased())
        do {
            _ = try await db.record(for: id)
            return
        } catch let error as CKError where error.code == .unknownItem {
            let row = CKRecord(recordType: "FocusHistory", recordID: id)
            row["payload"] = try JSONEncoder().encode(payload) as CKRecordValue
            row["deleted"] = NSNumber(value: false)
            do { _ = try await db.save(row) }
            catch let conflict as CKError where conflict.code == .serverRecordChanged {
                // Another device created the same UUID or tombstone first.
                _ = try await db.record(for: id)
            }
        }
    }

    /// Tombstones retain the UUID so an offline device cannot resurrect a deletion.
    func deleteHistory(_ id: UUID) async throws {
        guard try await accountAvailable() else { throw SyncError.accountUnavailable }
        let db = container.privateCloudDatabase
        let key = CKRecord.ID(recordName: "history-" + id.uuidString.lowercased())
        for _ in 0..<3 {
            let row: CKRecord
            do { row = try await db.record(for: key) }
            catch let error as CKError where error.code == .unknownItem {
                row = CKRecord(recordType: "FocusHistory", recordID: key)
            }
            row["deleted"] = NSNumber(value: true)
            row["payload"] = nil
            do { _ = try await db.save(row); return }
            catch let error as CKError where error.code == .serverRecordChanged { continue }
        }
        throw SyncError.invalidPayload
    }

    /// Fetch all pages. A failed row aborts the fetch rather than silently
    /// treating incomplete cloud history as an empty collection.
    func fetchHistory() async throws -> (rows: [HistoryPayload], deleted: Set<UUID>) {
        guard try await accountAvailable() else { throw SyncError.accountUnavailable }
        let db = container.privateCloudDatabase
        let query = CKQuery(recordType: "FocusHistory", predicate: NSPredicate(value: true))
        var page = try await db.records(matching: query)
        var rows: [HistoryPayload] = []
        var deleted = Set<UUID>()
        while true {
            for (_, result) in page.matchResults {
                let record = try result.get()
                if (record["deleted"] as? NSNumber)?.boolValue == true {
                    guard let id = UUID(uuidString: String(record.recordID.recordName.dropFirst("history-".count))) else { throw SyncError.invalidPayload }
                    deleted.insert(id)
                    continue
                }
                guard let data = record["payload"] as? Data else { throw SyncError.invalidPayload }
                rows.append(try JSONDecoder().decode(HistoryPayload.self, from: data))
            }
            guard let cursor = page.queryCursor else { break }
            page = try await db.records(continuingMatchFrom: cursor)
        }
        return (rows, deleted)
    }
}

 
/// Pure merge policy, independent of network and UI. Local health context
/// remains local; remote history is reconstructed from the explicit allowlist.
enum FocusCloudHistoryMerge {
    static func payload(_ row: SessionRecord) -> FocusCloudSync.HistoryPayload {
        .init(id: row.id, title: row.title, mode: row.mode.rawValue,
              durationSeconds: row.durationSeconds, colorHex: row.colorHex,
              completedAt: row.completedAt, plannedSeconds: row.plannedSeconds,
              wasInterrupted: row.wasInterrupted, taskID: row.taskID,
              taskTitleSnapshot: row.taskTitleSnapshot)
    }

    static func merge(local: [SessionRecord], remote: [FocusCloudSync.HistoryPayload],
                      deleted: Set<UUID>) throws -> [SessionRecord] {
        var seen = Set<UUID>()
        var result = local.filter { !deleted.contains($0.id) && seen.insert($0.id).inserted }
        for row in remote where !deleted.contains(row.id) && !seen.contains(row.id) {
            guard let mode = ClockMode(rawValue: row.mode), row.durationSeconds >= 0 else {
                throw FocusCloudSync.SyncError.invalidPayload
            }
            seen.insert(row.id)
            result.append(SessionRecord(id: row.id, title: row.title, mode: mode,
                durationSeconds: row.durationSeconds, colorHex: row.colorHex,
                completedAt: row.completedAt, plannedSeconds: row.plannedSeconds,
                wasInterrupted: row.wasInterrupted, stateRaw: nil,
                taskID: row.taskID, taskTitleSnapshot: row.taskTitleSnapshot))
        }
        return result.sorted {
            if $0.completedAt == $1.completedAt { return $0.id.uuidString < $1.id.uuidString }
            return $0.completedAt > $1.completedAt
        }
    }
}


/// Durable deletion intent, scoped to the verified iCloud account.
/// The caller must retain intents until the cloud acknowledges them.
struct FocusCloudDeletionJournal {
    private let defaults: UserDefaults
    private let key: String

    init(accountID: String, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.key = "focus.cloud.history.deletions.v1." + accountID
    }

    func pending() -> Set<UUID> {
        Set((defaults.stringArray(forKey: key) ?? []).compactMap { UUID(uuidString: $0) })
    }

    func enqueue(_ id: UUID) {
        var ids = pending()
        ids.insert(id)
        defaults.set(ids.map { $0.uuidString }.sorted(), forKey: key)
    }

    func acknowledge(_ id: UUID) {
        var ids = pending()
        ids.remove(id)
        defaults.set(ids.map { $0.uuidString }.sorted(), forKey: key)
    }
}

extension FocusCloudSync {
    func accountIdentifier() async throws -> String {
        guard try await accountAvailable() else { throw SyncError.accountUnavailable }
        return try await container.userRecordID().recordName
    }

    /// Reconcile an explicit local snapshot, with deletion taking priority.
    /// UI must merge the returned snapshot against its latest local state,
    /// and commit through FocusRecordStore before publishing statistics.
    func reconcileHistory(local: [HistoryPayload], pendingDeletions: Set<UUID>,
                          expectedAccount: String) async throws
        -> (rows: [HistoryPayload], deleted: Set<UUID>) {
        guard try await accountIdentifier() == expectedAccount else { throw SyncError.accountUnavailable }
        for id in pendingDeletions {
            try await deleteHistory(id)
        }
        for row in local where !pendingDeletions.contains(row.id) {
            try await uploadHistory(row)
        }
        let result = try await fetchHistory()
        guard try await accountIdentifier() == expectedAccount else { throw SyncError.accountUnavailable }
        return result
    }
}
