import MapKit
import SwiftUI

/// Modal sheet for searching restaurants via MapKit autocomplete.
struct PlaceSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(UserLocationProvider.self) private var locationProvider

    let onSelect: (PlaceSearchResult) -> Void

    @State private var searchEngine = PlaceSearchEngine()
    @State private var isResolving = false

    var body: some View {
        NavigationStack {
            List {
                if let errorMessage = searchEngine.errorMessage {
                    Label(errorMessage, systemImage: "wifi.exclamationmark")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }

                if searchEngine.suggestions.isEmpty {
                    if searchEngine.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        ContentUnavailableView(
                            "Busca un restaurante",
                            systemImage: "magnifyingglass",
                            description: Text("Escribe el nombre o la calle para rellenar automáticamente su dirección y ubicación en el mapa.")
                        )
                        .listRowBackground(Color.clear)
                    } else if !searchEngine.isSearching {
                        ContentUnavailableView.search(text: searchEngine.query)
                            .listRowBackground(Color.clear)
                    }
                } else {
                    ForEach(searchEngine.suggestions, id: \.self) { suggestion in
                        Button {
                            selectSuggestion(suggestion)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(suggestion.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                if !suggestion.subtitle.isEmpty {
                                    Text(suggestion.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .disabled(isResolving)
                    }
                }
            }
            .navigationTitle("Buscar en Apple Maps")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchEngine.query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Nombre del restaurante o zona"
            )
            .overlay {
                if isResolving {
                    ProgressView("Obteniendo ubicación…")
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        searchEngine.clearSearch()
                        dismiss()
                    }
                }
            }
            .onAppear {
                locationProvider.requestPermissionIfNeeded()
                searchEngine.updateSearchRegion(around: locationProvider.currentCoordinate)
            }
            .onChange(of: locationProvider.currentCoordinate?.latitude) {
                searchEngine.updateSearchRegion(around: locationProvider.currentCoordinate)
            }
            .onChange(of: locationProvider.currentCoordinate?.longitude) {
                searchEngine.updateSearchRegion(around: locationProvider.currentCoordinate)
            }
        }
    }

    private func selectSuggestion(_ suggestion: MKLocalSearchCompletion) {
        isResolving = true
        Task {
            if let resolved = await searchEngine.resolvePlace(suggestion) {
                searchEngine.clearSearch()
                onSelect(resolved)
                dismiss()
            }
            isResolving = false
        }
    }
}
