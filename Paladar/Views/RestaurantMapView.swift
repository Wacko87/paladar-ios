import MapKit
import SwiftData
import SwiftUI

/// Interactive map displaying all saved restaurants with coordinates.
struct RestaurantMapView: View {
    @Environment(UserLocationProvider.self) private var locationProvider
    @Environment(RestaurantCatalog.self) private var catalog

    @Query(sort: \Restaurant.lastVisitedAt, order: .reverse)
    private var restaurants: [Restaurant]

    @State private var selectedRestaurantID: UUID?
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var detailRestaurant: Restaurant?

    private var mappableRestaurants: [Restaurant] {
        catalog.mappable(from: restaurants)
    }

    private var selectedRestaurant: Restaurant? {
        guard let selectedRestaurantID else { return nil }
        return mappableRestaurants.first { $0.id == selectedRestaurantID }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $cameraPosition, selection: $selectedRestaurantID) {
                    UserAnnotation()

                    ForEach(mappableRestaurants) { restaurant in
                        if let coordinate = restaurant.coordinate {
                            Marker(
                                restaurant.name,
                                systemImage: restaurant.verdict.systemImage,
                                coordinate: coordinate
                            )
                            .tint(restaurant.verdict.tintColor)
                            .tag(restaurant.id)
                        }
                    }
                }
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }
                .onAppear {
                    locationProvider.requestPermissionIfNeeded()
                }

                VStack(spacing: 12) {
                    if let selectedRestaurant {
                        selectedCard(for: selectedRestaurant)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding()
            }
            .navigationTitle("Mapa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            catalog.filter.selectedVerdict = nil
                        } label: {
                            if catalog.filter.selectedVerdict == nil {
                                Label("Todos", systemImage: "checkmark")
                            } else {
                                Text("Todos")
                            }
                        }
                        ForEach(Verdict.allCases) { verdict in
                            Button {
                                catalog.filter.selectedVerdict = verdict
                            } label: {
                                Label(verdict.title, systemImage: catalog.filter.selectedVerdict == verdict ? "checkmark" : verdict.systemImage)
                            }
                        }
                    } label: {
                        Label("Filtrar", systemImage: catalog.filter.selectedVerdict == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    }
                }
            }
            .navigationDestination(item: $detailRestaurant) { restaurant in
                RestaurantDetailView(restaurant: restaurant)
            }
            .overlay {
                if mappableRestaurants.isEmpty {
                    ContentUnavailableView(
                        "Sin ubicaciones en el mapa",
                        systemImage: "map",
                        description: Text("Añade restaurantes usando la búsqueda de Apple Maps para verlos aquí.")
                    )
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                    .padding()
                }
            }
        }
    }

    private func selectedCard(for restaurant: Restaurant) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(restaurant.name)
                        .font(.headline)
                    Text("\(restaurant.cuisine) • \(restaurant.priceRange.rawValue)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VerdictBadge(verdict: restaurant.verdict)
            }

            if !restaurant.address.isEmpty {
                Text(restaurant.address)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack(spacing: 10) {
                Button {
                    detailRestaurant = restaurant
                } label: {
                    Label("Ver ficha", systemImage: "info.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                if let coordinate = restaurant.coordinate {
                    Button {
                        PlaceSearchEngine.openInAppleMaps(
                            name: restaurant.name,
                            latitude: coordinate.latitude,
                            longitude: coordinate.longitude
                        )
                    } label: {
                        Label("Ir", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding()
        .liquidGlassContentCard(cornerRadius: 20)
    }
}
