import Foundation
import SwiftData

/// Auto-backup safety net.
///
/// Every time the app launches we write a JSON snapshot of all sessions, mood entries,
/// custom exercises, and preferences to the app's Documents directory. This file
/// survives **every** Xcode reinstall (as long as the bundle ID stays stable) and
/// every code change. If anything ever goes wrong with the SwiftData store you can
/// tap "Restore from auto-backup" in Settings and your data comes right back.
enum AutoBackup {

    private static let fileName = "auto-backup.json"

    static var fileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(fileName)
    }

    /// Best-effort save. Never throws — used during app launch so it must be safe.
    static func saveSnapshot(context: ModelContext) {
        do {
            let data = try BloomBackupService.exportData(context: context)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // Silent — auto-backup must never block the app.
        }
    }

    static var lastBackupDate: Date? {
        let path = fileURL.path
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        let attrs = try? FileManager.default.attributesOfItem(atPath: path)
        return attrs?[.modificationDate] as? Date
    }

    static var fileSizeBytes: Int? {
        let path = fileURL.path
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        let attrs = try? FileManager.default.attributesOfItem(atPath: path)
        return (attrs?[.size] as? NSNumber)?.intValue
    }

    static var hasBackup: Bool { lastBackupDate != nil }

    /// Returns the number of newly imported sessions.
    @discardableResult
    static func restore(into context: ModelContext) throws -> Int {
        let data = try Data(contentsOf: fileURL)
        return try BloomBackupService.importData(data, context: context)
    }
}
