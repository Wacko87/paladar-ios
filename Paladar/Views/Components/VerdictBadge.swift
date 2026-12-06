import SwiftUI

/// Compact pill badge displaying the user's verdict for a restaurant.
struct VerdictBadge: View {
    let verdict: Verdict
    var compact: Bool = false

    var body: some View {
        Label {
            if !compact {
                Text(verdict.title)
            }
        } icon: {
            Image(systemName: verdict.systemImage)
        }
        .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, 4)
        .foregroundStyle(verdict.tintColor)
        .background(verdict.tintColor.opacity(0.14), in: Capsule())
        .accessibilityLabel(verdict.title)
    }
}

/// Accessible 2-column verdict selector that avoids text truncation on compact screens.
struct VerdictPickerGrid: View {
    @Binding var selection: Verdict

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Verdict.allCases) { item in
                let isSelected = selection == item
                Button {
                    selection = item
                } label: {
                    Label(item.title, systemImage: item.systemImage)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 8)
                        .foregroundStyle(isSelected ? .white : item.tintColor)
                        .background(
                            isSelected ? item.tintColor : item.tintColor.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}
