import SwiftUI

struct MiagoBackdrop: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .top) {
            Color.mCanvas
            if !reduceTransparency {
                wash
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var wash: some View {
        let glow = PetTheme.shared.glow
        let strength = colorScheme == .dark ? 0.55 : 0.36
        return MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.34], [0.62, 0.46], [1, 0.3],
                [0, 1], [0.5, 1], [1, 1],
            ],
            colors: [
                glow.opacity(strength * 0.55), glow.opacity(strength * 0.8), glow.opacity(strength),
                glow.opacity(strength * 0.3), glow.opacity(strength * 0.12), glow.opacity(strength * 0.45),
                glow.opacity(0), glow.opacity(0), glow.opacity(0),
            ]
        )
        .frame(height: 480)
    }
}

private struct GlassSurface<Surface: InsettableShape>: ViewModifier {
    var tint: Color?
    var shape: Surface
    var fallback: Color
    var interactive: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(fallback, in: shape)
                .overlay { shape.strokeBorder(Color.mBorderStrong, lineWidth: 1).opacity(tint == nil ? 1 : 0) }
        } else {
            content
                .glassEffect(.regular.tint(tint).interactive(interactive && !reduceMotion), in: shape)
        }
    }
}

private struct CardSurface: ViewModifier {
    var radius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(.mCard, in: shape)
            .overlay {
                shape
                    .strokeBorder(rim, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .miagoCardShadow()
    }

    private var rim: LinearGradient {
        let top: Color = reduceTransparency ? .mBorder : PetTheme.shared.glow.opacity(colorScheme == .dark ? 0.6 : 0.45)
        return LinearGradient(colors: [top, .mBorder], startPoint: .topLeading, endPoint: .bottom)
    }
}

struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .brightness(configuration.isPressed ? -0.03 : 0)
            .animation(reduceMotion ? nil : .spring(duration: 0.25, bounce: 0.4), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var miagoPressable: PressableStyle { PressableStyle() }
}

extension View {
    func miagoGlass<Surface: InsettableShape>(
        _ tint: Color? = nil,
        in shape: Surface,
        fallback: Color = .mCard,
        interactive: Bool = true
    ) -> some View {
        modifier(GlassSurface(tint: tint, shape: shape, fallback: fallback, interactive: interactive))
    }

    func miagoSurface(radius: CGFloat = Radius.r20) -> some View {
        modifier(CardSurface(radius: radius))
    }
}

struct MiagoSegmented<Value: Hashable>: View {
    let options: [(value: Value, title: LocalizedStringKey)]
    @Binding var selection: Value
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(spacing: Space.s4))
            : AnyLayout(HStackLayout(spacing: Space.s4))
        GlassEffectContainer(spacing: Space.s4) {
            layout {
                ForEach(options, id: \.value) { option in
                    segment(option.value, title: option.title)
                }
            }
            .padding(Space.s4)
            .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r28, style: .continuous))
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func segment(_ value: Value, title: LocalizedStringKey) -> some View {
        let isSelected = selection == value
        return Button {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.28)) {
                selection = value
            }
        } label: {
            let text = Text(title)
                .font(.mSubheadlineEmphasized)
                .multilineTextAlignment(.center)
                .foregroundStyle(isSelected ? Color.mOnAccent : Color.mTextPrimary)
                .padding(.horizontal, Space.s8)
                .padding(.vertical, Space.s8)
                .frame(maxWidth: .infinity, minHeight: 40)
                .contentShape(Capsule().inset(by: -2))
            if isSelected {
                text
                    .miagoGlass(.mAccent, in: Capsule(), fallback: .mAccent)
                    .glassEffectID("thumb", in: namespace)
            } else {
                text
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
