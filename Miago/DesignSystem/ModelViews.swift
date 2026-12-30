import MiagoKit
import SwiftUI

struct ModelChip: View {
    let name: String

    var body: some View {
        Chip("AI-generated · \(name)", tone: .accent, icon: "sparkles")
            .accessibilityIdentifier("model.chip")
    }
}

enum ModelTextState: Equatable {
    case idle
    case working
    case done(ScreenedText)
    case failed(ModelFailure)
}

struct LeftOutBanner: View {
    var body: some View {
        BannerView("Part of this answer was left out", message: "It mentioned a medicine or a dose. Ask your vet about treatment.", tone: .neutral, icon: "info.circle.fill")
            .accessibilityIdentifier("model.leftOut")
    }
}

struct ModelWorkingRow: View {
    let text: LocalizedStringKey

    var body: some View {
        HStack(spacing: Space.s8) {
            ProgressView()
            Text(text)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("model.working")
    }
}

struct ModelOffCard: View {
    let readiness: ModelReadiness
    let onSetUp: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("AI is off")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
            Text(message)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            Button(action: onSetUp) {
                Text(buttonTitle)
            }
            .buttonStyle(.miagoSmall)
            .accessibilityIdentifier("model.setUp")
        }
        .miagoCard()
    }

    private var buttonTitle: LocalizedStringKey {
        if case .providerNeedsConsent = readiness { return "Review and agree" }
        if case .turnedOffInMiago = readiness { return "Set up AI in Settings" }
        return "Set up a provider"
    }

    private var message: LocalizedStringKey {
        switch readiness {
        case .ready:
            return ""
        case .turnedOffInMiago:
            return "AI is not set up yet. You can set it up in Settings. Everything else works as usual."
        case .providerNeedsConsent(let provider):
            return "\(provider.trimmedName) needs your agreement before Miago sends it anything. Everything else works as usual."
        case .siriUnavailable(.turnedOff):
            return "Apple Intelligence is turned off in Settings, and no provider is set up. Everything else works as usual."
        case .siriUnavailable(.preparing):
            return "Siri AI is still getting ready on this iPhone. Everything else works as usual."
        case .siriUnavailable(.languageNotSupported):
            return "Siri AI doesn’t support this language yet, and no provider is set up. Everything else works as usual."
        case .siriUnavailable:
            return "Siri AI isn’t available on this iPhone and no provider is set up. Everything else works as usual."
        }
    }
}

struct ModelFailureView: View {
    let failure: ModelFailure
    let modelName: String
    let title: LocalizedStringKey
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text(title)
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
            Text(ModelFailureText.message(failure, modelName: modelName))
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            Button(action: onRetry) {
                Label("Try again", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.miagoSmallOutline)
            .accessibilityIdentifier("model.retry")
        }
    }
}

enum ModelFailureText {
    static func message(_ failure: ModelFailure, modelName: String) -> String {
        switch failure {
        case .offline: String(localized: "You’re offline. \(modelName) needs a connection. Miago’s own checks and reminders still work.")
        case .timedOut: String(localized: "\(modelName) took too long to answer.")
        case .notAuthorised: String(localized: "\(modelName) didn’t accept the key. Check it in Settings.")
        case .notFound: String(localized: "\(modelName) couldn’t find that address or model. Check them in Settings.")
        case .rateLimited: String(localized: "\(modelName) is limiting requests right now. Try again in a little while.")
        case .providerUnavailable: String(localized: "\(modelName) is having trouble right now.")
        case .rejected(_, let message?): String(localized: "\(modelName) answered: “\(message)”")
        case .rejected: String(localized: "\(modelName) didn’t accept the request.")
        case .refused: String(localized: "\(modelName) chose not to answer this.")
        case .photosNotSupported: String(localized: "\(modelName) can’t read photos.")
        case .modelUnavailable: String(localized: "\(modelName) isn’t available right now.")
        case .cancelled, .emptyReply, .unreadableReply: String(localized: "\(modelName) didn’t give a usable answer.")
        }
    }

    static func connection(_ failure: ModelFailure) -> String {
        switch failure {
        case .notAuthorised: String(localized: "The provider didn’t accept this key. Check the key and try again. Nothing was saved.")
        case .notFound: String(localized: "Nothing answered at that address, or it doesn’t know that model. Check both and try again.")
        case .offline: String(localized: "Couldn’t reach the provider. Check the address and your connection.")
        case .timedOut: String(localized: "The provider took too long to answer.")
        case .rateLimited: String(localized: "The provider is limiting requests right now. Try again in a little while.")
        case .providerUnavailable(let status): String(localized: "The provider is having trouble right now (error \(status)).")
        case .rejected(let status, let message?): String(localized: "The provider answered “\(message)” (error \(status)).")
        case .rejected(let status, nil): String(localized: "The provider didn’t accept the request (error \(status)).")
        default: String(localized: "The provider answered, but not in the OpenAI API format.")
        }
    }
}

struct ModelTextCard<Footer: View>: View {
    let state: ModelTextState
    let modelName: String
    var title: LocalizedStringKey?
    var workingText: LocalizedStringKey = "Putting this in plain words…"
    var failureTitle: LocalizedStringKey = "Couldn’t get a plain-words version"
    var note: LocalizedStringKey?
    let onRetry: () -> Void
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            switch state {
            case .idle, .working:
                ModelChip(name: modelName)
                ModelWorkingRow(text: workingText)
            case .failed(let failure):
                ModelFailureView(failure: failure, modelName: modelName, title: failureTitle, onRetry: onRetry)
            case .done(let text):
                ModelChip(name: modelName)
                if let title {
                    Text(title)
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                if !text.isEmpty {
                    Text(verbatim: text.text)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("model.text")
                }
                if text.leftSomethingOut { LeftOutBanner() }
                if let note {
                    Text(note)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                footer()
            }
        }
        .miagoCard()
    }
}

extension ModelTextCard where Footer == EmptyView {
    init(state: ModelTextState, modelName: String, title: LocalizedStringKey? = nil, workingText: LocalizedStringKey = "Putting this in plain words…", failureTitle: LocalizedStringKey = "Couldn’t get a plain-words version", note: LocalizedStringKey? = nil, onRetry: @escaping () -> Void) {
        self.init(state: state, modelName: modelName, title: title, workingText: workingText, failureTitle: failureTitle, note: note, onRetry: onRetry, footer: { EmptyView() })
    }
}
