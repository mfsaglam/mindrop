import Foundation

/// Finds the parts of a value Spotlight and the detail screen can act on: a number to call,
/// a place to go to.
public enum ValueDetector {
    /// Categories whose numbers are worth a Call button. The system's detector also reads
    /// a social security number, "987-65-4321", as a phone number, so it is only trusted
    /// where a phone number is what the memory is about.
    public static let callableCategories: Set<MemoryCategory> = [.contact, .people]

    /// The first phone number in a memory filed under one of `categories`, Contacts or
    /// Family & People unless told otherwise, as written.
    public static func phoneNumber(
        in value: String,
        category: MemoryCategory?,
        categories: Set<MemoryCategory> = callableCategories
    ) -> String? {
        guard let category, categories.contains(category) else { return nil }
        return firstMatch(of: .phoneNumber, in: value)?.phoneNumber
    }

    /// The value itself for a memory filed under Places, otherwise the first address the
    /// system recognises in it. Recognition is weak outside a few countries' formats, so
    /// the category counts for more.
    public static func address(in value: String, category: MemoryCategory?) -> String? {
        if category == .address { return value }
        guard let match = firstMatch(of: .address, in: value),
              let range = Range(match.range, in: value)
        else { return nil }
        return String(value[range])
    }

    /// A value that is a web address and nothing else; "example.com/menu" counts.
    public static func webAddress(in value: String) -> URL? {
        guard !value.contains(where: \.isWhitespace) else { return nil }
        if let url = URL(string: value), url.host() != nil,
           ["http", "https"].contains(url.scheme?.lowercased()) {
            return url
        }
        guard let match = firstMatch(of: .link, in: value),
              match.range == NSRange(value.startIndex..., in: value),
              let url = match.url,
              ["http", "https"].contains(url.scheme?.lowercased())
        else { return nil }
        return url
    }

    private static func firstMatch(of type: NSTextCheckingResult.CheckingType, in value: String) -> NSTextCheckingResult? {
        guard let detector = try? NSDataDetector(types: type.rawValue) else { return nil }
        return detector.firstMatch(in: value, range: NSRange(value.startIndex..., in: value))
    }
}
