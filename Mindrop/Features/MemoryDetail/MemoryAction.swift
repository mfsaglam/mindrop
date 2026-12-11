import Foundation
import MindropCore
import MindropDomain
import SwiftUI

/// A secondary action for a value that contains a street address or phone number.
struct MemoryAction {
    enum Kind {
        case directions
        case call
    }

    let kind: Kind
    let url: URL

    /// Numbers are only trusted where a phone number is what the memory is about, because
    /// the system's detector also reads card and social security numbers as phone numbers.
    /// Wider than Spotlight's Call button: Health holds doctors and pharmacies.
    static let callableCategories: Set<MemoryCategory> = ValueDetector.callableCategories.union([.health])

    init?(memory: Memory) {
        let value = memory.value
        if let point = ValueDetector.coordinate(in: value), let url = Self.directions(to: point) {
            // A point written by "Add Current Location": the exact spot, not the street.
            (kind, self.url) = (.directions, url)
        } else if let address = ValueDetector.address(in: value, category: memory.category?.category),
           let url = Self.directions(to: address) {
            (kind, self.url) = (.directions, url)
        } else if let number = ValueDetector.phoneNumber(
                      in: value,
                      category: memory.category?.category,
                      categories: Self.callableCategories
                  ),
                  let url = URL(string: "tel:\(number.filter { $0.isNumber || $0 == "+" })") {
            (kind, self.url) = (.call, url)
        } else {
            return nil
        }
    }

    var title: LocalizedStringResource {
        switch kind {
        case .directions: "Directions"
        case .call: "Call"
        }
    }

    var symbolName: String {
        switch kind {
        case .directions: "arrow.triangle.turn.up.right.diamond"
        case .call: "phone"
        }
    }

    /// Apple Maps, walking or driving back to the point from where the user is.
    private static func directions(to point: Coordinate) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/directions")
        components?.queryItems = [URLQueryItem(name: "destination", value: "\(point.latitude),\(point.longitude)")]
        return components?.url
    }

    /// Apple Maps, routing to the address from where the user is.
    private static func directions(to address: String) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "daddr", value: address)]
        return components?.url
    }
}
