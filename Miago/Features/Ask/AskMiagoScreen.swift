import MiagoKit
import PhotosUI
import SwiftData
import SwiftUI

struct AskMiagoScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model
    @Environment(AgentSession.self) private var session
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var pickerItem: PhotosPickerItem?
    @State private var photoFailed = false
    @FocusState private var fieldFocused: Bool

    private var pet: Pet? { CurrentPet.resolve(pets, settings: settings) }

    private var stage: AgentStage {
        AgentStage(context: context, settings: settings, router: router, model: model)
    }

    var body: some View {
        @Bindable var session = session
        return content
            .bottomActions { composer }
            .sheet(item: $session.sharedFile) { file in
                ActivityShareSheet(items: [file.url])
            }
            .navigationTitle("Ask Miago")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { AppRouter.pendingRoute = nil }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task { await attach(item) }
            }
    }

    @ViewBuilder
    private var content: some View {
        if PagesEnvironment.isTwoPage(horizontalSizeClass) {
            ScreenPages {
                petRow
            } leading: {
                if let latest = session.turns.first, let answer = latest.answer {
                    if hasEvidence(answer) {
                        VStack(alignment: .leading, spacing: Space.s8) {
                            evidence(answer, turn: latest)
                        }
                        .miagoCard()
                    }
                    vetBanner
                } else {
                    intro
                    disclaimer
                }
            } trailing: {
                if session.turns.isEmpty {
                    suggestions
                    answeredBy
                } else {
                    conversation(inlineEvidence: false)
                }
            }
        } else {
            ScreenScroll(spacing: Space.s16) {
                petRow
                if session.turns.isEmpty {
                    intro
                    suggestions
                    disclaimer
                    answeredBy
                } else {
                    conversation(inlineEvidence: true)
                }
            }
        }
    }

    @ViewBuilder
    private var petRow: some View {
        if let pet {
            PetContextRow(pet: pet, detail: pet.contextLine(settings: settings)) {
                router.present(.petSwitcher)
            }
            .accessibilityIdentifier("ask.pet")
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            if let pet {
                Text("Ask about \(pet.name)’s care, or tell Miago what to do")
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Miago can log, change and delete things for you, and you can undo each one. Answers use \(pet.name)’s record and published guidelines.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            } else {
                EmptyStateView(icon: "sparkles", title: "Add a pet first", message: "Tell Miago about your cat or dog, or add one yourself.") {
                    Button("Add a pet") {
                        router.present(.addPet(preparing: false))
                    }
                    .buttonStyle(.miago(.primary, fullWidth: false))
                    .accessibilityIdentifier("ask.addPet")
                }
            }
            if !model.isReady {
                ModelOffCard(readiness: model.readiness, onSetUp: openSetup)
                    .padding(.top, Space.s8)
            }
        }
    }

    @ViewBuilder
    private var suggestions: some View {
        if let pet {
            ScreenSection("Try asking") {
                RowGroup {
                    ForEach(suggestedQuestions(pet), id: \.self) { question in
                        Button {
                            send(question)
                        } label: {
                            DetailRow(title: Text(verbatim: question))
                        }
                        .buttonStyle(.plain)
                        .disabled(session.isWorking)
                        .accessibilityIdentifier("ask.suggestion")
                    }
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

    private var disclaimer: some View {
        BannerView("Guidance, not a diagnosis", message: "AI advice can be wrong. Miago can’t examine your pet or suggest medicines. If you’re worried, see a vet.", tone: .neutral, icon: "info.circle.fill")
    }

    private var answeredBy: some View {
        Text("Answered by \(model.modelName).")
            .font(.mFootnote)
            .foregroundStyle(.mTextSecondary)
    }

    @ViewBuilder
    private func conversation(inlineEvidence: Bool) -> some View {
        ForEach(session.turns) { turn in
            VStack(alignment: .leading, spacing: Space.s12) {
                questionBubble(turn)
                reply(turn, inlineEvidence: inlineEvidence || turn.id != session.turns.first?.id)
            }
        }
    }

    private func questionBubble(_ turn: AgentTurn) -> some View {
        VStack(alignment: .trailing, spacing: Space.s8) {
            if let data = turn.attachment, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityLabel(Text("Attached photo"))
            }
            Text(verbatim: turn.question)
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
                .padding(.horizontal, Space.s16)
                .padding(.vertical, Space.s12)
                .background(Color.mAccentSubtle, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityIdentifier("ask.question")
        }
        .frame(maxWidth: 420, alignment: .trailing)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.leading, Space.s40)
    }

    @ViewBuilder
    private func reply(_ turn: AgentTurn, inlineEvidence: Bool) -> some View {
        if let result = turn.warning {
            warning(result, petName: turn.warningPetName)
        }
        if turn.warning == nil, let earlier = turn.earlierWarning, turn.answer != nil || !turn.say.isEmpty || !turn.advice.isEmpty || turn.removedAdvice {
            Banner.View(tone: earlier == .emergency ? .urgent : .caution, icon: "stethoscope", title: turn.earlierWarningPetName.isEmpty ? "An earlier vet warning still applies" : "An earlier vet warning for \(turn.earlierWarningPetName) still applies", message: nil) {
                Text(earlier == .emergency ? "See a vet now. Don’t wait." : "Arrange to see a vet today. Don’t leave it for later.")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .accessibilityIdentifier("ask.earlierWarning")
        }
        ForEach(turn.activities) { activity in
            activityCard(activity, turn: turn)
            if let result = activity.warning, result.urgency > (turn.warning?.urgency ?? .monitor) {
                warning(result, petName: pets.first { $0.id == activity.petID ?? turn.petID }?.name ?? "")
            }
        }
        if !turn.say.isEmpty || !turn.advice.isEmpty || ((turn.leftSomethingOut || turn.removedAdvice) && turn.answer == nil) {
            VStack(alignment: .leading, spacing: Space.s8) {
                ModelChip(name: model.modelName)
                if !turn.say.isEmpty {
                    modelText(turn.say, identifier: "ask.say")
                }
                if !turn.advice.isEmpty {
                    Text("AI advice")
                        .font(.mFootnoteEmphasized)
                        .foregroundStyle(.mTextSecondary)
                    modelText(turn.advice, identifier: "ask.advice")
                }
                if turn.leftSomethingOut { LeftOutBanner() }
                if turn.removedAdvice { removedAdviceNote }
            }
            .miagoCard()
        }
        if let answer = turn.answer {
            VStack(alignment: .leading, spacing: Space.s8) {
                ModelChip(name: model.modelName)
                if !answer.text.isEmpty {
                    modelText(answer.text, identifier: "ask.answer")
                }
                if turn.leftSomethingOut { LeftOutBanner() }
                if turn.removedAdvice { removedAdviceNote }
                if inlineEvidence { evidence(answer, turn: turn) }
            }
            .miagoCard()
            if inlineEvidence { vetBanner }
        }
        if let failure = turn.failure {
            if failure == .modelUnavailable, !model.isReady {
                ModelOffCard(readiness: model.readiness, onSetUp: openSetup)
            } else {
                ModelFailureView(failure: failure, modelName: model.modelName, title: "Couldn’t get an answer") {
                    Task { await session.retry(turn.id, stage: stage) }
                }
                .miagoCard()
            }
        }
        if turn.isWorking {
            ModelTextCard(state: .working, modelName: model.modelName, workingText: "Looking through the record…", onRetry: {})
        }
    }

    private var removedAdviceNote: some View {
        BannerView("Advice left out", message: "It played down a vet warning, so Miago removed it.", tone: .caution, icon: "stethoscope")
            .accessibilityIdentifier("ask.adviceRemoved")
    }

    private func modelText(_ text: String, identifier: String) -> some View {
        Text(verbatim: text)
            .font(.mSubheadline)
            .foregroundStyle(.mTextPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(identifier)
    }

    private func activityCard(_ activity: AgentActivity, turn: AgentTurn) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            HStack(alignment: .top, spacing: Space.s12) {
                Image(systemName: symbol(activity.status))
                    .foregroundStyle(activity.status == .notDone ? Tone.caution.foreground : Tone.ok.foreground)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: activity.title)
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("ask.activity")
                    if !activity.detail.isEmpty {
                        Text(verbatim: activity.detail)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("ask.activity.detail")
                    }
                    status(activity.status)
                }
                Spacer(minLength: 0)
            }
            ForEach(activity.alerts, id: \.self) { alert in
                Banner.View(tone: .urgent, icon: "stethoscope", title: "See a vet", message: nil) {
                    Text(verbatim: alert)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            if let message = activity.undoMessage {
                Text(verbatim: message)
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if activity.canUndo || activity.link != nil {
                FlowLayout {
                    if activity.canUndo {
                        Button {
                            session.undo(turn: turn.id, activity: activity.id, stage: stage)
                        } label: {
                            Label("Undo", systemImage: "arrow.uturn.backward")
                        }
                        .buttonStyle(.miagoSmall)
                        .disabled(session.isWorking)
                        .accessibilityIdentifier("ask.undo")
                    }
                    if let link = activity.link, activity.status != .undone {
                        Button("Open") {
                            open(link)
                        }
                        .buttonStyle(.miagoSmallOutline)
                        .accessibilityIdentifier("ask.open")
                    }
                }
            }
        }
        .miagoCard()
    }

    private func symbol(_ status: AgentActivity.Status) -> String {
        switch status {
        case .done: "checkmark.circle.fill"
        case .opened: "arrow.up.forward.circle.fill"
        case .notDone: "exclamationmark.circle.fill"
        case .undone: "arrow.uturn.backward.circle.fill"
        }
    }

    @ViewBuilder
    private func status(_ status: AgentActivity.Status) -> some View {
        switch status {
        case .notDone:
            Text("Not done")
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
                .accessibilityIdentifier("ask.notDone")
        case .undone:
            Text("Undone")
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
                .accessibilityIdentifier("ask.undone")
        case .done, .opened:
            EmptyView()
        }
    }

    private func hasEvidence(_ answer: ModelAnswer) -> Bool {
        !answer.usedRecordLines.isEmpty || !answer.usedReferences.isEmpty
    }

    @ViewBuilder
    private func evidence(_ answer: ModelAnswer, turn: AgentTurn) -> some View {
        let labels = answer.usedRecordLines.compactMap { turn.record.indices.contains($0) ? turn.record[$0].label : nil }
        if !labels.isEmpty {
            Text("From \(pets.first { $0.id == turn.petID }?.name ?? "")’s record")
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

    @ViewBuilder
    private var vetBanner: some View {
        if let pet {
            let message: LocalizedStringKey = pet.species == .cat
                ? "\(pet.name) is also eating less, hiding, or hard to wake. Those signs need a vet, not an answer here."
                : "\(pet.name) is also eating less, unusually quiet, or hard to wake. Those signs need a vet, not an answer here."
            BannerView("See a vet if", message: message, tone: .caution, icon: "stethoscope")
        }
    }

    @ViewBuilder
    private func warning(_ result: TriageResult, petName: String) -> some View {
        let emergency = result.urgency == .emergency
        let driver = result.drivers.first { $0.urgency == result.urgency } ?? result.drivers.first
        let explanation = driver.map { SymptomText.explanation($0.reason, petName: petName.isEmpty ? String(localized: "your pet") : petName) } ?? ""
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

    private var composer: some View {
        @Bindable var session = session
        return VStack(alignment: .leading, spacing: Space.s8) {
            if let data = session.attachment, let image = UIImage(data: data) {
                HStack(spacing: Space.s8) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityLabel(Text("Attached photo"))
                    Button("Remove photo") {
                        session.attachment = nil
                        pickerItem = nil
                    }
                    .buttonStyle(.miagoSmallOutline)
                    .accessibilityIdentifier("ask.removePhoto")
                }
            }
            if photoFailed {
                Text("Miago couldn’t read that photo.")
                    .font(.mCaption)
                    .foregroundStyle(.mTextSecondary)
            }
            HStack(alignment: .bottom, spacing: Space.s8) {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    AttachPhotoIcon()
                }
                .accessibilityLabel(Text("Attach a photo"))
                .accessibilityIdentifier("ask.photo")
                TextField("Ask or tell Miago", text: $session.draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.mBody)
                    .focused($fieldFocused)
                    .submitLabel(.send)
                    .onSubmit { send(session.draft) }
                    .padding(.horizontal, Space.s16)
                    .padding(.vertical, Space.s12)
                    .frame(minHeight: 48)
                    .background(.mCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.mBorder, lineWidth: 1) }
                    .accessibilityIdentifier("ask.field")
                Button {
                    send(session.draft)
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
    }

    private var canSend: Bool {
        !session.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !session.isWorking
    }

    private func openSetup() {
        if case .providerNeedsConsent(let provider) = model.readiness {
            router.present(.providerConsent(provider.id))
        } else {
            router.push(.settingsModel)
        }
    }

    private func open(_ link: AgentLink) {
        switch link {
        case .route(let route): router.push(route)
        case .sheet(let sheet): router.present(sheet)
        case .share(let document): session.share(document, stage: stage)
        }
    }

    private func attach(_ item: PhotosPickerItem) async {
        photoFailed = false
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let prepared = PhotoCodec.prepared(image) else {
            photoFailed = true
            return
        }
        session.attachment = prepared
    }

    private func send(_ text: String) {
        guard !session.isWorking else { return }
        fieldFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        pickerItem = nil
        let stage = stage
        Task { await session.send(text, stage: stage) }
    }
}

private struct AttachPhotoIcon: View {
    var body: some View {
        Image(systemName: "photo")
            .font(.body.weight(.semibold))
            .foregroundStyle(.mTextPrimary)
            .frame(width: 48, height: 48)
            .background(.mCard, in: Circle())
    }
}
