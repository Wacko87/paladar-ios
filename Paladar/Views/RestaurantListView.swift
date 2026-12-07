import OSLog
import SwiftData
import SwiftUI

private let listLogger = Logger(subsystem: "es.wacko87.paladar", category: "RestaurantList")

/// Main searchable and filterable list of visited restaurants.
struct RestaurantListView: View {
    @Environment(\.modelContext) private var modelContext

    @Binding var spotlightRestaurantID: UUID?

    @Query(sort: \Restaurant.lastVisitedAt, order: .reverse)
    private var restaurants: [Restaurant]

    @State private var filter = RestaurantFilter()
    @State private var showingAddSheet = false
    @State private var showingPrivacySheet = false
    @State private var randomPick: Restaurant?
    @State private var saveErrorMessage: String?

    init(spotlightRestaurantID: Binding<UUID?> = .constant(nil)) {
        _spotlightRestaurantID = spotlightRestaurantID
    }

    private var filteredRestaurants: [Restaurant] {
        filter.apply(to: restaurants)
    }

    private var availableCuisines: [String] {
        Array(Set(restaurants.map(\.cuisine))).sorted()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    if !restaurants.isEmpty {
                        BentoStatsHeader(
                            totalCount: restaurants.count,
                            repeatCount: restaurants.count { $0.verdict == .repeatVisit },
                            isRepeatFilterActive: filter.selectedVerdict == .repeatVisit,
                            onTapTotal: { filter.selectedVerdict = nil },
                            onTapRepeat: {
                                filter.selectedVerdict = (filter.selectedVerdict == .repeatVisit) ? nil : .repeatVisit
                            }
                        )

                        verdictFilterStrip
                    }

                    if filteredRestaurants.isEmpty {
                        emptyStateView
                            .padding(.top, 20)
                    } else {
                        LazyVStack(spacing: -14) {
                            ForEach(Array(filteredRestaurants.enumerated()), id: \.element.id) { index, restaurant in
                                NavigationLink {
                                    RestaurantDetailView(restaurant: restaurant)
                                } label: {
                                    RestaurantRowView(restaurant: restaurant)
                                }
                                .buttonStyle(.plain)
                                .zIndex(Double(index))
                                .contextMenu {
                                    Button {
                                        toggleRepeatVerdict(for: restaurant)
                                    } label: {
                                        Label(
                                            restaurant.verdict == .repeatVisit ? "Marcar como Me gustó" : "Marcar como Repetiría",
                                            systemImage: restaurant.verdict == .repeatVisit ? "hand.thumbsup.fill" : "heart.fill"
                                        )
                                    }

                                    Button(role: .destructive) {
                                        deleteRestaurant(restaurant)
                                    } label: {
                                        Label("Eliminar", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Paladar")
            .searchable(text: $filter.searchText, prompt: "Nombre, barrio, cocina o plato")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    filterAndSortMenu
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !filteredRestaurants.isEmpty {
                        Button {
                            pickRandomRestaurant()
                        } label: {
                            Image(systemName: "dice.fill")
                        }
                        .accessibilityLabel("¿Dónde vamos hoy?")
                    }

                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Añadir restaurante")
                }
            }
            .navigationDestination(item: $randomPick) { restaurant in
                RestaurantDetailView(restaurant: restaurant)
            }
            .onChange(of: spotlightRestaurantID) { _, newID in
                openSpotlightRestaurant(id: newID)
            }
            .onAppear {
                openSpotlightRestaurant(id: spotlightRestaurantID)
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: randomPick?.id)
            .sensoryFeedback(.selection, trigger: filter.selectedVerdict)
            .sheet(isPresented: $showingAddSheet) {
                RestaurantFormView()
            }
            .sheet(isPresented: $showingPrivacySheet) {
                PrivacyInfoSheet()
            }
            .persistenceErrorAlert($saveErrorMessage)
        }
    }

    private var verdictFilterStrip: some View {
        let counts = Dictionary(restaurants.map { ($0.verdict, 1) }, uniquingKeysWith: +)
        let columns = [GridItem(.adaptive(minimum: 105), spacing: 8)]

        return LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            filterChip(title: "Todos (\(restaurants.count))", isSelected: filter.selectedVerdict == nil) {
                filter.selectedVerdict = nil
            }

            ForEach(Verdict.allCases) { verdict in
                let count = counts[verdict, default: 0]
                filterChip(
                    title: "\(verdict.title) (\(count))",
                    systemImage: verdict.systemImage,
                    tint: verdict.tintColor,
                    isSelected: filter.selectedVerdict == verdict
                ) {
                    filter.selectedVerdict = (filter.selectedVerdict == verdict) ? nil : verdict
                }
            }
        }
    }

    private func filterChip(
        title: String,
        systemImage: String? = nil,
        tint: Color = .accentColor,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .font(.caption.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .liquidGlassChip(tint: tint, isSelected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var filterAndSortMenu: some View {
        Menu {
            Picker("Ordenar por", selection: $filter.sortOrder) {
                ForEach(RestaurantSortOrder.allCases) { order in
                    Text(order.title).tag(order)
                }
            }

            if !availableCuisines.isEmpty {
                Menu("Tipo de cocina") {
                    Button("Todas") { filter.selectedCuisine = nil }
                    ForEach(availableCuisines, id: \.self) { cuisine in
                        Button {
                            filter.selectedCuisine = cuisine
                        } label: {
                            if filter.selectedCuisine == cuisine {
                                Label(cuisine, systemImage: "checkmark")
                            } else {
                                Text(cuisine)
                            }
                        }
                    }
                }
            }

            Menu("Precio") {
                Button("Todos") { filter.selectedPriceRange = nil }
                ForEach(PriceRange.allCases) { price in
                    Button {
                        filter.selectedPriceRange = price
                    } label: {
                        if filter.selectedPriceRange == price {
                            Label("\(price.rawValue) — \(price.description)", systemImage: "checkmark")
                        } else {
                            Text("\(price.rawValue) — \(price.description)")
                        }
                    }
                }
            }

            if filter.hasActiveFilters {
                Divider()
                Button("Limpiar filtros", role: .destructive) {
                    filter.resetFilters()
                }
            }

            Divider()
            Button {
                showingPrivacySheet = true
            } label: {
                Label("Privacidad e información", systemImage: "hand.raised")
            }
        } label: {
            Label(
                "Filtros",
                systemImage: filter.hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle"
            )
        }
    }

    @ViewBuilder
    private var emptyStateView: some View {
        if restaurants.isEmpty {
            ContentUnavailableView {
                Label("Tu diario está vacío", systemImage: "fork.knife")
            } description: {
                Text("Guarda los restaurantes que visitas para recordar qué pedir y si merece la pena repetir.")
            } actions: {
                Button("Añadir primer restaurante") {
                    showingAddSheet = true
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.top, 40)
        } else {
            ContentUnavailableView {
                Label("Sin resultados", systemImage: "magnifyingglass")
            } description: {
                Text("Prueba a cambiar la búsqueda o los filtros activos.")
            } actions: {
                Button("Limpiar filtros") {
                    filter.searchText = ""
                    filter.resetFilters()
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 40)
        }
    }

    private func toggleRepeatVerdict(for restaurant: Restaurant) {
        restaurant.verdict = (restaurant.verdict == .repeatVisit) ? .liked : .repeatVisit
        SpotlightIndexer.index(restaurant)
        do {
            try modelContext.save()
        } catch {
            listLogger.error("Failed to save verdict toggle: \(error.localizedDescription, privacy: .public)")
            saveErrorMessage = "No se pudo guardar el cambio de valoración."
        }
    }

    private func deleteRestaurant(_ restaurant: Restaurant) {
        SpotlightIndexer.remove(id: restaurant.id)
        modelContext.delete(restaurant)
        do {
            try modelContext.save()
        } catch {
            listLogger.error("Failed to delete restaurant: \(error.localizedDescription, privacy: .public)")
            saveErrorMessage = "No se pudo eliminar el restaurante."
        }
    }

    private func openSpotlightRestaurant(id: UUID?) {
        guard let id else { return }
        if let match = restaurants.first(where: { $0.id == id }) {
            randomPick = match
            spotlightRestaurantID = nil
        }
    }

    private func pickRandomRestaurant() {
        let pool = filteredRestaurants.filter { $0.verdict == .repeatVisit }
        randomPick = (pool.isEmpty ? filteredRestaurants : pool).randomElement()
    }
}
