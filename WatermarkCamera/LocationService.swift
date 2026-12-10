import Foundation
import CoreLocation

final class LocationService: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var completion: ((String) -> Void)?
    private(set) var addressText = "定位中..."

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.requestWhenInUseAuthorization()
    }

    func requestLocation(completion: @escaping (String) -> Void) {
        self.completion = completion
        manager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        geocoder.reverseGeocodeLocation(location) { [weak self] places, _ in
            guard let self = self else { return }
            var text = ""
            if let p = places?.first {
                var parts: [String] = []
                if let city = p.locality { parts.append(city) }
                if let district = p.subLocality { parts.append(district) }
                if let street = p.thoroughfare { parts.append(street) }
                if let name = p.name { parts.append(name) }
                text = parts.joined()
            }
            if text.isEmpty {
                text = String(format: "%.4f, %.4f",
                              location.coordinate.latitude,
                              location.coordinate.longitude)
            }
            self.addressText = text
            DispatchQueue.main.async { self.completion?(text) }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let text = "定位不可用"
        addressText = text
        DispatchQueue.main.async { self.completion?(text) }
    }
}
