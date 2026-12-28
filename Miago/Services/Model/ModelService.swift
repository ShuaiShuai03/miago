import Foundation
import MiagoKit
import Observation

enum ModelReadiness: Hashable {
    case ready
    case siriUnavailable(SiriAIStatus)
    case providerNeedsConsent(ModelProvider)

    var isReady: Bool { self == .ready }
}

enum AskOutcome: Hashable {
    case warning(TriageResult)
    case answer(ModelAnswer, leftSomethingOut: Bool)
    case failed(ModelFailure)
}

@Observable
final class ModelService {
    let settings: ModelSettings
    @ObservationIgnored var stubClient: LanguageModelClient?
    var siriStatusOverride: SiriAIStatus?
    private var explanations: [String: ScreenedText] = [:]

    init(settings: ModelSettings) {
        self.settings = settings
    }

    static var language: ModelLanguage {
        LanguageSwitch.locale.language.languageCode?.identifier == "zh" ? .simplifiedChinese : .english
    }

    var siriStatus: SiriAIStatus {
        siriStatusOverride ?? SiriAIStatus.current(locale: LanguageSwitch.locale)
    }

    var readiness: ModelReadiness {
        if let provider = settings.selectedProvider {
            return settings.hasConsent(provider) ? .ready : .providerNeedsConsent(provider)
        }
        let status = siriStatus
        return status == .available ? .ready : .siriUnavailable(status)
    }

    var isReady: Bool { readiness.isReady }

    var modelName: String {
        settings.selectedProvider?.trimmedName ?? String(localized: "Siri AI")
    }

    var usesProvider: Bool { settings.selectedProvider != nil }

    var providerHost: String? {
        settings.selectedProvider.flatMap { try? $0.endpoint().host }
    }

    var readsPhotos: Bool {
        if let provider = settings.selectedProvider { return provider.readsPhotos }
        if stubClient != nil { return true }
        return SiriAIStatus.readsPhotos
    }

    var shouldOfferSetup: Bool {
        guard case .siriUnavailable = readiness else { return false }
        return settings.providers.isEmpty && !settings.setupPromptShown
    }

    func client(for provider: ModelProvider, key: String?) -> LanguageModelClient? {
        if let stubClient { return stubClient }
        guard let endpoint = try? provider.endpoint() else { return nil }
        return OpenAICompatibleClient(endpoint: endpoint, model: provider.trimmedModel, key: key)
    }

    private func activeClient() -> LanguageModelClient? {
        guard isReady else { return nil }
        if let provider = settings.selectedProvider {
            return client(for: provider, key: settings.keys.key(for: provider.id))
        }
        return stubClient ?? SiriAIClient()
    }

    func check(_ provider: ModelProvider, key: String?) async -> ModelFailure? {
        guard let client = client(for: provider, key: key) else { return .unreadableReply }
        let probe = ModelPrompt(system: "Reply with the single word OK.", user: "OK?")
        switch await client.reply(to: probe, onPartial: { _ in }) {
        case .success: return nil
        case .failure(let failure): return failure
        }
    }

    func run(_ task: ModelTask, allowedNames: [String] = []) async -> Result<ScreenedText, ModelFailure> {
        guard let client = activeClient() else { return .failure(.modelUnavailable) }
        if task.needsPhoto, !readsPhotos { return .failure(.photosNotSupported) }
        let prompt = ModelPromptBuilder.prompt(for: task, language: Self.language)
        switch await client.reply(to: prompt, onPartial: { _ in }) {
        case .success(let text): return .success(ModelOutputScreen.screen(text, allowedNames: allowedNames))
        case .failure(let failure): return .failure(failure)
        }
    }

    func explanation(for key: String) -> ScreenedText? {
        explanations[cacheKey(key)]
    }

    func explain(key: String, petName: String, findings: [String], allowedNames: [String]) async -> Result<ScreenedText, ModelFailure> {
        let stored = cacheKey(key)
        if let cached = explanations[stored] { return .success(cached) }
        let result = await run(.explainAssessment(petName: petName, findings: findings), allowedNames: allowedNames)
        if case .success(let text) = result { explanations[stored] = text }
        return result
    }

    private func cacheKey(_ key: String) -> String {
        "\(key)|\(modelName)|\(Self.language.rawValue)"
    }

    func warning(in question: String, profile: PetProfile, now: Date = .now) -> TriageResult? {
        let isSenior = Triage.isSenior(profile: profile, now: now, calendar: .current)
        let signs = QuestionScreen.warningSigns(in: question, species: profile.species, isSenior: isSenior)
        guard !signs.isEmpty else { return nil }
        return Triage.evaluate(symptoms: signs, duration: .today, profile: profile, now: now)
    }

    func ask(_ question: String, petName: String, profile: PetProfile, record: [String], references: [ModelReferenceNote], allowedNames: [String]) async -> AskOutcome {
        if let result = warning(in: question, profile: profile) { return .warning(result) }
        let task = ModelTask.answerQuestion(petName: petName, question: question, record: record, references: references)
        guard let client = activeClient() else { return .failed(.modelUnavailable) }
        let prompt = ModelPromptBuilder.prompt(for: task, language: Self.language)
        switch await client.reply(to: prompt, onPartial: { _ in }) {
        case .failure(let failure):
            return .failed(failure)
        case .success(let reply):
            var answer = ModelAnswer.parse(reply, recordCount: min(record.count, ModelPromptBuilder.maximumRecordLines), references: references)
            let screened = ModelOutputScreen.screen(answer.text, allowedNames: allowedNames)
            answer.text = screened.text
            return .answer(answer, leftSomethingOut: screened.leftSomethingOut)
        }
    }
}
