import MiagoKit
import SwiftData
import SwiftUI
import UIKit

struct VetSummaryScreen: View {
    let reason: String
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                VetSummaryBody(pet: pet, reason: reason.isEmpty ? VetSummary.suggestedReason(pet: pet) : reason)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Summary for your vet")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct VetSummaryBody: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @Environment(ModelService.self) private var model
    @State private var draft: DraftState = .idle
    @State private var reasonText: String
    @State private var pdfURL: URL?
    @State private var isPreparing = true
    @State private var pdfFailed = false
    @State private var copied = false

    init(pet: Pet, reason: String) {
        self.pet = pet
        _reasonText = State(initialValue: reason)
    }

    var body: some View {
        let content = VetSummary.make(pet: pet, reason: reasonText, settings: settings)
        ScreenScroll(spacing: Space.s16) {
            if model.isReady {
                DraftNoteCard(state: draft, modelName: model.modelName, onDraft: draftNote, onUse: { text in
                    reasonText = text
                    draft = .idle
                }, onDiscard: { draft = .idle })
            }
            card(content)
            if pdfFailed {
                BannerView(
                    "Couldn’t prepare the PDF",
                    message: "You can still copy the summary as text. Check storage space and try again.",
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill"
                )
            }
        }
        .bottomActions {
            shareButton
            Button {
                UIPasteboard.general.string = VetSummary.text(content)
                copied = true
                UIAccessibility.post(notification: .announcement, argument: String(localized: "Summary copied"))
                Task {
                    try? await Task.sleep(for: .seconds(2))
                    copied = false
                }
            } label: {
                if copied {
                    Label("Copied", systemImage: "checkmark")
                } else {
                    Text("Copy as text")
                }
            }
            .buttonStyle(.miagoSecondary)
            .accessibilityIdentifier("vetSummary.copy")
        }
        .task(id: content) {
            isPreparing = true
            try? await Task.sleep(for: .milliseconds(350))
            if Task.isCancelled { return }
            do {
                pdfURL = try VetSummary.writePDF(content)
                pdfFailed = false
            } catch {
                pdfURL = nil
                pdfFailed = true
            }
            isPreparing = false
        }
    }

    private func draftNote() {
        guard !draft.isWorking else { return }
        draft = .working
        let record = PetRecordText.lines(pet: pet, settings: settings).map(\.text)
        let reason = reasonText.trimmingCharacters(in: .whitespacesAndNewlines)
        let task = ModelTask.draftVetNote(petName: pet.name, reason: reason.isEmpty ? nil : reason, record: record)
        let allowed = PetRecordText.allowedNames(pet: pet)
        Task {
            switch await model.run(task, allowedNames: allowed) {
            case .success(let text): draft = .drafted(text)
            case .failure(let failure): draft = .failed(failure)
            }
        }
    }

    @ViewBuilder private var shareButton: some View {
        if let pdfURL {
            ShareLink(item: pdfURL, preview: SharePreview(Text("\(pet.name): summary for your vet"))) {
                Label("Share PDF", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.miagoPrimary)
            .disabled(isPreparing)
            .accessibilityIdentifier("vetSummary.share")
        } else {
            Button {} label: {
                Label("Share PDF", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.miagoPrimary)
            .disabled(true)
            .accessibilityIdentifier("vetSummary.share")
        }
    }

    private func card(_ content: VetSummaryContent) -> some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            HStack(spacing: Space.s12) {
                PhotoView(data: pet.photo, placeholderSymbol: pet.species.symbol)
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: content.petName)
                        .font(.mTitle3)
                        .foregroundStyle(.mTextPrimary)
                    Text(verbatim: content.identity)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("vetSummary.identity")
            Divider().overlay(Color.mBorder)
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("Reason for visit")
                    .font(.mCaptionEmphasized)
                    .foregroundStyle(.mTextSecondary)
                TextField("Add a reason, if there is one", text: $reasonText, axis: .vertical)
                    .lineLimit(1...6)
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
                    .frame(minHeight: 44)
                    .accessibilityLabel(Text("Reason for visit"))
                    .accessibilityIdentifier("vetSummary.reason")
            }
            ForEach(content.sections.filter { $0.kind != .reason }) { section in
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: section.title)
                        .font(.mCaptionEmphasized)
                        .foregroundStyle(.mTextSecondary)
                    Text(verbatim: section.body)
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("vetSummary.section.\(section.kind.rawValue)")
            }
            Text(verbatim: content.footer)
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("vetSummary.footer")
        }
        .miagoCard()
    }
}
