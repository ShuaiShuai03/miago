import MiagoKit
import SwiftData
import SwiftUI

struct HealthLogScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                HealthLogContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Health log")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct HealthLogContent: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var filter: HealthLogFilter = .all
    @State private var pendingDelete: HealthLogEntry?

    private var isRemembered: Bool { pet.status == .remembered }

    var body: some View {
        let all = HealthLog.entries(for: pet, unit: settings.weightUnit)
        let days = HealthLog.grouped(all, filter: filter)
        ScreenScroll(spacing: Space.s16) {
            if !all.isEmpty {
                filterBar
            }
            if all.isEmpty {
                EmptyStateView(
                    icon: "list.bullet",
                    title: "Nothing in the log yet",
                    message: isRemembered
                        ? "Nothing was logged for \(pet.name)."
                        : "Weights, symptoms, snacks and doses appear here as you log them."
                ) {
                    if !isRemembered {
                        Button("Log something") {
                            router.present(.quickLog)
                        }
                        .buttonStyle(.miago(.primary, fullWidth: false))
                        .accessibilityIdentifier("healthLog.logFirst")
                    }
                }
                .padding(.top, Space.s24)
            } else if days.isEmpty {
                EmptyStateView(
                    icon: "line.3.horizontal.decrease",
                    title: "Nothing under \(filter.label)",
                    message: "Try another filter, or log something new."
                ) {
                    Button("Show all") {
                        filter = .all
                    }
                    .buttonStyle(.miago(.tonal, fullWidth: false))
                    .accessibilityIdentifier("healthLog.showAll")
                }
                .padding(.top, Space.s24)
                .accessibilityIdentifier("healthLog.filteredEmpty")
            } else {
                ForEach(days) { day in
                    VStack(alignment: .leading, spacing: Space.s8) {
                        GroupLabel(LocalizedStringKey(day.title))
                        RowGroup {
                            ForEach(day.entries) { entry in
                                SwipeToDelete(isEnabled: entry.canDelete && !isRemembered, deleteLabel: Text("Delete"), onDelete: { pendingDelete = entry }) {
                                    row(entry)
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                        .miagoCardShadow()
                    }
                }
            }
        }
        .toolbar {
            if !isRemembered {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        router.present(.quickLog)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Text("Quick log"))
                    .accessibilityIdentifier("healthLog.add")
                }
            }
        }
        .confirmationDialog("Delete this entry?", isPresented: deleteBinding, titleVisibility: .visible, presenting: pendingDelete) { entry in
            Button("Delete", role: .destructive) {
                HealthLog.delete(entry, from: pet, in: context)
            }
            Button("Cancel", role: .cancel) {}
        } message: { entry in
            Text(verbatim: "\(entry.title) · \(Fmt.dayAndTime(entry.date))")
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.s8) {
                ForEach(HealthLogFilter.allCases) { option in
                    let isOn = filter == option
                    Button {
                        filter = option
                    } label: {
                        Text(verbatim: option.label)
                            .font(.mSubheadlineEmphasized)
                            .foregroundStyle(isOn ? Color.mAccent : Color.mTextSecondary)
                            .padding(.horizontal, Space.s12)
                            .frame(minHeight: 36)
                            .background(isOn ? Color.mAccentSubtle : Color.mSunken, in: Capsule())
                            .contentShape(Capsule().inset(by: -4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    .accessibilityIdentifier("healthLog.filter.\(option.rawValue)")
                }
            }
            .padding(.vertical, Space.s4)
        }
        .scrollClipDisabled()
    }

    private func destination(_ entry: HealthLogEntry) -> (() -> Void)? {
        switch entry.source {
        case .weight:
            return { router.push(.weight) }
        case .bodyCondition:
            return { router.push(.bodyCondition) }
        case .symptomCheck(let id):
            return { router.push(.symptomResult(id)) }
        case .snack:
            return { HealthNavigation.openCare(.snacks, router: router) }
        case .dose(_, let treatment):
            return { router.push(.treatmentDetail(treatment)) }
        case .treatment(let id):
            return { router.push(.treatmentDetail(id)) }
        case .assessment(let id):
            return { router.push(.assessmentResult(id)) }
        case .event, .activity:
            return nil
        }
    }

    @ViewBuilder
    private func row(_ entry: HealthLogEntry) -> some View {
        let content = HStack(spacing: Space.s12) {
            IconTile(systemName: entry.icon, tone: entry.tone, size: 34)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: entry.title)
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
                if !entry.detail.isEmpty {
                    Text(verbatim: entry.detail)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: Space.s8)
            Text(verbatim: Fmt.time(entry.date))
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .contentShape(Rectangle())
        if let open = destination(entry) {
            Button(action: open) {
                content
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("healthLog.entry")
        } else {
            content
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("healthLog.entry")
        }
    }
}
