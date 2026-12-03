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
        if let address = ValueDetector.address(in: value, category: memory.category?.category),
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

    /// A value that is a web address and nothing else; "example.com/menu" counts.
    static func webAddress(in value: String) -> URL? {
        guard !value.contains(where: \.isWhitespace) else { return nil }
        if let url = URL(string: value), url.host() != nil,
           ["http", "https"].contains(url.scheme?.lowercased()) {
            return url
        }
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue),
              let match = detector.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)),
              match.range == NSRange(value.startIndex..., in: value),
              let url = match.url,
              ["http", "https"].contains(url.scheme?.lowercased())
        else { return nil }
        return url
    }

    /// Apple Maps, routing to the address from where the user is.
    private static func directions(to address: String) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "daddr", value: address)]
        return components?.url
    }
}
