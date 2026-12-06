import SwiftData

/// Initial v1.0.0 SwiftData schema for safe future CloudKit migrations.
enum PaladarSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [Restaurant.self, VisitLog.self]
    }
}
