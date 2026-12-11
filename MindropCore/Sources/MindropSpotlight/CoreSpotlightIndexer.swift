#if canImport(CoreSpotlight)
import CoreSpotlight
#endif
import Foundation
import MindropCore
import MindropDomain
import UniformTypeIdentifiers

/// What only the app can add to an item: drawing an icon needs UIKit, and locating an
/// address needs MapKit. The share extension indexes without them; what it saves has no
/// category yet, and the app reindexes it once it has one.
public struct SpotlightExtras: Sendable {
    /// A PNG per category, shown on results in place of Mindrop's icon.
    public var categoryIcons: [MemoryCategory: Data]
    /// Coordinates for an address, for the Directions experiment. Nil when not found.
    public var locate: (@Sendable (String) async -> SpotlightLocation?)?
    /// A small image of a kept photo, drawn as the result's thumbnail. Nil when the file
    /// is missing; the category icon stands in.
    public var photoThumbnail: (@Sendable (MemoryPhoto) async -> Data?)?
    #if canImport(CoreSpotlight)
    /// Attaches the app entity to an item's attributes, with its priority. Only the app can:
    /// the entity's type is registered with the system through the app's App Intents
    /// metadata, so an extension leaves it out and the app adds it later.
    public var associateEntity: (@Sendable (SpotlightEntity, CSSearchableItemAttributeSet) -> Void)?
    #endif

    #if canImport(CoreSpotlight)
    public init(
        categoryIcons: [MemoryCategory: Data] = [:],
        locate: (@Sendable (String) async -> SpotlightLocation?)? = nil,
        photoThumbnail: (@Sendable (MemoryPhoto) async -> Data?)? = nil,
        associateEntity: (@Sendable (SpotlightEntity, CSSearchableItemAttributeSet) -> Void)? = nil
    ) {
        self.categoryIcons = categoryIcons
        self.locate = locate
        self.photoThumbnail = photoThumbnail
        self.associateEntity = associateEntity
    }
    #else
    public init(
        categoryIcons: [MemoryCategory: Data] = [:],
        locate: (@Sendable (String) async -> SpotlightLocation?)? = nil,
        photoThumbnail: (@Sendable (MemoryPhoto) async -> Data?)? = nil
    ) {
        self.categoryIcons = categoryIcons
        self.locate = locate
        self.photoThumbnail = photoThumbnail
    }
    #endif

    public static let none = SpotlightExtras()
}

public struct SpotlightLocation: Sendable, Equatable {
    public var latitude: Double
    public var longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

#if canImport(CoreSpotlight)
// watchOS has no Spotlight: the watch app saves memories, the iPhone indexes them.

/// Core Spotlight implementation of the indexing boundary.
///
/// `@unchecked` because `CSSearchableIndex` is not annotated `Sendable`; Apple
/// documents it as safe to use from any thread, and the reference here is immutable.
public struct CoreSpotlightIndexer: SpotlightIndexing, @unchecked Sendable {
    private let searchableIndex: CSSearchableIndex
    private let extras: SpotlightExtras
    private let domainIdentifier: String

    public init(
        searchableIndex: CSSearchableIndex = .default(), extras: SpotlightExtras = .none,
        domainIdentifier: String = SpotlightAttributes.domain
    ) {
        self.searchableIndex = searchableIndex
        self.extras = extras
        self.domainIdentifier = domainIdentifier
    }

    /// Where Directions go: a point written in the value as it is, otherwise the address
    /// looked up, when looking up is on.
    static func location(
        for attributes: SpotlightAttributes,
        locate: (@Sendable (String) async -> SpotlightLocation?)?
    ) async -> SpotlightLocation? {
        if let point = attributes.coordinate {
            return SpotlightLocation(latitude: point.latitude, longitude: point.longitude)
        }
        guard let address = attributes.address, let locate else { return nil }
        return await locate(address)
    }

    /// The kept photo's thumbnail, otherwise the category's icon.
    static func icon(for attributes: SpotlightAttributes, extras: SpotlightExtras) async -> Data? {
        if let photo = attributes.photo, let thumbnail = extras.photoThumbnail, let data = await thumbnail(photo) {
            return data
        }
        return attributes.iconCategory.flatMap { extras.categoryIcons[$0] }
    }

    public func index(_ items: [SpotlightAttributes]) async throws {
        guard !items.isEmpty else { return }
        var searchableItems: [CSSearchableItem] = []
        for attributes in items {
            let location = await Self.location(for: attributes, locate: extras.locate)
            let item = Self.searchableItem(
                for: attributes,
                icon: await Self.icon(for: attributes, extras: extras),
                location: location,
                domainIdentifier: domainIdentifier
            )
            if let entity = attributes.entity, let associateEntity = extras.associateEntity {
                associateEntity(entity, item.attributeSet)
            }
            searchableItems.append(item)
        }
        try await searchableIndex.indexSearchableItems(searchableItems)
    }

    public var attachesEntities: Bool { extras.associateEntity != nil }

    public func remove(ids: [UUID]) async throws {
        guard !ids.isEmpty else { return }
        try await searchableIndex.deleteSearchableItems(withIdentifiers: ids.map(\.uuidString))
    }

    public func removeAll() async throws {
        try await searchableIndex.deleteSearchableItems(withDomainIdentifiers: [domainIdentifier])
    }

    public func indexedItems() async throws -> [String: String] {
        // The names `SearchableItemAttribute` gives these attributes from iOS 27 on,
        // spelled out because Mindrop still runs on iOS 26.
        let context = CSSearchQueryContext()
        context.fetchAttributes = ["kMDItemDisplayName"]
        let query = CSSearchQuery(
            queryString: "_kMDItemDomainIdentifier == \"\(domainIdentifier)\"",
            queryContext: context
        )
        var found: [String: String] = [:]
        for try await result in query.results {
            found[result.item.uniqueIdentifier] = result.item.attributeSet.displayName ?? ""
        }
        return found
    }

    static func searchableItem(
        for attributes: SpotlightAttributes,
        icon: Data? = nil,
        location: SpotlightLocation? = nil,
        domainIdentifier: String? = nil
    ) -> CSSearchableItem {
        let attributeSet = CSSearchableItemAttributeSet(contentType: .text)
        attributeSet.title = attributes.title
        attributeSet.displayName = attributes.displayName
        attributeSet.textContent = attributes.textContent
        attributeSet.keywords = attributes.keywords
        // Ranking signals. Every memory is something the user wrote down themselves,
        // which Spotlight documents as telling it apart from content an app pushes.
        attributeSet.userCreated = true
        attributeSet.lastUsedDate = attributes.lastUsedDate
        attributeSet.rankingHint = attributes.rankingHint.map(NSNumber.init(value:))
        attributeSet.thumbnailData = icon
        // Spotlight draws a Call button for these, and a Directions button for the
        // coordinates. On the simulator both appeared only after it was restarted.
        if let phoneNumber = attributes.phoneNumber {
            attributeSet.phoneNumbers = [phoneNumber]
            attributeSet.supportsPhoneCall = true
        }
        if let location {
            attributeSet.latitude = NSNumber(value: location.latitude)
            attributeSet.longitude = NSNumber(value: location.longitude)
            attributeSet.supportsNavigation = true
        }

        let item = CSSearchableItem(
            uniqueIdentifier: attributes.identifier,
            domainIdentifier: domainIdentifier ?? attributes.domainIdentifier,
            attributeSet: attributeSet
        )
        // Indexed items otherwise expire about a month after indexing, which would
        // make saved memories quietly disappear from Spotlight.
        item.expirationDate = attributes.expirationDate
        return item
    }
}
#endif
