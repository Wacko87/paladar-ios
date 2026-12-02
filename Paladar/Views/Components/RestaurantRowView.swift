import SwiftUI

/// List row card summarizing a saved restaurant.
struct RestaurantRowView: View {
    let restaurant: Restaurant

    var body: some View {
        HStack(spacing: 12) {
            thumbnail

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(restaurant.name)
                        .font(.headline)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    VerdictBadge(verdict: restaurant.verdict)
                }

                HStack(spacing: 6) {
                    Text(restaurant.cuisine)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text("•")
                        .foregroundStyle(.tertiary)

                    Text(restaurant.priceRange.rawValue)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if !restaurant.neighborhood.isEmpty {
                        Text("•")
                            .foregroundStyle(.tertiary)
                        Text(restaurant.neighborhood)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                if !restaurant.favoriteDishes.isEmpty {
                    Label(restaurant.favoriteDishes, systemImage: "fork.knife")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else if !restaurant.address.isEmpty {
                    Label(restaurant.address, systemImage: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.118, green: 0.118, blue: 0.133), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let image = ImageProcessor.thumbnailImage(from: restaurant.photoData) {
            image
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            placeholderIcon
        }
    }

    private var placeholderIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(restaurant.verdict.tintColor.opacity(0.12))
                .frame(width: 56, height: 56)

            Image(systemName: "fork.knife.circle.fill")
                .font(.title2)
                .foregroundStyle(restaurant.verdict.tintColor)
        }
    }
}
