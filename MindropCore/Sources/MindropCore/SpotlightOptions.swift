import Foundation
import MindropDomain

/// The choices behind what Mindrop hands Spotlight that are still open questions, to be
/// settled on a real iPhone: the simulator's Spotlight drops every third-party item.
///
/// Release builds always use `shipping`. Debug builds read the Spotlight Experiments
/// screen's choices from the App Group, so the share extension indexes the same way.
public struct SpotlightOptions: Codable, Equatable, Sendable {
    /// The category's icon in place of Mindrop's on each result, with Mindrop's as a
    /// small badge. Shipped: it tells results apart at a glance.
    public var showsCategoryIcon: Bool
    /// A phone number in a Contacts or Family & People memory, handed to Spotlight for its
    /// Call button. Shipped: the number is already on the result's line.
    public var offersCall: Bool
    /// An address's coordinates, for Spotlight's Directions button. Finding them goes
    /// through Apple Maps, so the address leaves the device: not shipped.
    public var offersDirections: Bool
    /// The app entity on each item, with a priority from the Stack and from use, for
    /// Spotlight's Top Hit. Not shipped: measured on a physical iPhone (9 December 2026),
    /// it did not change which result was the Top Hit, and it cost the result its category
    /// icon and its tap, which opened nothing. Kept for Siri, and to measure again.
    public var associatesEntity: Bool
    /// The entity declared as a note (App Intents' `notes.note` schema, iOS 27), in place of
    /// the plain one. A Debug experiment: does Spotlight draw it as a richer Top Hit card, as
    /// it does Notes' own? Never shipped.
    public var associatesNoteEntity: Bool

    /// Which entity the attributes carry, if any. The note wins when both are on.
    public var entityKind: SpotlightEntity.Kind? {
        if associatesNoteEntity { return .note }
        return associatesEntity ? .memory : nil
    }

    public init(
        showsCategoryIcon: Bool = true,
        offersCall: Bool = true,
        offersDirections: Bool = false,
        associatesEntity: Bool = false,
        associatesNoteEntity: Bool = false
    ) {
        self.showsCategoryIcon = showsCategoryIcon
        self.offersCall = offersCall
        self.offersDirections = offersDirections
        self.associatesEntity = associatesEntity
        self.associatesNoteEntity = associatesNoteEntity
    }

    /// Written out by hand so that choices stored by an earlier experiment screen, with
    /// fields since dropped or added, still decode.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let shipping = SpotlightOptions.shipping
        showsCategoryIcon = try container.decodeIfPresent(Bool.self, forKey: .showsCategoryIcon) ?? shipping.showsCategoryIcon
        offersCall = try container.decodeIfPresent(Bool.self, forKey: .offersCall) ?? shipping.offersCall
        offersDirections = try container.decodeIfPresent(Bool.self, forKey: .offersDirections) ?? shipping.offersDirections
        associatesEntity = try container.decodeIfPresent(Bool.self, forKey: .associatesEntity) ?? shipping.associatesEntity
        associatesNoteEntity = try container.decodeIfPresent(Bool.self, forKey: .associatesNoteEntity) ?? shipping.associatesNoteEntity
    }

    public static let shipping = SpotlightOptions()

    /// What indexing uses right now.
    public static var current: SpotlightOptions {
        #if DEBUG
        guard let data = defaults?.data(forKey: defaultsKey),
              let options = try? JSONDecoder().decode(SpotlightOptions.self, from: data)
        else { return .shipping }
        return options
        #else
        return .shipping
        #endif
    }

    #if DEBUG
    /// Stores the experiment's choices. The caller reindexes.
    public static func setCurrent(_ options: SpotlightOptions) {
        defaults?.set(try? JSONEncoder().encode(options), forKey: defaultsKey)
    }
    #endif

    private static let defaultsKey = "spotlightOptions"
    private static var defaults: UserDefaults? { UserDefaults(suiteName: AppGroup.identifier) }
}
