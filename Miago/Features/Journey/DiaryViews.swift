import MiagoKit
import PetStudio
import SwiftUI

extension Pet {
    var diaryTone: Tone { status == .comfortCare || status == .remembered ? .memorial : .accent }
}

struct DiaryPromptCard: View {
    let invitation: DiaryInvitation
    let tone: Tone
    let showsOpenings: Bool
    let onPick: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .top, spacing: Space.s12) {
                IconTile(systemName: "text.book.closed.fill", tone: tone)
                Text(verbatim: invitation.question)
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("diary.prompt")
            }
            if showsOpenings {
                VStack(alignment: .leading, spacing: Space.s8) {
                    Text("Start with")
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                    ForEach(invitation.openings, id: \.self) { opening in
                        Button {
                            onPick(opening)
                        } label: {
                            Text(verbatim: opening.trimmingCharacters(in: .whitespaces) + "…")
                                .font(.mSubheadlineEmphasized)
                                .foregroundStyle(tone.foreground)
                                .multilineTextAlignment(.leading)
                                .padding(.horizontal, Space.s12)
                                .padding(.vertical, Space.s8)
                                .frame(minHeight: 44)
                                .background(tone.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.miagoPressable)
                        .accessibilityHint(Text("Puts these words in the page"))
                        .accessibilityIdentifier("diary.opening")
                    }
                }
            }
        }
        .miagoCard()
    }
}

struct DiaryTextField: View {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    let dictation: DictationController
    let tone: Tone
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            MiagoField(label: "Today’s page") {
                TextField("What happened?", text: typed, axis: .vertical)
                    .lineLimit(4...14)
                    .focused(isFocused)
                    .padding(.vertical, Space.s12)
                    .accessibilityIdentifier("memory.caption")
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) {
                    micButton
                    languageMenu
                }
                VStack(alignment: .leading, spacing: Space.s8) {
                    micButton
                    languageMenu
                }
            }
            if dictation.isBusy {
                Text("The words appear as you speak. You can change them before saving. The sound is not kept.")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityIdentifier("diary.dictationNote")
            }
            if case .stopped(let problem) = dictation.state {
                problemBanner(problem)
            }
        }
    }

    private var typed: Binding<String> {
        Binding(get: { text }, set: { next in
            guard next != text else { return }
            if dictation.isBusy { dictation.cancel() }
            text = next
        })
    }

    private var micButton: some View {
        Button {
            if dictation.isBusy {
                Task { await dictation.finish() }
            } else {
                isFocused.wrappedValue = false
                dictation.start(after: text) { text = $0 }
            }
        } label: {
            HStack(spacing: Space.s8) {
                switch dictation.state {
                case .preparing:
                    ProgressView().tint(tone.foreground)
                    Text("Getting ready")
                case .listening:
                    Image(systemName: "waveform")
                        .symbolEffect(.variableColor.iterative, isActive: !reduceMotion)
                        .accessibilityHidden(true)
                    Text("Stop")
                default:
                    Image(systemName: "mic.fill").accessibilityHidden(true)
                    Text("Speak")
                }
            }
        }
        .buttonStyle(.miago(.tonal, fullWidth: false))
        .accessibilityLabel(dictation.isBusy ? Text("Stop dictation") : Text("Speak instead of typing"))
        .accessibilityIdentifier("diary.speak")
    }

    private var languageMenu: some View {
        Menu {
            Picker(selection: Binding(get: { dictation.language }, set: { dictation.language = $0 })) {
                Text(verbatim: "简体中文").tag(DictationLanguage.simplifiedChinese)
                Text(verbatim: "English").tag(DictationLanguage.english)
            } label: {
                Text("Spoken language")
            }
        } label: {
            HStack(spacing: Space.s4) {
                Text(verbatim: dictation.language == .english ? "English" : "简体中文")
                Image(systemName: "chevron.up.chevron.down").font(.caption).accessibilityHidden(true)
            }
            .font(.mSubheadlineEmphasized)
            .foregroundStyle(.mTextSecondary)
            .padding(.horizontal, Space.s12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .disabled(dictation.isBusy)
        .accessibilityLabel(Text("Spoken language"))
        .accessibilityValue(Text(verbatim: dictation.language == .english ? "English" : "简体中文"))
        .accessibilityIdentifier("diary.language")
    }

    @ViewBuilder private func problemBanner(_ problem: DictationProblem) -> some View {
        switch problem {
        case .microphoneDenied:
            settingsBanner("Microphone access is off", "You can keep typing. To speak instead, turn on the microphone for Miago in Settings.")
        case .speechDenied:
            settingsBanner("Speech recognition is off", "You can keep typing. To speak instead, turn on speech recognition for Miago in Settings.")
        case .unavailable:
            BannerView("Speech recognition isn’t available right now", message: "You can keep typing.", tone: .neutral, icon: "mic.slash.fill")
                .accessibilityIdentifier("diary.dictationProblem")
        case .interrupted, .failed:
            BannerView("Dictation stopped", message: "Your words so far are kept. Tap Speak to go on, or keep typing.", tone: .neutral, icon: "mic.slash.fill")
                .accessibilityIdentifier("diary.dictationProblem")
        }
    }

    private func settingsBanner(_ title: LocalizedStringKey, _ message: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            BannerView(title, message: message, tone: .neutral, icon: "mic.slash.fill")
                .accessibilityIdentifier("diary.dictationProblem")
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.miago(.plain, fullWidth: false))
            .accessibilityIdentifier("diary.openSettings")
        }
    }
}

struct DiaryReactionView: View {
    let pet: Pet
    let look: StageLook
    let memory: Memory
    let onDone: () -> Void
    @State private var cue: StageCue?
    @State private var phase = DayPhase.current()
    @State private var line = ""

    var body: some View {
        ZStack {
            StageBackdrop(phase: phase)
                .ignoresSafeArea()
            PetFigureView(pet: pet, look: look, phase: awakePhase, framing: .room, cue: cue)
        }
        .safeAreaBar(edge: .bottom, spacing: 0) {
            VStack(spacing: Space.s12) {
                Text(verbatim: line)
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("diary.reaction")
                Text("Saved in \(pet.displayName)’s diary")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                Button("Done", action: onDone)
                    .buttonStyle(.miagoPrimary)
                    .accessibilityIdentifier("diary.done")
            }
            .frame(maxWidth: LayoutMetrics.readableWidth)
            .padding(.horizontal, LayoutMetrics.screenPadding)
            .padding(.vertical, Space.s16)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            guard cue == nil else { return }
            let mood = memory.mood ?? .calm
            cue = StageCue(mood)
            line = FigureText.reaction(mood, pet: pet)
            AccessibilityNotification.ScreenChanged().post()
        }
    }

    private var awakePhase: DayPhase { phase == .night ? .evening : phase }
}

struct DiaryLookbackRow: View {
    let memory: Memory
    let kind: DiaryLookbackKind
    let tone: Tone

    var body: some View {
        HStack(spacing: Space.s12) {
            if memory.photo != nil {
                PhotoView(data: memory.photo)
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                    .accessibilityHidden(true)
            } else {
                IconTile(systemName: "clock.arrow.circlepath", tone: tone, size: 48)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: DiaryLookbackText.label(kind))
                    .font(.mCaptionEmphasized)
                    .foregroundStyle(tone.foreground)
                if memory.caption.isEmpty {
                    Text("Photo").font(.mHeadline).foregroundStyle(.mTextPrimary)
                } else {
                    Text(verbatim: memory.caption)
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .lineLimit(3)
                }
                Text(verbatim: Fmt.fullDay(memory.date))
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .miagoCard()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct TodayDiaryCard: View {
    let pet: Pet
    let now: Date
    let onWrite: () -> Void
    let onOpen: () -> Void

    private var todaysPage: Memory? {
        pet.diaryPages.first { Calendar.current.isDate($0.date, inSameDayAs: now) && !$0.caption.isEmpty }
    }

    var body: some View {
        if !pet.isGone { section }
    }

    private var section: some View {
        ScreenSection("Diary") {
            Button("See all", action: onOpen)
                .buttonStyle(.miagoHeaderLink)
                .accessibilityLabel(Text("See all diary pages"))
                .accessibilityIdentifier("today.diaryAll")
        } content: {
            VStack(alignment: .leading, spacing: Space.s12) {
                HStack(alignment: .top, spacing: Space.s12) {
                    IconTile(systemName: "text.book.closed.fill", tone: pet.diaryTone)
                    VStack(alignment: .leading, spacing: Space.s4) {
                        if let page = todaysPage {
                            Text("Today’s page")
                                .font(.mCaptionEmphasized)
                                .foregroundStyle(pet.diaryTone.foreground)
                            Text(verbatim: page.caption)
                                .font(.mBody)
                                .foregroundStyle(.mTextPrimary)
                                .lineLimit(3)
                                .accessibilityIdentifier("today.diaryPage")
                        } else {
                            Text(verbatim: DiaryPromptText.invitation(pet.diaryPrompt(on: now), pet: pet).question)
                                .font(.mHeadline)
                                .foregroundStyle(.mTextPrimary)
                                .accessibilityIdentifier("today.diaryPrompt")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button(action: onWrite) {
                    Label(todaysPage == nil ? "Write or speak" : "Add another moment", systemImage: "square.and.pencil")
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("today.diaryWrite")
            }
            .miagoCard()
            if let item = pet.lookbacks(on: now).first {
                Button(action: onOpen) {
                    DiaryLookbackRow(memory: item.memory, kind: item.kind, tone: pet.diaryTone)
                }
                .buttonStyle(.miagoPressable)
                .accessibilityIdentifier("today.diaryLookback")
            }
        }
    }
}
