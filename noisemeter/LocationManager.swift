import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    @Published var currentLocation: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var locationError: String?
    
    private let locationManager = CLLocationManager()
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 10 // Update every 10 meters
    }
    
    func requestLocationPermission() {
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            locationError = "Location access denied. Please enable location access in Settings to map noise levels."
        case .authorizedWhenInUse, .authorizedAlways:
            startLocationUpdates()
        @unknown default:
            locationError = "Unknown location authorization status"
        }
    }
    
    func startLocationUpdates() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            requestLocationPermission()
            return
        }
        
        guard CLLocationManager.locationServicesEnabled() else {
            locationError = "Location services are disabled"
            return
        }
        
        locationManager.startUpdatingLocation()
    }
    
    func stopLocationUpdates() {
        locationManager.stopUpdatingLocation()
    }
    
    // Get location name for display
    func getLocationName(for location: CLLocation, completion: @escaping (String) -> Void) {
        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(location) { placemarks, error in
            if let error = error {
                print("Reverse geocoding error: \(error)")
                completion("Unknown Location")
                return
            }
            
            guard let placemark = placemarks?.first else {
                completion("Unknown Location")
                return
            }
            
            var locationComponents: [String] = []
            
            if let name = placemark.name {
                locationComponents.append(name)
            }
            
            if let locality = placemark.locality {
                locationComponents.append(locality)
            }
            
            if let administrativeArea = placemark.administrativeArea {
                locationComponents.append(administrativeArea)
            }
            
            let locationName = locationComponents.joined(separator: ", ")
            completion(locationName.isEmpty ? "Unknown Location" : locationName)
        }
    }
    
    // Check if location is in a sensitive area (temple, school, hospital, etc.)
    func checkSensitiveArea(for location: CLLocation, completion: @escaping (SensitiveAreaType?) -> Void) {
        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(location) { placemarks, error in
            if let error = error {
                print("Sensitive area check error: \(error)")
                completion(nil)
                return
            }
            
            guard let placemark = placemarks?.first else {
                completion(nil)
                return
            }
            
            // Check for sensitive locations based on placemark data
            let name = placemark.name?.lowercased() ?? ""
            let category = placemark.areasOfInterest?.first?.lowercased() ?? ""
            
            if name.contains("temple") || name.contains("mosque") || name.contains("church") || 
               name.contains("mandir") || name.contains("masjid") {
                completion(.religiousPlace)
            } else if name.contains("school") || name.contains("college") || name.contains("university") {
                completion(.educational)
            } else if name.contains("hospital") || name.contains("clinic") || name.contains("medical") {
                completion(.medical)
            } else if name.contains("residential") || category.contains("residential") {
                completion(.residential)
            } else {
                completion(nil)
            }
        }
    }
    
    // Calculate distance to known quiet zones
    func findNearbyQuietZones(completion: @escaping ([QuietZone]) -> Void) {
        guard let currentLocation = currentLocation else {
            completion([])
            return
        }
        
        // This would typically query a backend service
        // For now, we'll return some sample quiet zones in Indian cities
        let sampleQuietZones = getSampleQuietZones()
        
        let nearbyZones = sampleQuietZones.filter { zone in
            let distance = currentLocation.distance(from: CLLocation(
                latitude: zone.coordinate.latitude,
                longitude: zone.coordinate.longitude
            ))
            return distance <= 5000 // Within 5km
        }.sorted { zone1, zone2 in
            let distance1 = currentLocation.distance(from: CLLocation(
                latitude: zone1.coordinate.latitude,
                longitude: zone1.coordinate.longitude
            ))
            let distance2 = currentLocation.distance(from: CLLocation(
                latitude: zone2.coordinate.latitude,
                longitude: zone2.coordinate.longitude
            ))
            return distance1 < distance2
        }
        
        completion(Array(nearbyZones.prefix(5))) // Return top 5 closest
    }
    
    private func getSampleQuietZones() -> [QuietZone] {
        // Sample quiet zones in major Indian cities
        return [
            QuietZone(name: "Lalbagh Botanical Garden", coordinate: CLLocationCoordinate2D(latitude: 12.9507, longitude: 77.5848), type: .park, averageDbLevel: 45),
            QuietZone(name: "Cubbon Park", coordinate: CLLocationCoordinate2D(latitude: 12.9762, longitude: 77.5929), type: .park, averageDbLevel: 50),
            QuietZone(name: "India Gate Lawns", coordinate: CLLocationCoordinate2D(latitude: 28.6129, longitude: 77.2295), type: .park, averageDbLevel: 55),
            QuietZone(name: "Marine Drive Promenade", coordinate: CLLocationCoordinate2D(latitude: 18.9439, longitude: 72.8243), type: .waterfront, averageDbLevel: 52),
            QuietZone(name: "Theosophical Society", coordinate: CLLocationCoordinate2D(latitude: 13.0358, longitude: 80.2661), type: .cultural, averageDbLevel: 40),
            QuietZone(name: "Sanjay Gandhi National Park", coordinate: CLLocationCoordinate2D(latitude: 19.2147, longitude: 72.9081), type: .park, averageDbLevel: 35),
            QuietZone(name: "Deer Park", coordinate: CLLocationCoordinate2D(latitude: 28.5494, longitude: 77.1640), type: .park, averageDbLevel: 48)
        ]
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        DispatchQueue.main.async { [weak self] in
            self?.currentLocation = location
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.locationError = "Failed to get location: \(error.localizedDescription)"
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        DispatchQueue.main.async { [weak self] in
            self?.authorizationStatus = status
            
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                self?.startLocationUpdates()
                self?.locationError = nil
            case .denied, .restricted:
                self?.locationError = "Location access denied"
            case .notDetermined:
                break
            @unknown default:
                self?.locationError = "Unknown authorization status"
            }
        }
    }
}

// MARK: - Supporting Types
// SensitiveAreaType moved to HealthImpact.swift to avoid duplication

struct QuietZone {
    let name: String
    let coordinate: CLLocationCoordinate2D
    let type: QuietZoneType
    let averageDbLevel: Float
    let description: String?
    
    init(name: String, coordinate: CLLocationCoordinate2D, type: QuietZoneType, averageDbLevel: Float, description: String? = nil) {
        self.name = name
        self.coordinate = coordinate
        self.type = type
        self.averageDbLevel = averageDbLevel
        self.description = description
    }
}

enum QuietZoneType: String, CaseIterable {
    case park = "Park"
    case library = "Library"
    case waterfront = "Waterfront"
    case cultural = "Cultural Site"
    case residential = "Quiet Residential"
    
    var icon: String {
        switch self {
        case .park: return "leaf"
        case .library: return "books.vertical"
        case .waterfront: return "water.waves"
        case .cultural: return "building.columns"
        case .residential: return "house"
        }
    }
}