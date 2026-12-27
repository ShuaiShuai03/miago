import Foundation
import SwiftData

enum SyncState: Equatable, Sendable {
    case off
    case on
    case paused(String)
}

struct PersistenceResult {
    let container: ModelContainer
    let syncState: SyncState
}

enum Persistence {
    static var cloudContainerIdentifier: String {
        Bundle.main.object(forInfoDictionaryKey: "MiagoICloudContainer") as? String ?? ""
    }

    static func makeContainer(inMemory: Bool, cloudSync: Bool) -> PersistenceResult {
        let schema = Schema(MiagoSchema.models)
        if inMemory {
            let configuration = ModelConfiguration("MiagoMemory", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            return PersistenceResult(container: mustMake(schema, configuration), syncState: .off)
        }
        if cloudSync, !cloudContainerIdentifier.isEmpty {
            let configuration = ModelConfiguration("Miago", schema: schema, cloudKitDatabase: .private(cloudContainerIdentifier))
            do {
                let container = try ModelContainer(for: schema, configurations: [configuration])
                return PersistenceResult(container: container, syncState: .on)
            } catch {
                let local = ModelConfiguration("Miago", schema: schema, cloudKitDatabase: .none)
                return PersistenceResult(container: mustMake(schema, local), syncState: .paused(error.localizedDescription))
            }
        }
        let configuration = ModelConfiguration("Miago", schema: schema, cloudKitDatabase: .none)
        return PersistenceResult(container: mustMake(schema, configuration), syncState: .off)
    }

    private static func mustMake(_ schema: Schema, _ configuration: ModelConfiguration) -> ModelContainer {
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            let fallback = ModelConfiguration("MiagoRecovery", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            guard let container = try? ModelContainer(for: schema, configurations: [fallback]) else {
                fatalError("Miago could not open or create its data store: \(error)")
            }
            return container
        }
    }
}
