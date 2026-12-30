import MiagoKit
import SwiftData
import SwiftUI

struct MemoriesScreen: View {
    var body: some View {
        JourneyPetGate { pet in
            MemoriesContent(pet: pet)
                .id(pet.id)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

struct MemoryYear: Identifiable {
    let year: Int
    let memories: [Memory]

    var id: Int { year }

    static func grouped(_ memories: [Memory], calendar: Calendar = .current) -> [MemoryYear] {
        Dictionary(grouping: memories) { calendar.component(.year, from: $0.date) }
            .map { MemoryYear(year: $0.key, memories: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.year > $1.year }
    }
}

private struct MemoriesContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @State private var selected: Memory?
    @State private var sharedBook: SharedFile?
    @State private var exportFailed = false

    private var tone: Tone { pet.status == .comfortCare || pet.status == .remembered ? .memorial : .accent }

    var body: some View {
        let years = MemoryYear.grouped(pet.memories ?? [])
        let lookbacks = Array(pet.lookbacks().prefix(4))
        Group {
            if years.isEmpty {
                ScreenScroll {
                    EmptyStateView(
                        icon: "photo.on.rectangle.angled",
                        tone: tone,
                        title: "Their story starts here",
                        message: "Write a first page or add a photo. Milestones like the first day home are saved for you."
                    ) {
                        addButton
                    }
                    .padding(.top, Space.s40)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("memories.empty")
                }
            } else {
                ScreenScroll(maxWidth: 960) {
                    if exportFailed {
                        BannerView(
                            "The keepsake book couldn’t be made",
                            message: "Nothing was changed. Check storage space and try again.",
                            tone: .neutral,
                            icon: "exclamationmark.circle.fill"
                        )
                    }
                    if !lookbacks.isEmpty {
                        VStack(alignment: .leading, spacing: LayoutMetrics.cardSpacing) {
                            Text("Around this day")
                                .font(.mTitle3)
                                .foregroundStyle(.mTextPrimary)
                                .padding(.horizontal, Space.s4)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(lookbacks, id: \.memory.id) { item in
                                Button {
                                    selected = item.memory
                                } label: {
                                    DiaryLookbackRow(memory: item.memory, kind: item.kind, tone: tone)
                                }
                                .buttonStyle(.miagoPressable)
                                .accessibilityIdentifier("memories.lookback")
                            }
                        }
                    }
                    ForEach(years) { year in
                        VStack(alignment: .leading, spacing: LayoutMetrics.cardSpacing) {
                            Text(verbatim: String(year.year))
                                .font(.mTitle3)
                                .foregroundStyle(.mTextPrimary)
                                .padding(.horizontal, Space.s4)
                                .accessibilityAddTraits(.isHeader)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: LayoutMetrics.cardSpacing, alignment: .top)], spacing: LayoutMetrics.cardSpacing) {
                                ForEach(year.memories) { memory in
                                    Button {
                                        selected = memory
                                    } label: {
                                        MemoryCard(memory: memory, petName: pet.displayName)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("memories.card")
                                }
                            }
                        }
                    }
                }
                .bottomActions {
                    addButton
                }
            }
        }
        .navigationTitle(pet.storyTitle)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    share()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(years.isEmpty)
                .accessibilityLabel(Text("Share a keepsake book"))
                .accessibilityIdentifier("memories.share")
            }
        }
        .sheet(item: $selected) { memory in
            MemoryDetailSheet(pet: pet, memory: memory)
                .miagoSheet()
        }
        .sheet(item: $sharedBook) { file in
            ActivityShareSheet(items: [file.url])
        }
    }

    private var addButton: some View {
        Button {
            router.present(.addMemory(isLetter: false))
        } label: {
            Label("Write in the diary", systemImage: "square.and.pencil")
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("memories.add")
    }

    private func share() {
        do {
            sharedBook = SharedFile(url: try KeepsakeBook.write(for: pet))
            exportFailed = false
        } catch {
            exportFailed = true
        }
    }
}

struct MemoryCard: View {
    let memory: Memory
    let petName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if memory.photo != nil, !memory.isLetter {
                Color.clear
                    .aspectRatio(16 / 10, contentMode: .fit)
                    .overlay { PhotoView(data: memory.photo) }
                    .clipped()
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: Space.s4) {
                if memory.isLetter {
                    HStack(spacing: Space.s4) {
                        Image(systemName: "envelope.fill")
                            .font(.caption2.weight(.semibold))
                            .accessibilityHidden(true)
                        Text("A note to \(petName)")
                            .font(.mCaptionEmphasized)
                    }
                    .foregroundStyle(Tone.memorial.foreground)
                    Text(verbatim: memory.caption)
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                        .lineLimit(6)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                            caption
                            Spacer(minLength: Space.s8)
                            milestone
                        }
                        VStack(alignment: .leading, spacing: Space.s4) {
                            caption
                            milestone
                        }
                    }
                }
                Text(verbatim: Fmt.fullDay(memory.date))
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .multilineTextAlignment(.leading)
            .padding(Space.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(memory.isLetter ? Tone.memorial.background : Color.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .miagoCardShadow()
        .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var caption: some View {
        if !memory.caption.isEmpty {
            Text(verbatim: memory.caption)
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
        } else {
            Text("Photo")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
        }
    }

    @ViewBuilder private var milestone: some View {
        if memory.isMilestone {
            Chip("Milestone", tone: .accent, icon: "star.fill")
        }
    }
}

private struct MemoryDetailSheet: View {
    let pet: Pet
    let memory: Memory
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var isEditing = false
    @State private var confirmsDelete = false

    var body: some View {
        if memory.isDeleted || memory.modelContext == nil {
            Color.clear.miagoScreenBackground()
        } else if isEditing {
            MemoryForm(pet: pet, existing: memory, isLetter: memory.isLetter) { _ in
                isEditing = false
            }
        } else {
            detail
        }
    }

    private var detail: some View {
        NavigationStack {
            ScreenScroll(spacing: Space.s16) {
                if memory.photo != nil, !memory.isLetter {
                    PhotoCodec.image(from: memory.photo).map { image in
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                            .accessibilityLabel(memory.caption.isEmpty ? Text("Photo") : Text(verbatim: memory.caption))
                    }
                }
                VStack(alignment: .leading, spacing: Space.s8) {
                    if memory.isLetter {
                        Chip("A note to \(pet.displayName)", tone: .memorial, icon: "envelope.fill")
                    } else if memory.isMilestone {
                        Chip("Milestone", tone: .accent, icon: "star.fill")
                    }
                    if !memory.caption.isEmpty {
                        Text(verbatim: memory.caption)
                            .font(memory.isLetter ? .mBody : .mTitle3)
                            .foregroundStyle(.mTextPrimary)
                            .textSelection(.enabled)
                    }
                    Text(verbatim: Fmt.fullDay(memory.date))
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("memory.detail")
                Button("Edit") {
                    isEditing = true
                }
                .buttonStyle(.miagoSecondary)
                .accessibilityIdentifier("memory.edit")
                Button(memory.isLetter ? "Delete this note" : "Delete this page") {
                    confirmsDelete = true
                }
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("memory.delete")
            }
            .navigationTitle(memory.isLetter ? Text("Note") : Text("Diary page"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Text("Close"))
                }
            }
            .confirmationDialog(
                memory.isLetter ? Text("Delete this note?") : Text("Delete this page?"),
                isPresented: $confirmsDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    JourneyActions.deleteMemory(memory, in: context)
                }
                Button("Keep it", role: .cancel) {}
            } message: {
                Text("It will be removed from \(pet.displayName)’s story. This can’t be undone.")
            }
        }
    }
}
