import SwiftUI

/// Airy apricot, sage, and cool-mist background for Paladar's Liquid Glass theme.
struct LiquidGlassBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.957, green: 0.969, blue: 0.965),
                    Color(red: 0.918, green: 0.941, blue: 0.957)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [
                    Color(red: 1.0, green: 0.910, blue: 0.839).opacity(0.88),
                    .clear
                ],
                center: UnitPoint(x: 0.15, y: 0.12),
                startRadius: 10,
                endRadius: 340
            )

            RadialGradient(
                colors: [
                    Color(red: 0.863, green: 0.937, blue: 0.886).opacity(0.88),
                    .clear
                ],
                center: UnitPoint(x: 0.88, y: 0.24),
                startRadius: 10,
                endRadius: 340
            )
        }
        .ignoresSafeArea()
    }
}

/// Translucent frosted content card modifier with specular highlight border.
struct LiquidGlassContentCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(.ultraThinMaterial, in: shape)
            .background(Color.white.opacity(0.58), in: shape)
            .overlay(
                shape.stroke(Color.white.opacity(0.92), lineWidth: 1)
            )
            .shadow(color: Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.06), radius: 14, x: 0, y: 6)
    }
}

/// Interactive Liquid Glass control modifier with iOS 26 `glassEffect` and iOS 17+ fallback.
struct LiquidGlassControlModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    var tint: Color?
    var isHighlighted: Bool = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26, *) {
            if let tint, isHighlighted {
                content
                    .glassEffect(.regular.tint(tint.opacity(0.22)).interactive(), in: shape)
            } else {
                content
                    .glassEffect(.regular.interactive(), in: shape)
            }
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .background(
                    (isHighlighted && tint != nil ? tint!.opacity(0.14) : Color.white.opacity(0.55)),
                    in: shape
                )
                .overlay(
                    shape.stroke(
                        isHighlighted && tint != nil ? tint!.opacity(0.65) : Color.white.opacity(0.9),
                        lineWidth: isHighlighted ? 1.5 : 1
                    )
                )
                .shadow(color: Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.06), radius: 12, x: 0, y: 5)
        }
    }
}

/// Interactive Liquid Glass capsule chip modifier with iOS 26 `glassEffect` and iOS 17+ fallback.
struct LiquidGlassChipModifier: ViewModifier {
    var tint: Color
    var isSelected: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .foregroundStyle(isSelected ? .white : Color(red: 0.216, green: 0.255, blue: 0.318))
                .glassEffect(
                    isSelected
                        ? .regular.tint(Color(red: 0.067, green: 0.094, blue: 0.153)).interactive()
                        : .regular.interactive(),
                    in: Capsule()
                )
        } else {
            content
                .foregroundStyle(isSelected ? .white : Color(red: 0.216, green: 0.255, blue: 0.318))
                .background(
                    isSelected
                        ? AnyShapeStyle(Color(red: 0.067, green: 0.094, blue: 0.153))
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? Color.clear : Color.white.opacity(0.88),
                            lineWidth: 1
                        )
                )
        }
    }
}

extension View {
    func liquidGlassContentCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(LiquidGlassContentCardModifier(cornerRadius: cornerRadius))
    }

    func liquidGlassControl(cornerRadius: CGFloat = 18, tint: Color? = nil, isHighlighted: Bool = false) -> some View {
        modifier(LiquidGlassControlModifier(cornerRadius: cornerRadius, tint: tint, isHighlighted: isHighlighted))
    }

    func liquidGlassChip(tint: Color = .accentColor, isSelected: Bool) -> some View {
        modifier(LiquidGlassChipModifier(tint: tint, isSelected: isSelected))
    }
}
