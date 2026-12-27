import MiagoKit
import SwiftData
import SwiftUI

struct AddSnackSheet: View {
    let planItemID: UUID?
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            AddSnackForm(pet: pet, planItem: pet.sortedSnackPlan.first { $0.id == planItemID })
        } else {
            SheetScaffold(title: "Log a snack") {
                EmptyStateView(icon: "carrot.fill", tone: .caution, title: "No pet yet", message: "Add a pet first, then log their snacks here.")
            }
        }
    }
}

enum CareSnackPicker {
    static func recentFirst(_ items: [SnackItem], logs: [SnackLog]) -> [SnackItem] {
        var lastLogged: [String: Date] = [:]
        for log in logs where !log.isDeleted {
            if let known = lastLogged[log.name], known >= log.date { continue }
            lastLogged[log.name] = log.date
        }
        return items.sorted { lhs, rhs in
            let left = lastLogged[lhs.name] ?? .distantPast
            let right = lastLogged[rhs.name] ?? .distantPast
            if left != right { return left > right }
            return lhs.createdAt < rhs.createdAt
        }
    }

    static func perPiece(_ item: SnackItem) -> String {
        guard item.kcalPerPiece > 0 else { return String(localized: "kcal not known") }
        let unit = item.pieceName.isEmpty ? String(localized: "piece") : item.pieceName
        let base = String(localized: "\(CareFmt.kcalNumber(item.kcalPerPiece)) kcal per \(unit)")
        return item.kcalSourceNote.isEmpty ? base : "\(base) · \(item.kcalSourceNote)"
    }
}

private struct AddSnackForm: View {
    let pet: Pet
    let planItem: SnackPlanItem?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var selectedID: UUID?
    @State private var pieces = 1
    @State private var isAddingNew: Bool
    @State private var newName = ""
    @State private var newKcalText = ""
    @State private var newUnit = ""
    @State private var showsNewErrors = false
    @State private var saveFailed = false

    init(pet: Pet, planItem: SnackPlanItem?) {
        self.pet = pet
        self.planItem = planItem
        let items = CareSnackPicker.recentFirst(pet.sortedSnackItems, logs: pet.snackLogs ?? [])
        let planned = planItem.flatMap { plan in items.first { $0.name == plan.snackName } }
        let initial = planned ?? items.first
        _selectedID = State(initialValue: initial?.id)
        _isAddingNew = State(initialValue: items.isEmpty)
        if let planned, let planItem, planned.kcalPerPiece > 0, planItem.approxKcal > 0 {
            _pieces = State(initialValue: max(1, Int((planItem.approxKcal / planned.kcalPerPiece).rounded())))
        } else if let initial, let last = (pet.snackLogs ?? []).filter({ !$0.isDeleted && $0.name == initial.name }).max(by: { $0.date < $1.date }) {
            _pieces = State(initialValue: max(1, Int(last.pieces.rounded())))
        }
    }

    private var items: [SnackItem] {
        CareSnackPicker.recentFirst(pet.sortedSnackItems, logs: pet.snackLogs ?? [])
    }

    private var selected: SnackItem? {
        items.first { $0.id == selectedID }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        let now = Date.now
        let usedKcal = pet.snackKcal(on: now)
        let allowanceKcal = pet.status == .active ? pet.careSnackSummary(now: now).allowance?.day.allowanceKcal : nil
        SheetScaffold(title: "Log a snack", confirmTitle: "Save", confirmDisabled: selected == nil || isAddingNew, onConfirm: save) {
            if saveFailed { CareSaveFailedBanner() }
            searchField
            if !trimmedQuery.isEmpty {
                searchResults
            }
            if let planItem {
                let planText = String(localized: "\(planItem.title.isEmpty ? String(localized: "Planned snack") : planItem.title) · planned for \(CareFmt.time(minuteOfDay: planItem.minuteOfDay))")
                Chip("\(planText)", tone: .caution, icon: "calendar")
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: planText))
                    .accessibilityIdentifier("snack.planned")
            }
            if isAddingNew {
                newSnackForm
            } else if let selected {
                selectedCard(selected, usedKcal: usedKcal, allowanceKcal: allowanceKcal)
                let added = selected.kcalPerPiece * Double(pieces)
                if let allowanceKcal, CareSnacks.takesOver(usedKcal: usedKcal, addedKcal: added, allowanceKcal: allowanceKcal) {
                    BannerView(
                        "\(CareSnacks.overTitle(petName: pet.name, usedKcal: usedKcal, addedKcal: added, kcalPerPiece: selected.kcalPerPiece, allowanceKcal: allowanceKcal))",
                        message: "\(CareSnacks.overMessage(laterPlanTitle: laterPlanTitle(now: now)))",
                        tone: .caution,
                        icon: "exclamationmark.triangle.fill"
                    )
                    .accessibilityIdentifier("snack.overNotice")
                }
            }
            if !isAddingNew {
                recentList
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: Space.s8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.mTextSecondary)
                .accessibilityHidden(true)
            TextField("Search or add a snack", text: $query)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.search)
                .accessibilityIdentifier("snack.search")
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.mTextTertiary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear search"))
            }
        }
        .font(.mBody)
        .padding(.horizontal, Space.s12)
        .frame(minHeight: 48)
        .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
    }

    private var searchResults: some View {
        let matches = items.filter { $0.name.localizedCaseInsensitiveContains(trimmedQuery) }
        let hasExact = items.contains { $0.name.compare(trimmedQuery, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        return RowGroup {
            ForEach(matches) { item in
                itemRow(item)
            }
            if !hasExact {
                Button {
                    newName = trimmedQuery
                    query = ""
                    isAddingNew = true
                } label: {
                    DetailRow(icon: "plus", tone: .caution, title: Text("Add “\(trimmedQuery)” as a new snack"), showsChevron: false)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("snack.addFromSearch")
            }
        }
    }

    private func itemRow(_ item: SnackItem) -> some View {
        Button {
            select(item)
        } label: {
            HStack(spacing: Space.s12) {
                Text(verbatim: item.name)
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: item.kcalPerPiece > 0 ? Fmt.kcal(item.kcalPerPiece) : String(localized: "kcal not known"))
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }
            .padding(.vertical, Space.s12)
            .padding(.horizontal, Space.s16)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("snack.item")
    }

    private func selectedCard(_ item: SnackItem, usedKcal: Double, allowanceKcal: Double?) -> some View {
        let added = item.kcalPerPiece * Double(pieces)
        let isOver = CareSnacks.takesOver(usedKcal: usedKcal, addedKcal: added, allowanceKcal: allowanceKcal)
        return VStack(alignment: .leading, spacing: Space.s12) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: Space.s12) {
                    selectedTitle(item)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    stepper(item)
                }
                VStack(alignment: .leading, spacing: Space.s12) {
                    selectedTitle(item)
                    stepper(item)
                }
            }
            Divider().overlay(Color.mBorder)
            valueLine(Text("This snack"), value: item.kcalPerPiece > 0 ? Fmt.kcal(added) : String(localized: "kcal not known"), tone: nil)
                .accessibilityIdentifier("snack.thisSnack")
            valueLine(
                Text("Today after this"),
                value: CareSnacks.afterThis(usedKcal: usedKcal, addedKcal: added, allowanceKcal: allowanceKcal),
                tone: isOver ? .caution : nil
            )
            .accessibilityIdentifier("snack.afterThis")
            if item.kcalPerPiece <= 0 {
                WhyLine(text: String(localized: "Not counted in today’s total, because the kcal on the pack isn’t known."))
            }
        }
        .miagoCard()
    }

    private func selectedTitle(_ item: SnackItem) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: item.name)
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
            Text(verbatim: CareSnackPicker.perPiece(item))
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("snack.selected")
    }

    private func stepper(_ item: SnackItem) -> some View {
        HStack(spacing: 0) {
            Button {
                pieces = max(1, pieces - 1)
            } label: {
                Image(systemName: "minus")
                    .font(.footnote.weight(.bold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .disabled(pieces <= 1)
            .accessibilityLabel(Text("One fewer"))
            .accessibilityIdentifier("snack.minus")
            Text(verbatim: "\(pieces)")
                .font(.mBodyEmphasized)
                .monospacedDigit()
                .frame(minWidth: 24)
                .accessibilityLabel(Text(verbatim: CareFmt.pieces(Double(pieces), unit: item.pieceName)))
                .accessibilityIdentifier("snack.pieces")
            Button {
                pieces = min(99, pieces + 1)
            } label: {
                Image(systemName: "plus")
                    .font(.footnote.weight(.bold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text("One more"))
            .accessibilityIdentifier("snack.plus")
        }
        .buttonStyle(.plain)
        .foregroundStyle(.mTextPrimary)
        .background(.mSunken, in: Capsule())
    }

    private func valueLine(_ title: Text, value: String, tone: Tone?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
            title
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            Spacer(minLength: Space.s8)
            Text(verbatim: value)
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(tone?.foreground ?? Color.mTextPrimary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private var newSnackForm: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            Text("New snack")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            MiagoField(label: "Name", error: showsNewErrors && newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Enter a name for the snack." : nil) {
                TextField("e.g. the name on the pack", text: $newName)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityIdentifier("snack.new.name")
            }
            MiagoField(label: "kcal per piece, from the pack (optional)", error: showsNewErrors && newKcalError ? "Enter a number, or leave it empty if the pack doesn’t say." : nil) {
                TextField("e.g. 6", text: $newKcalText)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("snack.new.kcal")
            }
            MiagoField(label: "What one piece is called (optional)") {
                TextField("e.g. stick", text: $newUnit)
                    .textInputAutocapitalization(.never)
                    .accessibilityIdentifier("snack.new.unit")
            }
            WhyLine(text: String(localized: "Without kcal the snack is still logged, but it can’t count towards today’s total."))
            Button("Add this snack") {
                addNew()
            }
            .buttonStyle(.miagoTonal)
            .accessibilityIdentifier("snack.new.add")
            if !items.isEmpty {
                Button("Cancel") {
                    isAddingNew = false
                    showsNewErrors = false
                }
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("snack.new.cancel")
            }
        }
        .miagoCard()
    }

    private var newKcalError: Bool {
        let text = newKcalText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        guard let value = CareNumber.parse(text) else { return true }
        return value < 0 || !value.isFinite
    }

    @ViewBuilder private var recentList: some View {
        let others = items.filter { $0.id != selectedID }
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(others.isEmpty ? "More" : "Recent")
            RowGroup {
                ForEach(others) { item in
                    itemRow(item)
                }
                Button {
                    isAddingNew = true
                } label: {
                    DetailRow(icon: "plus", tone: .accent, title: Text("Add a new snack"), showsChevron: false)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("snack.addNew")
            }
        }
    }

    private func laterPlanTitle(now: Date) -> String? {
        let logged = Set(pet.snackLogs(on: now).compactMap(\.planItemID))
        let minute = Fmt.minuteOfDay(now)
        return pet.sortedSnackPlan.first { item in
            item.isEnabled && item.id != planItem?.id && !logged.contains(item.id) && item.minuteOfDay > minute
        }?.title
    }

    private func select(_ item: SnackItem) {
        selectedID = item.id
        pieces = 1
        query = ""
        isAddingNew = false
    }

    private func addNew() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !newKcalError else {
            showsNewErrors = true
            return
        }
        let kcal = CareNumber.parse(newKcalText) ?? 0
        let item = SnackItem(name: name, kcalPerPiece: kcal, kcalSourceNote: kcal > 0 ? String(localized: "from the pack") : "")
        item.pieceName = newUnit.trimmingCharacters(in: .whitespacesAndNewlines)
        item.pet = pet
        context.insert(item)
        guard CareSave.commit(context) else {
            saveFailed = true
            return
        }
        newName = ""
        newKcalText = ""
        newUnit = ""
        showsNewErrors = false
        select(item)
    }

    private func save() {
        guard let selected else { return }
        if saveFailed, context.hasChanges {
            saveFailed = !CareSave.commit(context)
            if !saveFailed { dismiss() }
            return
        }
        CareActions.logSnack(
            name: selected.name,
            pieces: Double(pieces),
            kcal: max(0, selected.kcalPerPiece) * Double(pieces),
            planItemID: planItem?.id,
            for: pet,
            in: context
        )
        if context.hasChanges {
            saveFailed = true
        } else {
            dismiss()
        }
    }
}
