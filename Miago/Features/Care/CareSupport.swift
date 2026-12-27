import MiagoKit
import SwiftData
import SwiftUI

enum CareFmt {
    static func time(_ date: Date) -> String {
        Fmt.time(date).lowercased()
    }

    static func time(minuteOfDay: Int) -> String {
        Fmt.time(minuteOfDay: minuteOfDay).lowercased()
    }

    static func dayMonth(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).locale(LanguageSwitch.locale))
    }

    static func year(_ date: Date) -> String {
        date.formatted(.dateTime.year().locale(LanguageSwitch.locale))
    }

    static func month(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).locale(LanguageSwitch.locale))
    }

    static func dayNumber(_ date: Date) -> String {
        date.formatted(.dateTime.day().locale(LanguageSwitch.locale))
    }

    static func hour(_ date: Date) -> String {
        date.formatted(.dateTime.hour().locale(LanguageSwitch.locale)).lowercased()
    }

    static func weekday(_ weekday: Int, calendar: Calendar = .current) -> String {
        let symbols = calendar.shortWeekdaySymbols
        guard symbols.indices.contains(weekday - 1) else { return "" }
        return symbols[weekday - 1]
    }

    static func dayInSentence(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "yesterday")
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: tomorrow) {
            return String(localized: "tomorrow")
        }
        return Fmt.day(date)
    }

    static func dayAndTimeInSentence(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        Fmt.dayAndTime(day: dayInSentence(date, now: now, calendar: calendar), time: time(date))
    }

    static func kcalNumber(_ value: Double) -> String {
        Int(value.rounded()).formatted(.number.locale(LanguageSwitch.locale))
    }

    static func pieces(_ value: Double, unit: String) -> String {
        let amount = Fmt.number(value)
        if !unit.isEmpty { return "\(amount) \(unit)" }
        return value == 1 ? String(localized: "1 piece") : String(localized: "\(amount) pieces")
    }

    static func daysBetween(_ start: Date, _ end: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
    }

    static func endOfDay(_ date: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        return (calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)).addingTimeInterval(-1)
    }
}

enum CareSave {
    static func commit(_ context: ModelContext) -> Bool {
        do {
            try context.save()
        } catch {
            return false
        }
        CareActions.saved(context)
        return true
    }
}

struct CareSaveFailedBanner: View {
    var body: some View {
        BannerView(
            "Couldn’t save",
            message: "Your entry is still here. Check storage space and try again.",
            tone: .urgent,
            icon: "exclamationmark.circle.fill"
        )
        .accessibilityIdentifier("care.saveFailed")
    }
}

struct CareMissingView: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        ScreenScroll {
            EmptyStateView(icon: "cross.case.fill", tone: .medical, title: title, message: message)
        }
    }
}

struct CareChoiceChip: View {
    let title: String
    let isSelected: Bool
    var tone: Tone = .accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(isSelected ? tone.foreground : Color.mTextPrimary)
                .padding(.horizontal, Space.s12)
                .frame(minHeight: 36)
                .background(isSelected ? tone.background : Color.mSunken, in: Capsule())
                .overlay {
                    if isSelected {
                        Capsule().strokeBorder(tone.foreground, lineWidth: 1.5)
                    }
                }
                .contentShape(Capsule().inset(by: -4))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct CareTimeRow: View {
    var icon: String?
    var tone: Tone = .accent
    let title: Text
    @Binding var date: Date
    var components: DatePickerComponents = .hourAndMinute
    var range: ClosedRange<Date>?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s12) {
                label
                Spacer(minLength: Space.s8)
                picker
            }
            VStack(alignment: .leading, spacing: Space.s8) {
                label
                picker
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Space.s8)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }

    private var label: some View {
        HStack(spacing: Space.s12) {
            if let icon {
                IconTile(systemName: icon, tone: tone, size: 34)
            }
            title
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
        }
    }

    @ViewBuilder private var picker: some View {
        if let range {
            DatePicker(selection: $date, in: range, displayedComponents: components) { title }
                .labelsHidden()
        } else {
            DatePicker(selection: $date, displayedComponents: components) { title }
                .labelsHidden()
        }
    }
}

struct CareStepperRow: View {
    var icon: String?
    var tone: Tone = .accent
    let title: Text
    let valueText: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        Stepper(value: $value, in: range) {
            HStack(spacing: Space.s12) {
                if let icon {
                    IconTile(systemName: icon, tone: tone, size: 34)
                }
                VStack(alignment: .leading, spacing: Space.s2) {
                    title
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                    Text(verbatim: valueText)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
            }
        }
        .padding(.vertical, Space.s8)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }
}

extension View {
    @ViewBuilder
    func careBottomActions<Actions: View>(_ isShown: Bool, @ViewBuilder _ actions: @escaping () -> Actions) -> some View {
        if isShown {
            bottomActions(actions)
        } else {
            self
        }
    }
}

extension Pet {
    var isCareReadOnly: Bool {
        status == .remembered
    }
}
