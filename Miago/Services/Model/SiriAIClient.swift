import CoreGraphics
import Foundation
import FoundationModels
import ImageIO
import MiagoKit

enum SiriAIStatus: Hashable {
    case available
    case deviceNotEligible
    case turnedOff
    case preparing
    case languageNotSupported

    static func current(locale: Locale) -> SiriAIStatus {
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available:
            return model.supportsLocale(locale) ? .available : .languageNotSupported
        case .unavailable(.deviceNotEligible): return .deviceNotEligible
        case .unavailable(.appleIntelligenceNotEnabled): return .turnedOff
        case .unavailable(.modelNotReady): return .preparing
        case .unavailable: return .deviceNotEligible
        }
    }

    static var readsPhotos: Bool {
        if #available(iOS 27.0, *) {
            return SystemLanguageModel.default.capabilities.contains(.vision)
        }
        return false
    }
}

struct SiriAIClient: LanguageModelClient {
    func reply(to prompt: ModelPrompt, onPartial: (String) -> Void) async -> Result<String, ModelFailure> {
        guard SystemLanguageModel.default.isAvailable else { return .failure(.modelUnavailable) }
        let session = LanguageModelSession(instructions: prompt.system)
        do {
            var latest = ""
            if let photo = prompt.photo {
                guard #available(iOS 27.0, *), SiriAIStatus.readsPhotos, let image = Self.image(from: photo.data) else { return .failure(.photosNotSupported) }
                let request = Prompt {
                    prompt.user
                    Attachment(image)
                }
                for try await snapshot in session.streamResponse(to: request) {
                    latest = snapshot.content
                    onPartial(latest)
                }
            } else {
                for try await snapshot in session.streamResponse(to: prompt.user) {
                    latest = snapshot.content
                    onPartial(latest)
                }
            }
            let text = latest.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? .failure(.emptyReply) : .success(text)
        } catch {
            return .failure(Self.failure(for: error))
        }
    }

    func structuredReply(to prompt: ModelPrompt, shape: AgentReplyShape) async -> Result<String, ModelFailure> {
        guard SystemLanguageModel.default.isAvailable else { return .failure(.modelUnavailable) }
        let session = LanguageModelSession(instructions: prompt.system)
        do {
            let schema = try AgentSchema.make(shape)
            let response = try await session.respond(to: prompt.user, schema: schema, includeSchemaInPrompt: false)
            return .success(response.content.jsonString)
        } catch {
            return .failure(Self.failure(for: error))
        }
    }

    static func image(from data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    static func failure(for error: Error) -> ModelFailure {
        if error is CancellationError { return .cancelled }
        if #available(iOS 27.0, *), let modelError = error as? LanguageModelError {
            switch modelError {
            case .guardrailViolation, .refusal: return .refused
            case .rateLimited: return .rateLimited
            case .timeout: return .timedOut
            default: return .modelUnavailable
            }
        }
        if let generation = error as? LanguageModelSession.GenerationError {
            switch generation {
            case .guardrailViolation, .refusal: return .refused
            default: return .modelUnavailable
            }
        }
        return .modelUnavailable
    }
}
