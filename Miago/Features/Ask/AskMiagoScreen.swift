import MiagoKit
import SwiftData
import SwiftUI

struct AskEntry: Identifiable, Equatable {
    enum State: Equatable {
        case working
        case finished(AskOutcome)
    }

    var id = UUID()
    var question: String
    var state: State = .working
    var record: [RecordLine] = []
}

struct AskMiagoScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var entries: [AskEntry] = []
    @State private var draft = ""
    @FocusState private var fieldFocused: Bool

    private var pet: Pet? { CurrentPet.resolve(pets, settings: settings) }

    private var isWorking: Bool {
        entries.contains { $0.state == .working }
    }

    var body: some View {
        Group {
            if let pet {
                content(pet)
                    .bottomActions { composer(pet) }
            } else {
                ScreenScroll {
                    EmptyStateView(icon: "sparkles", title: "Add a pet first", message: "Ask Miago answers from a pet’s record.")
                }
            }
        }
        .navigationTitle("Ask Miago")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }

    @ViewBuilder
    private func content(_ pet: Pet) -> some View {
        if PagesEnvironment.isTwoPage(horizontalSizeClass) {
            ScreenPages {
                petRow(pet)
            } leading: {
                if let latest = entries.first, case .finished(.answer(let answer, _)) = latest.state {
                    if hasEvidence(answer) {
                        VStack(alignment: .leading, spacing: Space.s8) {
                            evidence(answer, entry: latest, pet: pet)
                        }
                        .miagoCard()
                    }
                    vetBanner(pet)
                } else {
                    intro(pet)
                    disclaimer(pet)
                }
            } trailing: {
                if entries.isEmpty {
                    suggestions(pet)
                    answeredBy
                } else {
                    conversation(pet, inlineEvidence: false)
                }
            }
        } else {
            ScreenScroll(spacing: Space.s16) {
                petRow(pet)
                if entries.isEmpty {
                    intro(pet)
                    suggestions(pet)
                    disclaimer(pet)
                    answeredBy
                } else {
                    conversation(pet, inlineEvidence: true)
                }
            }
        }
    }

    private func petRow(_ pet: Pet) -> some View {
        PetContextRow(pet: pet, detail: pet.contextLine(settings: settings)) {
            router.present(.petSwitcher)
        }
        .accessibilityIdentifier("ask.pet")
    }

    private func intro(_ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("Ask about \(pet.name)’s care")
                .font(.mTitle2)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Answers use \(pet.name)’s record and the published guidelines Miago follows, and show their sources.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            if !model.isReady {
                ModelOffCard(readiness: model.readiness, onSetUp: openSetup)
                    .padding(.top, Space.s8)
            }
        }
    }

    private func suggestions(_ pet: Pet) -> some View {
        ScreenSection("Try asking") {
            RowGroup {
                ForEach(suggestedQuestions(pet), id: \.self) { question in
                    Button {
                        send(question, pet: pet)
                    } label: {
                        DetailRow(title: Text(verbatim: question))
                    }
                    .buttonStyle(.plain)
                    .disabled(isWorking)
                    .accessibilityIdentifier("ask.suggestion")
                }
            }
        }
    }

    private func suggestedQuestions(_ pet: Pet) -> [String] {
        [
            String(localized: "What should \(pet.name) weigh?"),
            String(localized: "Is \(pet.name)’s treat allowance right?"),
            String(localized: "What is due in the next month?")
        ]
    }

    private func disclaimer(_ pet: Pet) -> some View {
        BannerView("Guidance, not a diagnosis", message: "Miago can’t examine \(pet.name) or suggest medicines. If you’re worried, see a vet.", tone: .neutral, icon: "info.circle.fill")
    }

    private var answeredBy: some View {
        Text("Answered by \(model.modelName).")
            .font(.mFootnote)
            .foregroundStyle(.mTextSecondary)
    }

    @ViewBuilder
    private func conversation(_ pet: Pet, inlineEvidence: Bool) -> some View {
        ForEach(entries) { entry in
            VStack(alignment: .leading, spacing: Space.s12) {
                questionBubble(entry.question)
                answer(entry, pet: pet, inlineEvidence: inlineEvidence || entry.id != entries.first?.id)
            }
        }
    }

    private func questionBubble(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.mBody)
            .foregroundStyle(.mTextPrimary)
            .padding(.horizontal, Space.s16)
            .padding(.vertical, Space.s12)
            .background(Color.mAccentSubtle, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .frame(maxWidth: 420, alignment: .trailing)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.leading, Space.s40)
            .accessibilityIdentifier("ask.question")
    }

    @ViewBuilder
    private func answer(_ entry: AskEntry, pet: Pet, inlineEvidence: Bool) -> some View {
        switch entry.state {
        case .working:
            ModelTextCard(state: .working, modelName: model.modelName, workingText: "Looking through the record…", onRetry: {})
        case .finished(.answer(let answer, let leftOut)):
            VStack(alignment: .leading, spacing: Space.s8) {
                ModelChip(name: model.modelName)
                if !answer.text.isEmpty {
                    Text(verbatim: answer.text)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("ask.answer")
                }
                if leftOut { LeftOutBanner() }
                if inlineEvidence { evidence(answer, entry: entry, pet: pet) }
            }
            .miagoCard()
            if inlineEvidence { vetBanner(pet) }
        case .finished(.warning(let result)):
            warning(result, pet: pet)
        case .finished(.failed(let failure)):
            if failure == .modelUnavailable, !model.isReady {
                ModelOffCard(readiness: model.readiness, onSetUp: openSetup)
            } else {
                ModelFailureView(failure: failure, modelName: model.modelName, title: "Couldn’t get an answer") {
                    retry(entry, pet: pet)
                }
                .miagoCard()
            }
        }
    }

    private func hasEvidence(_ answer: ModelAnswer) -> Bool {
        !answer.usedRecordLines.isEmpty || !answer.usedReferences.isEmpty
    }

    @ViewBuilder
    private func evidence(_ answer: ModelAnswer, entry: AskEntry, pet: Pet) -> some View {
        let labels = answer.usedRecordLines.compactMap { entry.record.indices.contains($0) ? entry.record[$0].label : nil }
        if !labels.isEmpty {
            Text("From \(pet.name)’s record")
                .font(.mFootnoteEmphasized)
                .foregroundStyle(.mTextSecondary)
            FlowLayout {
                ForEach(labels, id: \.self) { label in
                    Chip("\(label)")
                }
            }
            .accessibilityIdentifier("ask.record")
        }
        if !answer.usedReferences.isEmpty {
            Text("Sources")
                .font(.mFootnoteEmphasized)
                .foregroundStyle(.mTextSecondary)
            ForEach(ReferenceLibrary.references(answer.usedReferences)) { reference in
                CitationRow(title: reference.title, detail: reference.detail, url: reference.url)
            }
        }
    }

    private func vetBanner(_ pet: Pet) -> some View {
        let message: LocalizedStringKey = pet.species == .cat
            ? "\(pet.name) is also eating less, hiding, or hard to wake. Those signs need a vet, not an answer here."
            : "\(pet.name) is also eating less, unusually quiet, or hard to wake. Those signs need a vet, not an answer here."
        return BannerView("See a vet if", message: message, tone: .caution, icon: "stethoscope")
    }

    @ViewBuilder
    private func warning(_ result: TriageResult, pet: Pet) -> some View {
        let emergency = result.urgency == .emergency
        let driver = result.drivers.first { $0.urgency == result.urgency } ?? result.drivers.first
        let explanation = driver.map { SymptomText.explanation($0.reason, petName: pet.name) } ?? ""
        let action = emergency ? String(localized: "If this is happening now, see a vet now. Don’t wait for it to pass.") : String(localized: "If this is happening now, arrange to see a vet today.")
        Banner.View(tone: emergency ? .urgent : .caution, icon: "stethoscope", title: emergency ? "This can be an emergency" : "This needs a vet today", message: nil) {
            Text(verbatim: Fmt.sentences(explanation, action))
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .accessibilityIdentifier("ask.warning")
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("This answer comes from Miago’s warning-sign rules, not from the AI model.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextPrimary)
            let sources = ReferenceLibrary.references(Array(result.references.prefix(2)))
            if !sources.isEmpty {
                Text("Source")
                    .font(.mFootnoteEmphasized)
                    .foregroundStyle(.mTextSecondary)
                ForEach(sources) { reference in
                    CitationRow(title: reference.title, detail: reference.detail, url: reference.url)
                }
            }
        }
        .miagoCard()
        Button("Open symptom check") {
            router.push(.symptomCheck)
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("ask.symptomCheck")
    }

    private func composer(_ pet: Pet) -> some View {
        HStack(alignment: .bottom, spacing: Space.s8) {
            TextField("Ask about \(pet.name)’s care", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .font(.mBody)
                .focused($fieldFocused)
                .submitLabel(.send)
                .onSubmit { send(draft, pet: pet) }
                .padding(.horizontal, Space.s16)
                .padding(.vertical, Space.s12)
                .frame(minHeight: 48)
                .background(.mCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.mBorder, lineWidth: 1) }
                .accessibilityIdentifier("ask.field")
            Button {
                send(draft, pet: pet)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.body.weight(.bold))
                    .foregroundStyle(.mOnAccent)
                    .frame(width: 48, height: 48)
                    .background(Color.mAccent, in: Circle())
            }
            .disabled(!canSend)
            .opacity(canSend ? 1 : 0.4)
            .accessibilityLabel(Text("Send"))
            .accessibilityIdentifier("ask.send")
        }
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isWorking
    }

    private func openSetup() {
        if case .providerNeedsConsent(let provider) = model.readiness {
            router.present(.providerConsent(provider.id))
        } else {
            router.push(.settingsModel)
        }
    }

    private func send(_ text: String, pet: Pet) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isWorking else { return }
        draft = ""
        fieldFocused = false
        let record = PetRecordText.lines(pet: pet, settings: settings)
        let entry = AskEntry(question: question, record: record)
        entries.insert(entry, at: 0)
        run(entry, pet: pet)
    }

    private func retry(_ entry: AskEntry, pet: Pet) {
        guard !isWorking, let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        entries[index].state = .working
        run(entries[index], pet: pet)
    }

    private func run(_ entry: AskEntry, pet: Pet) {
        let name = pet.name
        let profile = pet.profile
        let references = PetRecordText.references(for: pet)
        let allowed = PetRecordText.allowedNames(pet: pet)
        Task {
            let outcome = await model.ask(entry.question, petName: name, profile: profile, record: entry.record.map(\.text), references: references, allowedNames: allowed)
            if let index = entries.firstIndex(where: { $0.id == entry.id }) {
                entries[index].state = .finished(outcome)
            }
        }
    }
}
