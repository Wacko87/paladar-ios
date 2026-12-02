import SwiftData
import SwiftUI

/// In-app privacy, backup export, and app information sheet required for App Store Guideline 5.1.2.
struct PrivacyInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Restaurant.name) private var restaurants: [Restaurant]

    var body: some View {
        NavigationStack {
            List {
                Section("Privacidad y datos") {
                    Label {
                        Text("Tus restaurantes, notas y fotos se guardan únicamente en tu dispositivo y en tu cuenta privada de iCloud (CloudKit).")
                    } icon: {
                        Image(systemName: "icloud.fill")
                            .foregroundStyle(.blue)
                    }

                    Label {
                        Text("Paladar no recopila analítica, no incluye rastreadores ni comparte datos con terceros.")
                    } icon: {
                        Image(systemName: "hand.raised.fill")
                            .foregroundStyle(.green)
                    }

                    Label {
                        Text("La ubicación se usa solo mientras utilizas la app para buscar restaurantes en Apple Maps.")
                    } icon: {
                        Image(systemName: "location.fill")
                            .foregroundStyle(.orange)
                    }
                }

                Section("Copia de seguridad") {
                    if let exportURL = RestaurantExporter.exportJSON(from: restaurants), !restaurants.isEmpty {
                        ShareLink(item: exportURL) {
                            Label("Exportar restaurantes (JSON)", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        Label("Añade restaurantes para poder exportar", systemImage: "square.and.arrow.up")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Versión") {
                    LabeledContent("Aplicación", value: "Paladar")
                    LabeledContent(
                        "Versión",
                        value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.1"
                    )
                }
            }
            .navigationTitle("Privacidad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}
