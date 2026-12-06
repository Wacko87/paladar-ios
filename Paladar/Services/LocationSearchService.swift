import CoreLocation
import Foundation
import MapKit
import Observation

/// Resolved place details returned from MapKit search.
struct PlaceSearchResult: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let address: String
    let neighborhood: String
    let latitude: Double
    let longitude: Double
    let phoneNumber: String
    let websiteURL: String
}

/// Manages MapKit autocomplete suggestions and place resolution.
@MainActor
@Observable
final class LocationSearchService: NSObject, MKLocalSearchCompleterDelegate, CLLocationManagerDelegate {
    var query: String = "" {
        didSet {
            scheduleSearch(for: query)
        }
    }

    private(set) var suggestions: [MKLocalSearchCompletion] = []
    private(set) var isSearching: Bool = false
    var errorMessage: String?

    private let completer = MKLocalSearchCompleter()
    private let locationManager = CLLocationManager()
    private var debounceTask: Task<Void, Never>?
    private var activeSearch: MKLocalSearch?

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.pointOfInterest, .address]
        completer.pointOfInterestFilter = MKPointOfInterestFilter(including: [
            .restaurant, .cafe, .bakery, .brewery, .winery, .foodMarket
        ])
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Requests When-In-Use location authorization if undetermined and biases MapKit search nearby.
    func requestLocationPermissionIfNeeded() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        default:
            break
        }
    }

    private func scheduleSearch(for text: String) {
        debounceTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            suggestions = []
            isSearching = false
            return
        }

        isSearching = true
        debounceTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            completer.queryFragment = trimmed
        }
    }

    func clearSearch() {
        debounceTask?.cancel()
        query = ""
        suggestions = []
        isSearching = false
        errorMessage = nil
    }

    /// Resolves an autocomplete completion into full coordinate and contact metadata.
    func resolvePlace(_ completion: MKLocalSearchCompletion) async -> PlaceSearchResult? {
        activeSearch?.cancel()
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        activeSearch = search

        let title = completion.title
        let subtitle = completion.subtitle

        do {
            return try await withCheckedThrowingContinuation { continuation in
                search.start { response, error in
                    if let error {
                        continuation.resume(throwing: error)
                        return
                    }
                    guard let item = response?.mapItems.first else {
                        continuation.resume(returning: nil)
                        return
                    }
                    let coordinate = item.placemark.coordinate
                    let placemark = item.placemark

                    let streetParts = [placemark.thoroughfare, placemark.subThoroughfare]
                        .compactMap { $0 }
                        .joined(separator: " ")
                    let cityParts = [placemark.locality, placemark.administrativeArea]
                        .compactMap { $0 }
                        .joined(separator: ", ")

                    let formattedAddress = [streetParts, cityParts]
                        .filter { !$0.isEmpty }
                        .joined(separator: ", ")

                    let neighborhood = placemark.subLocality ?? placemark.locality ?? ""

                    continuation.resume(returning: PlaceSearchResult(
                        name: item.name ?? title,
                        address: formattedAddress.isEmpty ? subtitle : formattedAddress,
                        neighborhood: neighborhood,
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude,
                        phoneNumber: item.phoneNumber ?? "",
                        websiteURL: item.url?.absoluteString ?? ""
                    ))
                }
            }
        } catch is CancellationError {
            return nil
        } catch let error as MKError where error.code == .placemarkNotFound || error.code == .unknown {
            if Task.isCancelled { return nil }
            errorMessage = "No se pudo obtener la ubicación exacta."
            return nil
        } catch {
            if Task.isCancelled { return nil }
            errorMessage = "No se pudo obtener la ubicación exacta."
            return nil
        }
    }

    /// Opens a saved restaurant location directly in Apple Maps.
    static func openInAppleMaps(name: String, latitude: Double, longitude: Double) {
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = name
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }

    // MARK: - MKLocalSearchCompleterDelegate

    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.suggestions = self.completer.results
            self.isSearching = false
            self.errorMessage = nil
        }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isSearching = false
            self.errorMessage = "No se pudieron cargar las sugerencias. Revisa tu conexión."
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            let status = self.locationManager.authorizationStatus
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.locationManager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.completer.region = MKCoordinateRegion(
                center: coordinate,
                latitudinalMeters: 25_000,
                longitudinalMeters: 25_000
            )
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Non-fatal: MapKit search still works globally without user location bias.
    }
}
