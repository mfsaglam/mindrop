import Foundation

/// A point on the map, written into a value as its own line: "41.02345, 29.02561".
public struct Coordinate: Sendable, Hashable, Codable {
    public var latitude: Double
    public var longitude: Double

    public init?(latitude: Double, longitude: Double) {
        guard (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        self.latitude = latitude
        self.longitude = longitude
    }

    /// Five decimals, about a metre: enough to find a car in a car park. Always with a
    /// point, whatever the language, so it reads back the same on every device.
    public var text: String {
        String(format: "%.5f, %.5f", locale: Locale(identifier: "en_US_POSIX"), latitude, longitude)
    }
}

/// Where the user is, for "Add Current Location" in the editor: the exact point and, when
/// Apple Maps could name it, the street address.
public struct CurrentPlace: Sendable, Hashable {
    public var coordinate: Coordinate
    public var address: String?

    public init(coordinate: Coordinate, address: String? = nil) {
        self.coordinate = coordinate
        self.address = address
    }

    /// The address, for people and for search, over the coordinates, for directions to the
    /// exact spot. Each on its own line.
    public var lines: String {
        let address = address.map {
            $0.split(whereSeparator: \.isNewline)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
        }
        return [address, coordinate.text].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: "\n")
    }

    /// The value with the place added below what is already written ("B2, pillar 14").
    public func appended(to value: String) -> String {
        let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? lines : value + "\n" + lines
    }
}

extension ValueDetector {
    /// The first line that is a latitude and longitude and nothing else, as "Add Current
    /// Location" writes it: "41.02345, 29.02561". Both need a decimal point, so a pair of
    /// plain numbers ("12, 40") is not taken for a place.
    public static func coordinate(in value: String) -> Coordinate? {
        for line in value.split(whereSeparator: \.isNewline) {
            guard let match = line.wholeMatch(of: /\s*(-?\d{1,3}\.\d+)\s*,\s*(-?\d{1,3}\.\d+)\s*/),
                  let latitude = Double(match.1), let longitude = Double(match.2),
                  let coordinate = Coordinate(latitude: latitude, longitude: longitude)
            else { continue }
            return coordinate
        }
        return nil
    }
}
