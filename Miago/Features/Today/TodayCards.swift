import MiagoKit
import SwiftUI

struct TodayReminderCard: View {
    let title: String
    let timing: String
    let why: String
    let symbol: String
    var tone: Tone = .accent
    var timingTone: Tone?
    var checkTone: Tone = .accent
    var isDone = false
    let checkLabel: String
    let onOpen: () -> Void
    let onCheck: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.s8) {
                    HStack(alignment: .top) {
                        icon
                        Spacer(minLength: Space.s8)
                        checkButton
                    }
                    openButton { texts }
                }
            } else {
                HStack(alignment: .top, spacing: Space.s8) {
                    openButton {
                        HStack(alignment: .top, spacing: Space.s12) {
                            icon
                            texts
                        }
                    }
                    checkButton
                }
            }
        }
        .miagoCard()
    }

    private var icon: some View {
        IconTile(systemName: symbol, tone: tone)
            .opacity(isDone ? 0.6 : 1)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text(verbatim: title)
                .font(.mHeadline)
                .foregroundStyle(isDone ? Color.mTextSecondary : Color.mTextPrimary)
            Text(verbatim: timing)
                .font(.mSubheadline)
                .foregroundStyle(isDone ? Color.mTextSecondary : (timingTone?.foreground ?? Color.mTextSecondary))
            WhyLine(text: why)
                .opacity(isDone ? 0.8 : 1)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func openButton<Label: View>(@ViewBuilder label: () -> Label) -> some View {
        Button(action: onOpen) {
            label().contentShape(Rectangle())
        }
        .buttonStyle(.miagoPressable)
        .accessibilityIdentifier("today.item.\(title)")
    }

    private var checkButton: some View {
        Button(action: onCheck) {
            CheckCircle(isOn: isDone, tone: checkTone)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, -Space.s8)
        .padding(.trailing, -Space.s8)
        .accessibilityLabel(Text(verbatim: checkLabel))
        .accessibilityValue(isDone ? Text("Done") : Text("Not done"))
        .accessibilityIdentifier("today.check.\(title)")
    }
}

struct TodayTreatsCard: View {
    let petName: String
    let snackDay: SnackDay?
    let onOpen: () -> Void
    let onLogWeight: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            Button(action: onOpen) {
                HStack(spacing: Space.s12) {
                    ZStack {
                        RingProgress(fraction: snackDay?.fractionUsed ?? 0, tone: .caution, lineWidth: 7)
                        Image(systemName: "carrot.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Tone.caution.foreground)
                            .accessibilityHidden(true)
                    }
                    .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text("Treats today")
                            .font(.mHeadline)
                            .foregroundStyle(.mTextPrimary)
                        if let amount {
                            Text(verbatim: amount)
                                .font(.mSubheadline)
                                .foregroundStyle(.mTextPrimary)
                        }
                        Text(verbatim: note)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.mTextTertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.miagoPressable)
            .accessibilityIdentifier("today.treats")
            if snackDay == nil {
                Button("Log weight", action: onLogWeight)
                    .buttonStyle(.miagoSmall(.caution))
                    .accessibilityIdentifier("today.treats.logWeight")
            }
        }
        .miagoCard()
    }

    private var amount: String? {
        guard let snackDay else { return nil }
        return String(localized: "\(Int(snackDay.usedKcal.rounded())) of \(Int(snackDay.allowanceKcal.rounded())) kcal")
    }

    private var note: String {
        guard let snackDay else {
            return petName.isEmpty
                ? String(localized: "A weight is needed to work out the treat allowance.")
                : String(localized: "A weight is needed to work out \(petName)’s treat allowance.")
        }
        if snackDay.isOver {
            return String(localized: "\(Fmt.kcal(snackDay.overByKcal)) over today’s allowance. Treat allowance is 10% of daily calories.")
        }
        return String(localized: "Treat allowance is 10% of daily calories.")
    }
}

struct TodayQuickLogTile: View {
    let title: LocalizedStringKey
    let icon: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Space.s8) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.mAccent)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.mCaption)
                    .foregroundStyle(.mTextPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .padding(.vertical, Space.s8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(Space.s4)
            .miagoGlass(in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

struct TodayLinkCard: View {
    let icon: String
    var tone: Tone = .accent
    let title: Text
    let message: Text
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s12) {
                IconTile(systemName: icon, tone: tone)
                VStack(alignment: .leading, spacing: Space.s2) {
                    title
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                    message
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .accessibilityHidden(true)
            }
            .miagoCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(.miagoPressable)
        .accessibilityIdentifier(identifier)
    }
}

struct TodayStatusCard<Actions: View>: View {
    let icon: String
    var tone: Tone = .accent
    let title: Text
    let message: Text
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            HStack(alignment: .top, spacing: Space.s12) {
                IconTile(systemName: icon, tone: tone)
                VStack(alignment: .leading, spacing: Space.s4) {
                    title
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                    message
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
            }
            actions()
        }
        .miagoCard()
    }
}

struct TodayEmptyLine: View {
    let text: String
    var tone: Tone = .accent

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(tone.foreground)
                .accessibilityHidden(true)
            Text(verbatim: text)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .miagoCard()
        .accessibilityIdentifier("today.emptyLine")
    }
}
