import MapKit
import SwiftUI

/// Modal sheet for searching restaurants via MapKit autocomplete.
struct PlaceSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(LocationSearchService.self) private var locationService

    let onSelect: (PlaceSearchResult) -> Void

    @State private var isResolving = false

    var body: some View {
        @Bindable var service = locationService

        NavigationStack {
            List {
                if let errorMessage = locationService.errorMessage {
                    Label(errorMessage, systemImage: "wifi.exclamationmark")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }

                if locationService.suggestions.isEmpty {
                    if locationService.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        ContentUnavailableView(
                            "Busca un restaurante",
                            systemImage: "magnifyingglass",
                            description: Text("Escribe el nombre o la calle para rellenar automáticamente su dirección y ubicación en el mapa.")
                        )
                        .listRowBackground(Color.clear)
                    } else if !locationService.isSearching {
                        ContentUnavailableView.search(text: locationService.query)
                            .listRowBackground(Color.clear)
                    }
                } else {
                    ForEach(locationService.suggestions, id: \.self) { suggestion in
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
                text: $service.query,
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
                        locationService.clearSearch()
                        dismiss()
                    }
                }
            }
            .onAppear {
                locationService.requestLocationPermissionIfNeeded()
            }
        }
    }

    private func selectSuggestion(_ suggestion: MKLocalSearchCompletion) {
        isResolving = true
        Task {
            if let resolved = await locationService.resolvePlace(suggestion) {
                locationService.clearSearch()
                onSelect(resolved)
                dismiss()
            }
            isResolving = false
        }
    }
}
