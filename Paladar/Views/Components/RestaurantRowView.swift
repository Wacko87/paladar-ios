import SwiftUI

/// Apple Wallet-style pass card summarizing a saved restaurant.
struct RestaurantRowView: View {
    let restaurant: Restaurant

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

        HStack(spacing: 12) {
            thumbnail

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(restaurant.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Label(restaurant.verdict.title, systemImage: restaurant.verdict.systemImage)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.20), in: Capsule())
                }

                HStack(spacing: 6) {
                    Text(restaurant.cuisine)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.88))

                    Text("•")
                        .foregroundStyle(Color.white.opacity(0.55))

                    Text(restaurant.priceRange.rawValue)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Color.white.opacity(0.88))

                    if !restaurant.neighborhood.isEmpty {
                        Text("•")
                            .foregroundStyle(Color.white.opacity(0.55))
                        Text(restaurant.neighborhood)
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.82))
                            .lineLimit(1)
                    }
                }

                if !restaurant.favoriteDishes.isEmpty {
                    Label(restaurant.favoriteDishes, systemImage: "fork.knife")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.78))
                        .lineLimit(1)
                } else if !restaurant.address.isEmpty {
                    Label(restaurant.address, systemImage: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.78))
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: restaurant.verdict.walletGradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(
            shape.stroke(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 4)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let image = ImageProcessor.thumbnailImage(from: restaurant.photoData) {
            image
                .resizable()
                .scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.28), lineWidth: 1)
                )
        } else {
            placeholderIcon
        }
    }

    private var placeholderIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.16))
                .frame(width: 52, height: 52)

            Image(systemName: "fork.knife")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
        }
    }
}
