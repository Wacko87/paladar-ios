import SwiftData
import SwiftUI

@main
struct PaladarApp: App {
    private let modelContainer: ModelContainer
    @State private var locationService = LocationSearchService()

    init() {
        let schema = Schema(versionedSchema: PaladarSchemaV1.self)
        let cloudConfig = ModelConfiguration(
            "PaladarStore",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )

        if let container = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
            self.modelContainer = container
        } else {
            // Fallback to local-only persistence when CloudKit entitlements are not enabled (e.g., Personal Team / Simulator / CI).
            let localConfig = ModelConfiguration(
                "PaladarLocalStore",
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
            do {
                self.modelContainer = try ModelContainer(for: schema, configurations: [localConfig])
            } catch {
                fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(locationService)
        }
        .modelContainer(modelContainer)
    }
}
