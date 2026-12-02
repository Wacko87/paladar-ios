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
