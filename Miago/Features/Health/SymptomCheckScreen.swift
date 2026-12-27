import MiagoKit
import SwiftData
import SwiftUI

enum SymptomCheckDraft {
    struct Pending {
        var symptomIDs: [String]
        var duration: SymptomDuration
    }

    static var pending: Pending?
}

struct SymptomCheckScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                SymptomCheckContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Symptom check")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct SymptomCheckContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selected: Set<SymptomID> = []
    @State private var duration: SymptomDuration = .today

    private var groups: [SymptomGroupList] {
        SymptomCatalog.grouped(for: pet.species).filter { !$0.symptoms.isEmpty }
    }

    private var isSenior: Bool {
        Triage.isSenior(profile: pet.profile, now: .now, calendar: .current)
    }

    var body: some View {
        let groups = groups
        let split = (groups.count + 1) / 2
        let senior = isSenior
        ScreenPages(spacing: Space.s16) {
            Text("What have you noticed?")
                .font(.mTitle1)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            BannerView(LocalizedStringKey(SymptomText.callNowBanner(petName: pet.name, species: pet.species)), tone: .urgent, icon: "exclamationmark.circle.fill")
                .accessibilityIdentifier("symptom.callNow")
        } leading: {
            ForEach(groups.prefix(split)) { group in
                groupSection(group, isSenior: senior)
            }
        } trailing: {
            ForEach(groups.dropFirst(split)) { group in
                groupSection(group, isSenior: senior)
            }
            VStack(alignment: .leading, spacing: Space.s8) {
                GroupLabel("Since when?")
                Picker(selection: $duration) {
                    ForEach(SymptomDuration.allCases, id: \.self) { option in
                        Text(verbatim: option.label).tag(option)
                    }
                } label: {
                    Text("Since when?")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("symptom.duration")
            }
            if typeSize.isAccessibilitySize {
                guidanceNote
            }
        }
        .bottomActions {
            Button("Check urgency") {
                check()
            }
            .buttonStyle(.miagoPrimary)
            .disabled(selected.isEmpty)
            .accessibilityIdentifier("symptom.check")
            if !typeSize.isAccessibilitySize {
                guidanceNote
            }
        }
        .onAppear {
            guard let pending = SymptomCheckDraft.pending else { return }
            SymptomCheckDraft.pending = nil
            selected.formUnion(pending.symptomIDs.compactMap(SymptomID.init(rawValue:)))
            duration = pending.duration
        }
    }

    private var guidanceNote: some View {
        Text("Guidance only. It can’t examine \(pet.name) or replace a vet.")
            .font(.mCaption)
            .foregroundStyle(.mTextSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private func groupSection(_ group: SymptomGroupList, isSenior: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(LocalizedStringKey(SymptomText.group(group.group)))
            RowGroup {
                ForEach(group.symptoms) { symptom in
                    row(symptom, isUrgent: symptom.isUrgentOnItsOwn(for: pet.species, isSenior: isSenior))
                }
            }
        }
    }

    private func row(_ symptom: Symptom, isUrgent: Bool) -> some View {
        let isOn = selected.contains(symptom.id)
        let stacksChip = typeSize.isAccessibilitySize
        return Button {
            if isOn {
                selected.remove(symptom.id)
            } else {
                selected.insert(symptom.id)
            }
        } label: {
            HStack(spacing: Space.s12) {
                CheckCircle(isOn: isOn)
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: SymptomText.name(symptom.id, species: pet.species))
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                        .multilineTextAlignment(.leading)
                    if isUrgent, stacksChip {
                        Chip("Urgent sign", tone: .urgent)
                    }
                }
                Spacer(minLength: Space.s8)
                if isUrgent, !stacksChip {
                    Chip("Urgent sign", tone: .urgent)
                        .fixedSize()
                }
            }
            .padding(.vertical, Space.s12)
            .padding(.horizontal, Space.s16)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("symptom.\(symptom.id.rawValue)")
    }

    private func check() {
        let now = Date.now
        let ids = SymptomCatalog.symptoms(for: pet.species).map(\.id).filter(selected.contains).map(\.rawValue)
        guard !ids.isEmpty else { return }
        let result = Triage.evaluate(symptomIDs: ids, duration: duration, profile: pet.profile, now: now, calendar: .current)
        let record = SymptomCheckRecord(date: now, symptomIDs: ids, duration: duration, urgency: result.urgency)
        record.followUpDate = result.urgency == .monitor ? result.followUpDate : nil
        record.pet = pet
        context.insert(record)
        let event = HealthEvent(
            date: now,
            kind: .symptom,
            title: SymptomText.phrase(rawIDs: ids, species: pet.species),
            detail: duration.sincePhrase.capitalisedFirst
        )
        event.symptomIDs = ids
        event.pet = pet
        context.insert(event)
        CareActions.saved(context)
        router.push(.symptomResult(record.id))
    }
}
