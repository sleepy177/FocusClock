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

    /// Fetch all pages. A failed row aborts the fetch rather than silently
    /// treating incomplete cloud history as an empty collection.
    func fetchHistory() async throws -> [HistoryPayload] {
        guard try await accountAvailable() else { throw SyncError.accountUnavailable }
        let db = container.privateCloudDatabase
        let query = CKQuery(recordType: "FocusHistory", predicate: NSPredicate(value: true))
        var page = try await db.records(matching: query)
        var rows: [HistoryPayload] = []
        while true {
            for (_, result) in page.matchResults {
                let record = try result.get()
                if (record["deleted"] as? NSNumber)?.boolValue == true { continue }
                guard let data = record["payload"] as? Data else { throw SyncError.invalidPayload }
                rows.append(try JSONDecoder().decode(HistoryPayload.self, from: data))
            }
            guard let cursor = page.queryCursor else { break }
            page = try await db.records(continuingMatchFrom: cursor)
        }
        return rows
    }
}
