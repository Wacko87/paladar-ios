import MapKit
import OSLog
import SwiftData
import SwiftUI

private let detailLogger = Logger(subsystem: "es.wacko87.paladar", category: "RestaurantDetail")

/// Full detail view for a saved restaurant, including map preview, notes, and visit log.
struct RestaurantDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let restaurant: Restaurant

    @State private var showingEditSheet = false
    @State private var showingAddVisitSheet = false
    @State private var showingDeleteConfirmation = false
    @State private var heroImage: Image?
    @State private var saveErrorMessage: String?

    private var sortedVisits: [VisitLog] {
        (restaurant.visits ?? []).sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroSection

                VStack(alignment: .leading, spacing: 16) {
                    headerMetadata
                    quickActions

                    if !restaurant.favoriteDishes.isEmpty {
                        infoCard(
                            title: "Qué pedir",
                            systemImage: "fork.knife",
                            content: restaurant.favoriteDishes
                        )
                    }

                    if !restaurant.notes.isEmpty {
                        infoCard(
                            title: "Notas",
                            systemImage: "note.text",
                            content: restaurant.notes
                        )
                    }

                    locationSection
                    visitsSection
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle(restaurant.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Label("Editar", systemImage: "pencil")
                    }

                    Button {
                        showingAddVisitSheet = true
                    } label: {
                        Label("Registrar visita", systemImage: "calendar.badge.plus")
                    }

                    Divider()

                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Label("Eliminar restaurante", systemImage: "trash")
                    }
                } label: {
                    Label("Opciones", systemImage: "ellipsis.circle")
                        .labelStyle(.iconOnly)
                }
            }
        }
        .task(id: restaurant.photoData) {
            heroImage = ImageProcessor.swiftUIImage(from: restaurant.photoData)
        }
        .sheet(isPresented: $showingEditSheet) {
            RestaurantFormView(restaurant: restaurant)
        }
        .sheet(isPresented: $showingAddVisitSheet) {
            AddVisitSheet(restaurant: restaurant)
        }
        .confirmationDialog(
            "¿Eliminar \(restaurant.name)?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Eliminar", role: .destructive) {
                SpotlightIndexer.remove(id: restaurant.id)
                modelContext.delete(restaurant)
                do {
                    try modelContext.save()
                    dismiss()
                } catch {
                    detailLogger.error("Failed to delete restaurant: \(error.localizedDescription, privacy: .public)")
                    saveErrorMessage = "No se pudo eliminar el restaurante."
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se eliminará el restaurante y su historial de visitas.")
        }
        .persistenceErrorAlert($saveErrorMessage)
    }

    @ViewBuilder
    private var heroSection: some View {
        if let heroImage {
            heroImage
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .clipped()
        }
    }

    private var headerMetadata: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                VerdictBadge(verdict: restaurant.verdict)

                Text(restaurant.cuisine)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.fill.tertiary, in: Capsule())

                Text(restaurant.priceRange.rawValue)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.fill.tertiary, in: Capsule())

                Spacer()
            }

            if !restaurant.neighborhood.isEmpty {
                Label(restaurant.neighborhood, systemImage: "location.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text("Última visita: \(restaurant.lastVisitedAt.formatted(date: .abbreviated, time: .omitted))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var quickActions: some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return LazyVGrid(columns: columns, spacing: 10) {
            if let coordinate = restaurant.coordinate {
                Button {
                    LocationSearchService.openInAppleMaps(
                        name: restaurant.name,
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude
                    )
                } label: {
                    Label("Cómo llegar", systemImage: "map.fill")
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            Button {
                showingAddVisitSheet = true
            } label: {
                Label("Nueva visita", systemImage: "plus.circle")
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            ShareLink(item: shareSummary) {
                Label("Compartir", systemImage: "square.and.arrow.up")
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            if let phoneURL = restaurant.safePhoneURL {
                Link(destination: phoneURL) {
                    Label("Llamar", systemImage: "phone.fill")
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            if let websiteURL = restaurant.safeWebsiteURL {
                Link(destination: websiteURL) {
                    Label("Web", systemImage: "safari")
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var shareSummary: String {
        var lines = ["\(restaurant.name) (\(restaurant.cuisine) • \(restaurant.priceRange.rawValue)) — \(restaurant.verdict.title)"]
        if !restaurant.favoriteDishes.isEmpty {
            lines.append("Qué pedir: \(restaurant.favoriteDishes)")
        }
        if !restaurant.address.isEmpty {
            lines.append("Dirección: \(restaurant.address)")
        }
        return lines.joined(separator: "\n")
    }

    private func infoCard(title: String, systemImage: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(content)
                .font(.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var locationSection: some View {
        if let coordinate = restaurant.coordinate {
            VStack(alignment: .leading, spacing: 8) {
                Label("Ubicación", systemImage: "mappin.and.ellipse")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                if !restaurant.address.isEmpty {
                    Text(restaurant.address)
                        .font(.subheadline)
                }

                Map(initialPosition: .region(MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
                ))) {
                    Marker(restaurant.name, coordinate: coordinate)
                        .tint(restaurant.verdict.tintColor)
                }
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .allowsHitTesting(false)
                .accessibilityLabel("Mapa de ubicación de \(restaurant.name)")
            }
        } else if !restaurant.address.isEmpty {
            infoCard(title: "Dirección", systemImage: "mappin.and.ellipse", content: restaurant.address)
        }
    }

    private var visitsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Historial de visitas (\(sortedVisits.count))", systemImage: "clock.arrow.circlepath")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            if sortedVisits.isEmpty {
                Text("Todavía no hay visitas registradas.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(sortedVisits) { visit in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(visit.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            VerdictBadge(verdict: visit.verdict)

                            Button(role: .destructive) {
                                deleteVisit(visit)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Eliminar visita")
                        }

                        if !visit.dishesOrdered.isEmpty {
                            Text("Platos: \(visit.dishesOrdered)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if !visit.notes.isEmpty {
                            Text(visit.notes)
                                .font(.subheadline)
                        }
                    }
                    .padding()
                    .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private func deleteVisit(_ visit: VisitLog) {
        modelContext.delete(visit)
        let remaining = (restaurant.visits ?? []).filter { $0.id != visit.id }
        if let latest = remaining.map(\.date).max() {
            restaurant.lastVisitedAt = latest
        }
        do {
            try modelContext.save()
        } catch {
            detailLogger.error("Failed to delete visit: \(error.localizedDescription, privacy: .public)")
            saveErrorMessage = "No se pudo eliminar la visita."
        }
    }
}

/// Sheet to log an additional visit for an existing restaurant.
private struct AddVisitSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let restaurant: Restaurant

    @State private var date: Date = .now
    @State private var verdict: Verdict = .repeatVisit
    @State private var dishesOrdered: String = ""
    @State private var notes: String = ""
    @State private var saveErrorMessage: String?

    init(restaurant: Restaurant) {
        self.restaurant = restaurant
        _verdict = State(initialValue: restaurant.verdict)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Fecha", selection: $date, displayedComponents: .date)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Valoración")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    VerdictPickerGrid(selection: $verdict)
                }

                TextField("Platos pedidos", text: $dishesOrdered, axis: .vertical)
                    .lineLimit(2...4)

                TextField("Comentarios de esta visita", text: $notes, axis: .vertical)
                    .lineLimit(2...5)
            }
            .navigationTitle("Nueva visita")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let visit = VisitLog(
                            date: date,
                            verdict: verdict,
                            dishesOrdered: dishesOrdered.trimmingCharacters(in: .whitespacesAndNewlines),
                            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                            restaurant: restaurant
                        )
                        modelContext.insert(visit)
                        restaurant.verdict = verdict
                        if date > restaurant.lastVisitedAt {
                            restaurant.lastVisitedAt = date
                        }
                        SpotlightIndexer.index(restaurant)
                        do {
                            try modelContext.save()
                            dismiss()
                        } catch {
                            detailLogger.error("Failed to save visit: \(error.localizedDescription, privacy: .public)")
                            saveErrorMessage = "No se pudo guardar la visita."
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
            .persistenceErrorAlert($saveErrorMessage)
        }
    }
}
