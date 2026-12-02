import CoreLocation

enum LocationError: LocalizedError {
    case denied, timeout, noAddress

    var errorDescription: String? {
        switch self {
        case .denied: "Location access is off. Turn it on in Settings > Fold."
        case .timeout: "Could not get a location fix. Try again outside."
        case .noAddress: "No address found for this spot."
        }
    }
}

enum LocationFetcher {
    static func current() async throws -> Place {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        let location = try await withThrowingTaskGroup(of: CLLocation.self) { group in
            group.addTask {
                for try await update in CLLocationUpdate.liveUpdates() {
                    if update.authorizationDenied || update.authorizationDeniedGlobally { throw LocationError.denied }
                    if let l = update.location, l.horizontalAccuracy >= 0, l.horizontalAccuracy < 150 { return l }
                }
                throw LocationError.timeout
            }
            group.addTask {
                try await Task.sleep(for: .seconds(20))
                throw LocationError.timeout
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else { throw LocationError.timeout }
            return first
        }
        let marks = try await CLGeocoder().reverseGeocodeLocation(location)
        guard let m = marks.first else { throw LocationError.noAddress }
        let parts = [m.name, m.subLocality, m.locality, m.administrativeArea, m.postalCode, m.country]
            .compactMap { $0 }.filter { !$0.isEmpty }
        var seen = Set<String>()
        let address = parts.filter { seen.insert($0).inserted }.joined(separator: ", ")
        return Place(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
                     name: m.name, address: address, city: m.locality ?? m.subAdministrativeArea ?? "",
                     state: m.administrativeArea ?? "", pinCode: m.postalCode ?? "", country: m.country ?? "")
    }
}
