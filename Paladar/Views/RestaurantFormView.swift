import MapKit
import OSLog
import PhotosUI
import SwiftData
import SwiftUI

private let formLogger = Logger(subsystem: "es.wacko87.paladar", category: "RestaurantForm")

/// Form sheet for creating a new restaurant or editing an existing one.
struct RestaurantFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var existingRestaurants: [Restaurant]

    let restaurant: Restaurant?

    @State private var name: String = ""
    @State private var address: String = ""
    @State private var neighborhood: String = ""
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var phoneNumber: String = ""
    @State private var websiteURL: String = ""
    @State private var cuisine: String = CuisinePreset.spanish.rawValue
    @State private var verdict: Verdict = .repeatVisit
    @State private var priceRange: PriceRange = .moderate
    @State private var favoriteDishes: String = ""
    @State private var notes: String = ""
    @State private var lastVisitedAt: Date = .now
    @State private var photoData: Data?

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var decodedImage: Image?
    @State private var showingPlaceSearch = false
    @State private var saveErrorMessage: String?

    private var isEditing: Bool { restaurant != nil }

    private var duplicateMatch: Restaurant? {
        guard !isEditing else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return existingRestaurants.first { existing in
            if existing.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame {
                return true
            }
            if let lat = latitude, let lon = longitude,
               let eLat = existing.latitude, let eLon = existing.longitude {
                return abs(lat - eLat) < 0.0005 && abs(lon - eLon) < 0.0005
            }
            return false
        }
    }

    init(restaurant: Restaurant? = nil) {
        self.restaurant = restaurant
        if let restaurant {
            _name = State(initialValue: restaurant.name)
            _address = State(initialValue: restaurant.address)
            _neighborhood = State(initialValue: restaurant.neighborhood)
            _latitude = State(initialValue: restaurant.latitude)
            _longitude = State(initialValue: restaurant.longitude)
            _phoneNumber = State(initialValue: restaurant.phoneNumber)
            _websiteURL = State(initialValue: restaurant.websiteURL)
            _cuisine = State(initialValue: restaurant.cuisine)
            _verdict = State(initialValue: restaurant.verdict)
            _priceRange = State(initialValue: restaurant.priceRange)
            _favoriteDishes = State(initialValue: restaurant.favoriteDishes)
            _notes = State(initialValue: restaurant.notes)
            _lastVisitedAt = State(initialValue: restaurant.lastVisitedAt)
            _photoData = State(initialValue: restaurant.photoData)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        showingPlaceSearch = true
                    } label: {
                        Label("Buscar restaurante en Apple Maps", systemImage: "map.fill")
                            .fontWeight(.medium)
                    }

                    TextField("Nombre del restaurante", text: $name)
                        .textContentType(.organizationName)

                    TextField("Dirección", text: $address)
                        .textContentType(.fullStreetAddress)

                    TextField("Barrio o zona (opcional)", text: $neighborhood)
                } header: {
                    Text("Lugar")
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if let duplicateMatch {
                            Label("Ya tienes guardado \"\(duplicateMatch.name)\".", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                        if latitude != nil && longitude != nil {
                            Label("Ubicación guardada en el mapa", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }
                }

                Section("¿Qué tal la experiencia?") {
                    VerdictPickerGrid(selection: $verdict)

                    Picker("Precio", selection: $priceRange) {
                        ForEach(PriceRange.allCases) { tier in
                            Text(tier.rawValue).tag(tier)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("Tipo de cocina", selection: $cuisine) {
                        ForEach(CuisinePreset.allCases) { preset in
                            Text(preset.rawValue).tag(preset.rawValue)
                        }
                    }

                    DatePicker("Fecha de visita", selection: $lastVisitedAt, displayedComponents: .date)
                }

                Section("Platos y notas") {
                    TextField("Qué pedir / platos favoritos", text: $favoriteDishes, axis: .vertical)
                        .lineLimit(2...4)

                    TextField("Notas (ambiente, reservas, si volverías…)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Contacto (opcional)") {
                    TextField("Teléfono", text: $phoneNumber)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)

                    TextField("Web (https://…)", text: $websiteURL)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Foto") {
                    if let decodedImage {
                        decodedImage
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }

                    let hasPhoto = photoData != nil
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(hasPhoto ? "Cambiar foto" : "Añadir foto del plato o local", systemImage: "photo.on.rectangle")
                    }

                    if photoData != nil {
                        Button("Quitar foto", role: .destructive) {
                            photoData = nil
                            selectedPhotoItem = nil
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Editar restaurante" : "Nuevo restaurante")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .sheet(isPresented: $showingPlaceSearch) {
                PlaceSearchSheet { result in
                    name = result.name
                    address = result.address
                    neighborhood = result.neighborhood
                    latitude = result.latitude
                    longitude = result.longitude
                    phoneNumber = result.phoneNumber
                    websiteURL = result.websiteURL
                }
            }
            .task(id: selectedPhotoItem) {
                guard let selectedPhotoItem else { return }
                if let rawData = try? await selectedPhotoItem.loadTransferable(type: Data.self) {
                    guard !Task.isCancelled else { return }
                    let compressed = await Task.detached(priority: .userInitiated) {
                        ImageProcessor.compressJPEG(rawData)
                    }.value
                    guard !Task.isCancelled else { return }
                    if let compressed {
                        photoData = compressed
                    }
                }
            }
            .task(id: photoData) {
                decodedImage = ImageProcessor.swiftUIImage(from: photoData)
            }
            .persistenceErrorAlert($saveErrorMessage)
        }
    }

    private func save() {
        let trimmedName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        guard !trimmedName.isEmpty else { return }

        let cleanAddress = String(address.trimmingCharacters(in: .whitespacesAndNewlines).prefix(250))
        let cleanNeighborhood = String(neighborhood.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100))
        let cleanDishes = String(favoriteDishes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        let cleanNotes = String(notes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(3000))
        let cleanPhone = String(phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        let cleanWebsite = String(websiteURL.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))

        if let restaurant {
            restaurant.name = trimmedName
            restaurant.address = cleanAddress
            restaurant.neighborhood = cleanNeighborhood
            restaurant.latitude = latitude
            restaurant.longitude = longitude
            restaurant.phoneNumber = cleanPhone
            restaurant.websiteURL = cleanWebsite
            restaurant.cuisine = cuisine
            restaurant.verdict = verdict
            restaurant.priceRange = priceRange
            restaurant.favoriteDishes = cleanDishes
            restaurant.notes = cleanNotes
            restaurant.lastVisitedAt = lastVisitedAt
            restaurant.photoData = photoData
            SpotlightIndexer.index(restaurant)
        } else {
            let newRestaurant = Restaurant(
                name: trimmedName,
                address: cleanAddress,
                neighborhood: cleanNeighborhood,
                latitude: latitude,
                longitude: longitude,
                cuisine: cuisine,
                verdict: verdict,
                priceRange: priceRange,
                favoriteDishes: cleanDishes,
                notes: cleanNotes,
                phoneNumber: cleanPhone,
                websiteURL: cleanWebsite,
                photoData: photoData,
                lastVisitedAt: lastVisitedAt
            )
            let initialVisit = VisitLog(
                date: lastVisitedAt,
                verdict: verdict,
                dishesOrdered: newRestaurant.favoriteDishes,
                notes: newRestaurant.notes,
                restaurant: newRestaurant
            )
            modelContext.insert(newRestaurant)
            modelContext.insert(initialVisit)
            SpotlightIndexer.index(newRestaurant)
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            formLogger.error("Failed to save restaurant: \(error.localizedDescription, privacy: .public)")
            saveErrorMessage = "No se pudo guardar el restaurante."
        }
    }
}
