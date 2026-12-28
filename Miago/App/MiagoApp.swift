import SwiftData
import SwiftUI

struct LaunchOptions: Sendable {
    var inMemory = false
    var seed: String?
    var fixedNow: Date?

    static func fromProcess() -> LaunchOptions {
        let arguments = ProcessInfo.processInfo.arguments
        var options = LaunchOptions()
        options.inMemory = arguments.contains("-MiagoInMemory")
        if let index = arguments.firstIndex(of: "-MiagoSeed"), arguments.indices.contains(index + 1) {
            options.seed = arguments[index + 1]
        }
        return options
    }
}

@main
struct MiagoApp: App {
    @State private var settings: AppSettings
    @State private var syncState: SyncState
    @State private var modelService: ModelService
    @State private var agentSession: AgentSession
    @Environment(\.scenePhase) private var scenePhase
    private let container: ModelContainer
    private let options: LaunchOptions

    init() {
        let options = LaunchOptions.fromProcess()
        let defaults: UserDefaults
        if options.inMemory {
            let suite = "miago.uitest"
            UserDefaults().removePersistentDomain(forName: suite)
            defaults = UserDefaults(suiteName: suite) ?? .standard
        } else {
            defaults = .standard
        }
        let settings = AppSettings(defaults: defaults)
        LanguageSwitch.apply(settings.language)
        let result = Persistence.makeContainer(inMemory: options.inMemory, cloudSync: settings.iCloudSyncEnabled)
        self.options = options
        self.container = result.container
        if let seed = options.seed {
            let context = result.container.mainContext
            let existing = (try? context.fetchCount(FetchDescriptor<Pet>())) ?? 0
            if existing == 0 {
                SampleData.seed(seed, into: context)
            }
        }
        let modelService = ModelService(settings: ModelSettings(defaults: defaults, keys: options.inMemory ? MemoryProviderKeyStore() as ProviderKeyStore : KeychainProviderKeyStore()))
        #if DEBUG
        ModelDebug.configure(modelService, inMemory: options.inMemory)
        #endif
        _modelService = State(initialValue: modelService)
        _agentSession = State(initialValue: AgentSession(history: options.inMemory ? nil : AgentHistory.standard))
        _settings = State(initialValue: settings)
        _syncState = State(initialValue: result.syncState)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .id(settings.language)
                .environment(\.locale, LanguageSwitch.locale(for: settings.language))
                .environment(settings)
                .environment(modelService)
                .environment(agentSession)
                .environment(\.syncState, syncState)
                .preferredColorScheme(settings.appearance.colorScheme)
                .tint(.mAccent)
                #if DEBUG
                .debugGeometryProbe()
                #endif
                .task {
                    NotificationScheduler.shared.configure(container: container, settings: settings, isEnabled: !options.inMemory)
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        NotificationScheduler.shared.scheduleSoon()
                    }
                }
        }
        .modelContainer(container)
    }
}

extension EnvironmentValues {
    @Entry var syncState: SyncState = .off
}
