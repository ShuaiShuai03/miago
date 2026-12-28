import MiagoKit
import SwiftUI

enum DraftState: Equatable {
    case idle
    case working
    case drafted(ScreenedText)
    case failed(ModelFailure)

    var isWorking: Bool { self == .working }
}

struct DraftCaptionRow: View {
    let state: DraftState
    let modelName: String
    let action: () -> Void

    private var isDrafted: Bool {
        if case .drafted = state { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            switch state {
            case .drafted(let text):
                Text("Drafted by \(modelName) from the date and your log. Edit it before you save.")
                    .font(.mCaption)
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityIdentifier("draft.note")
                if text.leftSomethingOut { LeftOutBanner() }
            case .failed(let failure):
                Text(verbatim: ModelFailureText.message(failure, modelName: modelName))
                    .font(.mCaption)
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityIdentifier("draft.failed")
            case .idle, .working:
                EmptyView()
            }
            Button(action: action) {
                if state.isWorking {
                    HStack(spacing: Space.s8) {
                        ProgressView()
                        Text("Drafting…")
                    }
                } else {
                    Label(isDrafted ? "Draft again" : "Draft a caption", systemImage: isDrafted ? "arrow.clockwise" : "sparkles")
                }
            }
            .buttonStyle(.miagoSmall)
            .disabled(state.isWorking)
            .accessibilityIdentifier("draft.caption")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DraftNoteCard: View {
    let state: DraftState
    let modelName: String
    let onDraft: () -> Void
    let onUse: (String) -> Void
    let onDiscard: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            switch state {
            case .idle:
                Text("Draft note for the vet")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                Text("\(modelName) can draft the reason for the visit from what you logged.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                Button(action: onDraft) {
                    Label("Draft a note", systemImage: "sparkles")
                }
                .buttonStyle(.miagoSmall)
                .accessibilityIdentifier("vetSummary.draft")
            case .working:
                ModelChip(name: modelName)
                ModelWorkingRow(text: "Drafting from the log…")
            case .failed(let failure):
                ModelFailureView(failure: failure, modelName: modelName, title: "Couldn’t draft a note", onRetry: onDraft)
            case .drafted(let text):
                ModelChip(name: modelName)
                Text("Draft note for the vet")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                if !text.isEmpty {
                    Text(verbatim: text.text)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("vetSummary.draft.text")
                }
                if text.leftSomethingOut { LeftOutBanner() }
                Text("Built only from what you logged. Check it before you add it.")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                HStack(spacing: Space.s8) {
                    if !text.isEmpty {
                        Button("Add to summary") { onUse(text.text) }
                            .buttonStyle(.miagoSmall)
                            .accessibilityIdentifier("vetSummary.draft.use")
                    }
                    Button("Discard", action: onDiscard)
                        .buttonStyle(.miagoSmallOutline)
                        .accessibilityIdentifier("vetSummary.draft.discard")
                }
            }
        }
        .miagoCard()
    }
}
