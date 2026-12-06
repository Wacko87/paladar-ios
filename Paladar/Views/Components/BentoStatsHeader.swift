import SwiftUI

/// Two-column bento summary showing total visited restaurants and repeat-worthy favorites.
struct BentoStatsHeader: View {
    let totalCount: Int
    let repeatCount: Int
    let isRepeatFilterActive: Bool
    let onTapTotal: () -> Void
    let onTapRepeat: () -> Void

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 12) {
                cardsRow
            }
        } else {
            cardsRow
        }
        #else
        cardsRow
        #endif
    }

    private var cardsRow: some View {
        HStack(spacing: 12) {
            statCard(
                title: "Visitados",
                value: totalCount,
                systemImage: "fork.knife",
                tint: Color(red: 0.898, green: 0.663, blue: 0.235),
                isHighlighted: false,
                action: onTapTotal
            )

            statCard(
                title: "Repetiría",
                value: repeatCount,
                systemImage: "heart.fill",
                tint: Color(red: 0.082, green: 0.502, blue: 0.239),
                isHighlighted: isRepeatFilterActive,
                action: onTapRepeat
            )
        }
    }

    private func statCard(
        title: String,
        value: Int,
        systemImage: String,
        tint: Color,
        isHighlighted: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(tint)
                        .padding(7)
                        .background(tint.opacity(0.16), in: Circle())

                    Spacer()
                }

                Text("\(value)")
                    .font(.title.bold().monospacedDigit())
                    .foregroundStyle(.primary)

                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .liquidGlassControl(cornerRadius: 18, tint: tint, isHighlighted: isHighlighted)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
    }
}
