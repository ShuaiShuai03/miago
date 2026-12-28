import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
private func makeDefaults() -> UserDefaults {
    UserDefaults(suiteName: "miago.firstLaunch.\(UUID().uuidString)")!
}

@MainActor
private func makeModel(_ defaults: UserDefaults, siri: SiriAIStatus = .available) -> ModelService {
    let service = ModelService(settings: ModelSettings(defaults: defaults, keys: MemoryProviderKeyStore()))
    service.siriStatusOverride = siri
    return service
}

private let provider = ModelProvider(id: UUID(), name: "Home", address: "https://api.example.test/v1", model: "test-model", readsPhotos: false)

@MainActor
@Test func firstLaunchStartsWithSiriAndAIOn() {
    let model = makeModel(makeDefaults())
    #expect(model.settings.isAIEnabled)
    #expect(model.settings.choice == .siri)
    #expect(model.readiness == .ready)
}

@MainActor
@Test func skippingTurnsAIOffAcrossLaunchesWithoutAskingAgain() {
    let defaults = makeDefaults()
    makeModel(defaults, siri: .deviceNotEligible).settings.skipAI()
    let relaunched = makeModel(defaults, siri: .deviceNotEligible)
    #expect(!relaunched.settings.isAIEnabled)
    #expect(relaunched.readiness == .turnedOffInMiago)
    #expect(!relaunched.shouldOfferSetup)
    #expect(ModelStatusText.summary(relaunched) == String(localized: "AI is off"))
}

@MainActor
@Test func turningAIOnAfterSkippingRestoresTheModel() {
    let defaults = makeDefaults()
    let model = makeModel(defaults)
    model.settings.skipAI()
    model.settings.turnOnAI()
    #expect(model.readiness == .ready)
    #expect(makeModel(defaults).settings.isAIEnabled)
}

@MainActor
@Test func agreeingToAProviderAfterSkippingTurnsAIOn() {
    let model = makeModel(makeDefaults(), siri: .deviceNotEligible)
    model.settings.skipAI()
    #expect(model.settings.save(provider, key: "test-key"))
    #expect(model.readiness == .turnedOffInMiago)
    model.settings.grantConsent(provider)
    model.settings.select(.provider(provider.id))
    #expect(model.readiness == .ready)
}

@MainActor
@Test func anUpgradedOwnerKeepsAIOn() {
    let defaults = makeDefaults()
    defaults.set(true, forKey: "hasOnboarded")
    defaults.set(true, forKey: "model.setupPromptShown")
    #expect(AppSettings(defaults: defaults).hasOnboarded)
    #expect(makeModel(defaults).readiness == .ready)
}

@MainActor
@Test func removingEverythingTurnsAIBackOn() {
    let model = makeModel(makeDefaults())
    model.settings.skipAI()
    model.settings.removeAll()
    #expect(model.settings.isAIEnabled)
}
