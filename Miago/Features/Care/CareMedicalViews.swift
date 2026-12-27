import MiagoKit
import SwiftData
import SwiftUI

struct CareMedicalRow: View {
    let primary: String
    let secondary: String
    let title: String
    var subtitle: String = ""
    var note: String?
    var badge: CareBadge?
    var logTitle: String?
    var rowIdentifier: String
    var logIdentifier: String = ""
    var action: () -> Void
    var logAction: () -> Void = {}
    @ScaledMetric(relativeTo: .subheadline) private var timeWidth: CGFloat = 70
    @ScaledMetric(relativeTo: .body) private var textIdealWidth: CGFloat = 116

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s12) {
                Button(action: action) {
                    HStack(spacing: Space.s12) {
                        timeColumn
                            .frame(width: timeWidth, alignment: .leading)
                        texts
                            .frame(idealWidth: textIdealWidth, maxWidth: .infinity, alignment: .leading)
                        badgeView
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(rowIdentifier)
                logButton
            }
            VStack(alignment: .leading, spacing: Space.s8) {
                Button(action: action) {
                    VStack(alignment: .leading, spacing: Space.s4) {
                        Text(verbatim: "\(primary) · \(secondary)")
                            .font(.mSubheadlineEmphasized)
                            .foregroundStyle(.mTextPrimary)
                        texts
                        badgeView
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(rowIdentifier)
                logButton
            }
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }

    private var timeColumn: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: primary)
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(.mTextPrimary)
            Text(verbatim: secondary)
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: title)
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
            if !subtitle.isEmpty {
                Text(verbatim: subtitle)
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            if let note {
                Text(verbatim: note)
                    .font(.mFootnoteEmphasized)
                    .foregroundStyle(Tone.caution.foreground)
            }
        }
        .multilineTextAlignment(.leading)
    }

    @ViewBuilder private var badgeView: some View {
        if let badge {
            Chip("\(badge.text)", tone: badge.tone)
        }
    }

    @ViewBuilder private var logButton: some View {
        if let logTitle {
            Button(action: logAction) {
                Text(verbatim: logTitle)
            }
            .buttonStyle(.miagoSmall(.medical))
            .frame(minHeight: 44)
            .accessibilityLabel(Text("\(logTitle), \(title)"))
            .accessibilityIdentifier(logIdentifier)
        }
    }
}

struct CareMedicalLeading: View {
    let pet: Pet
    let sections: CareMedicalSections
    let permission: NotificationPermissionState
    let now: Date
    var requestPermission: () -> Void
    @Environment(AppRouter.self) private var router
    @Environment(\.openURL) private var openURL

    private var isComfortCare: Bool { pet.status == .comfortCare }

    var body: some View {
        if pet.isCareReadOnly {
            BannerView(
                "\(pet.name)’s care record",
                message: "Kept just as it was. Nothing here sends reminders.",
                tone: .memorial,
                icon: "heart.fill"
            )
            .accessibilityIdentifier("care.medical.banner")
        } else {
            banner
            if !sections.today.isEmpty {
                ScreenSection("Today") {
                    RowGroup {
                        ForEach(sections.today) { row in
                            todayRow(row)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var banner: some View {
        switch permission {
        case .denied:
            Banner.View(
                tone: .caution,
                icon: "bell.slash.fill",
                title: "Reminders can’t alert you",
                message: "Notifications are off, so a missed dose won’t be flagged. Tasks still appear here and on Today."
            ) {
                Button("Turn on in Settings") {
                    if let url = SystemSettingsLink.notifications { openURL(url) }
                }
                .buttonStyle(BannerActionButtonStyle())
                .accessibilityIdentifier("care.medical.openSettings")
            }
            .accessibilityIdentifier("care.medical.permission")
        case .notAsked:
            Banner.View(
                tone: .caution,
                icon: "bell.slash.fill",
                title: "Reminders can’t alert you yet",
                message: "Notifications aren’t turned on, so a missed dose won’t be flagged. Tasks still appear here and on Today."
            ) {
                Button("Turn on notifications", action: requestPermission)
                    .buttonStyle(BannerActionButtonStyle())
                    .accessibilityIdentifier("care.medical.requestPermission")
            }
            .accessibilityIdentifier("care.medical.permission")
        case .unknown, .allowed:
            BannerView(
                "\(CareMedical.bannerTitle(sections, comfortCare: isComfortCare))",
                message: "\(CareMedical.bannerMessage(comfortCare: isComfortCare))",
                tone: .medical,
                icon: "cross.case.fill"
            )
            .accessibilityIdentifier("care.medical.banner")
        }
    }

    private func todayRow(_ row: CareDoseRow) -> some View {
        let scheduled = row.occurrence.scheduledDate
        var note: String?
        var badge: CareBadge?
        var secondary = String(localized: "Today")
        switch row.emphasis {
        case .overdue(let days):
            note = CareText.overdueBadge(days: days)
            secondary = CareFmt.dayMonth(scheduled)
        case .missed:
            badge = CareText.badge(for: .missed, gentle: isComfortCare)
        case .none:
            break
        }
        return CareMedicalRow(
            primary: CareFmt.time(scheduled),
            secondary: secondary,
            title: row.course.name,
            subtitle: row.course.summary,
            note: note,
            badge: badge,
            logTitle: row.isPending ? CareMedicalWording.logTitle(for: row.course.kind) : nil,
            rowIdentifier: "care.today.row",
            logIdentifier: "care.today.logDose",
            action: { router.push(.treatmentDetail(row.course.id)) },
            logAction: { router.present(.logDose(treatment: row.course.id, scheduled: scheduled)) }
        )
    }
}

enum CareMedicalWording {
    static func logTitle(for kind: TreatmentKind) -> String {
        switch kind {
        case .medicine, .parasite, .vaccine: String(localized: "Log dose")
        case .vetVisit: String(localized: "Log visit")
        }
    }
}

struct CareMedicalTrailing: View {
    let pet: Pet
    let sections: CareMedicalSections
    let now: Date
    @Environment(AppRouter.self) private var router

    private var isComfortCare: Bool { pet.status == .comfortCare }

    var body: some View {
        if !sections.comingUp.isEmpty {
            ScreenSection("Coming up") {
                RowGroup {
                    ForEach(sections.comingUp) { row in
                        upcomingRow(row)
                    }
                }
            }
        }
        if !sections.recent.isEmpty {
            ScreenSection(pet.isCareReadOnly ? "History" : "Recently") {
                RowGroup {
                    ForEach(sections.recent) { row in
                        recentRow(row)
                    }
                }
            }
        }
        if !sections.other.isEmpty {
            ScreenSection("Past and stopped") {
                RowGroup {
                    ForEach(sections.other) { course in
                        Button {
                            router.push(.treatmentDetail(course.id))
                        } label: {
                            DetailRow(
                                icon: course.kind == .parasite ? "cross.case.fill" : course.kind.symbol,
                                tone: pet.isCareReadOnly ? .memorial : .medical,
                                title: Text(verbatim: course.name),
                                subtitle: Text(verbatim: otherSubtitle(course))
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("care.other.row")
                    }
                }
            }
        }
        RowGroup {
            Button {
                router.push(.vaccinePlan)
            } label: {
                DetailRow(
                    icon: "syringe.fill",
                    title: Text("Vaccine plan"),
                    subtitle: Text("What’s due and when, with sources")
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("care.vaccinePlan")
        }
    }

    private func otherSubtitle(_ course: CareCourse) -> String {
        var parts: [String] = []
        if !course.course.schedule.isActive { parts.append(String(localized: "Stopped")) }
        if !course.summary.isEmpty { parts.append(course.summary) }
        if let last = TreatmentScheduling.lastGivenDate(logs: course.course.logs) {
            parts.append(Fmt.day(last))
        }
        return parts.joined(separator: " · ")
    }

    private func upcomingRow(_ row: CareUpcomingRow) -> some View {
        let isSoon = CareFmt.daysBetween(now, row.date, calendar: .current) < 7
        let secondary = isSoon ? CareFmt.time(row.date) : CareFmt.year(row.date)
        switch row.item {
        case .course(let course):
            return CareMedicalRow(
                primary: CareFmt.dayMonth(row.date),
                secondary: secondary,
                title: course.name,
                subtitle: CareText.upcomingSummary(course),
                badge: CareText.badge(for: .upcoming),
                rowIdentifier: "care.upcoming.row",
                action: { router.push(.treatmentDetail(course.id)) }
            )
        case .vaccineStep(let step):
            let badge: CareBadge
            var primary = CareFmt.dayMonth(row.date)
            var stepSecondary = CareFmt.year(row.date)
            switch step.state {
            case .dueNow:
                badge = VaccineStepBadge.make(for: step).map { CareBadge(text: $0.text, tone: .medical) } ?? CareText.badge(for: .due)
                primary = String(localized: "Now")
                stepSecondary = String(localized: "from \(CareFmt.dayMonth(row.date))")
            case .overdue:
                badge = CareBadge(text: String(localized: "Overdue"), tone: .caution)
                if let latest = step.dueWindow?.latest {
                    primary = CareFmt.dayMonth(latest)
                    stepSecondary = CareFmt.year(latest)
                }
            case .upcoming, .done, .askVet:
                badge = CareText.badge(for: .upcoming)
            }
            let subtitle = CareVaccineText.basisNeedsLocalCheck(step.basis)
                ? String(localized: "Vaccine plan · check your local rule")
                : String(localized: "Vaccine plan · your vet’s plan comes first")
            return CareMedicalRow(
                primary: primary,
                secondary: stepSecondary,
                title: CareVaccineText.title(step, species: pet.species),
                subtitle: subtitle,
                badge: badge,
                rowIdentifier: "care.upcoming.row",
                action: { router.push(.vaccinePlan) }
            )
        }
    }

    private func recentRow(_ row: CareDoseRow) -> some View {
        let occurrence = row.occurrence
        var subtitle = row.course.summary
        switch occurrence.state {
        case .givenLate(let days):
            subtitle = CareText.lateDetail(days: days)
        case .skipped:
            if let reason = occurrence.skipReason {
                subtitle = CareText.skipReason(reason, sex: pet.sex)
            }
        case .given, .missed, .due, .upcoming:
            break
        }
        return CareMedicalRow(
            primary: CareFmt.time(occurrence.givenAt ?? occurrence.scheduledDate),
            secondary: CareFmt.dayMonth(occurrence.scheduledDate),
            title: row.course.name,
            subtitle: subtitle,
            badge: CareText.badge(for: occurrence.state, gentle: isComfortCare),
            rowIdentifier: "care.recent.row",
            action: { router.push(.treatmentDetail(row.course.id)) }
        )
    }
}

struct CareMedicalEmpty: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router

    var body: some View {
        if pet.isCareReadOnly {
            EmptyStateView(
                icon: "cross.case.fill",
                tone: .memorial,
                title: "No treatments were recorded",
                message: "\(pet.name)’s care record is kept just as it was."
            )
        } else {
            EmptyStateView(
                icon: "cross.case.fill",
                tone: .accent,
                title: "No treatments yet",
                message: "Add medicines, vaccines and deworming to get time-sensitive reminders and a record for your vet."
            ) {
                VStack(spacing: Space.s8) {
                    Button {
                        router.present(.addTreatment(nil))
                    } label: {
                        Label("Add treatment", systemImage: "plus")
                    }
                    .buttonStyle(.miagoMedical)
                    .accessibilityIdentifier("care.empty.addTreatment")
                    Button("See the suggested vaccine plan") {
                        router.push(.vaccinePlan)
                    }
                    .buttonStyle(.miagoPlain)
                    .accessibilityIdentifier("care.empty.vaccinePlan")
                }
            }
        }
    }
}
