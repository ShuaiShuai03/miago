import MiagoKit
import SwiftData
import SwiftUI

struct QuickLogSheet: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    private let calendar = Calendar.current

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            SheetScaffold(title: pet.name.isEmpty ? "Quick log" : "Log for \(pet.name)") {
                rows(for: pet, now: .now)
            }
        } else {
            SheetScaffold(title: "Quick log") {
                EmptyStateView(title: "No pet yet", message: "Add a pet to start logging.")
            }
        }
    }

    @ViewBuilder
    private func rows(for pet: Pet, now: Date) -> some View {
        let dose = dueDose(for: pet, now: now)
        TodayLinkCard(
            icon: "scalemass.fill",
            title: Text("Weight"),
            message: Text(verbatim: weightDetail(for: pet)),
            identifier: "quickLog.weight"
        ) {
            router.replaceSheet(with: .logWeight)
        }
        TodayLinkCard(
            icon: "carrot.fill",
            title: Text("Snack or meal"),
            message: Text(verbatim: snackDetail(for: pet, now: now)),
            identifier: "quickLog.snack"
        ) {
            router.replaceSheet(with: .addSnack(planItem: nil))
        }
        TodayLinkCard(
            icon: "pills.fill",
            tone: .medical,
            title: Text("Medical dose"),
            message: Text(verbatim: doseDetail(dose, pet: pet, now: now)),
            identifier: "quickLog.dose"
        ) {
            if let dose, let id = dose.sourceID {
                router.replaceSheet(with: .logDose(treatment: id, scheduled: dose.dueDate))
            } else {
                router.sheet = nil
                router.careSegment = .medical
                router.selectedTab = .care
            }
        }
        TodayLinkCard(
            icon: "stethoscope",
            title: Text("Symptom or change"),
            message: Text("Checks for signs that need a vet"),
            identifier: "quickLog.symptom"
        ) {
            router.open(.symptomCheck, in: .health)
        }
        TodayLinkCard(
            icon: "figure.walk",
            title: Text("Activity or grooming"),
            message: Text("Walk, play, brushing, nails, teeth"),
            identifier: "quickLog.activity"
        ) {
            router.replaceSheet(with: .logActivity(nil))
        }
        TodayLinkCard(
            icon: "note.text",
            title: Text("Note or photo"),
            message: pet.name.isEmpty ? Text("Add to their story") : Text("Add to \(pet.name)’s story"),
            identifier: "quickLog.note"
        ) {
            router.replaceSheet(with: .logNote)
        }
    }

    private func weightDetail(for pet: Pet) -> String {
        guard let latest = pet.latestWeight else { return String(localized: "No weight logged yet") }
        return String(localized: "Last: \(Fmt.weight(latest.kilograms, unit: settings.weightUnit)) on \(Fmt.day(latest.date))")
    }

    private func snackDetail(for pet: Pet, now: Date) -> String {
        if let day = pet.snackDay(now: now, calendar: calendar) {
            return String(localized: "\(Int(day.usedKcal.rounded())) of \(Int(day.allowanceKcal.rounded())) treat kcal used today")
        }
        let used = pet.snackKcal(on: now, calendar: calendar)
        return used > 0 ? String(localized: "\(Int(used.rounded())) treat kcal logged today") : String(localized: "Nothing logged today")
    }

    private func dueDose(for pet: Pet, now: Date) -> ReminderItem? {
        let plan = pet.todayPlan(now: now, calendar: calendar)
        return (plan.needsAttention + plan.todaysCare).first { item in
            if case .dose = item.kind { return !item.isDone }
            return false
        }
    }

    private func doseDetail(_ dose: ReminderItem?, pet: Pet, now: Date) -> String {
        guard let dose else { return String(localized: "No dose is due") }
        let name = ReminderText.title(for: dose, pet: pet)
        if dose.isOverdue { return String(localized: "\(name) is overdue") }
        if dose.dueDate > now { return String(localized: "\(name) is due at \(Fmt.time(dose.dueDate))") }
        return String(localized: "\(name) is due")
    }
}
