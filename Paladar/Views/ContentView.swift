import SwiftUI

/// Root tab container switching between the restaurant list and interactive map.
struct ContentView: View {
    var body: some View {
        TabView {
            RestaurantListView()
                .tabItem {
                    Label("Restaurantes", systemImage: "fork.knife")
                }

            RestaurantMapView()
                .tabItem {
                    Label("Mapa", systemImage: "map")
                }
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .environment(LocationSearchService())
        .modelContainer(for: [Restaurant.self, VisitLog.self], inMemory: true)
}
