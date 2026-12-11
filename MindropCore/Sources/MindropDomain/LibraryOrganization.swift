import Foundation

/// Local revisions belong to an individual folder, assignment, or Stack position.
/// A revision with no value is an explicit removal. An absent revision is unknown.
package struct LibraryRevision: Codable, Comparable, Sendable {
    package let milliseconds: Int64
    package let operationID: UUID?

    package init(milliseconds: Int64, operationID: UUID?) {
        self.milliseconds = milliseconds
        self.operationID = operationID
    }

    package static let legacy = Self(milliseconds: 0, operationID: nil)

    package static func after(_ previous: Self?) -> Self {
        let now = Int64(Date.now.timeIntervalSince1970 * 1_000)
        return Self(milliseconds: max(now, (previous?.milliseconds ?? 0) + 1), operationID: UUID())
    }

    package static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.milliseconds != rhs.milliseconds { return lhs.milliseconds < rhs.milliseconds }
        return (lhs.operationID?.uuidString ?? "") < (rhs.operationID?.uuidString ?? "")
    }
}

package struct LibraryChange<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    package let value: Value?
    package let revision: LibraryRevision

    package init(value: Value?, revision: LibraryRevision) {
        self.value = value
        self.revision = revision
    }

    package static func legacy(_ value: Value) -> Self {
        Self(value: value, revision: .legacy)
    }

    package static func set(_ value: Value?, replacing previous: Self?) -> Self {
        Self(value: value, revision: .after(previous?.revision))
    }

    package func merging(_ remote: Self) -> Self {
        revision > remote.revision ? self : remote
    }
}

/// Whether a folder is shared with other people through iCloud, and from which side.
public enum FolderSharing: String, Codable, Sendable {
    /// This account shares it: its memories stay in this account's iCloud.
    case owner
    /// Someone else shares it with this account, which reads and edits its memories.
    case participant
}

package struct LibraryFolderDetails: Codable, Equatable, Sendable {
    package let name: String
    package let order: Int
    /// Nil for a folder that is not shared. Older versions ignore it.
    package let sharing: FolderSharing?

    package init(name: String, order: Int, sharing: FolderSharing? = nil) {
        self.name = name
        self.order = order
        self.sharing = sharing
    }
}

package struct LibraryStackPosition: Codable, Equatable, Sendable {
    package var membership: LibraryChange<Bool>
    package var rank: LibraryChange<Int>

    package init(membership: LibraryChange<Bool>, rank: LibraryChange<Int>) {
        self.membership = membership
        self.rank = rank
    }

    package var isIncluded: Bool { membership.value == true }

    package func merging(_ remote: Self) -> Self {
        Self(membership: membership.merging(remote.membership), rank: rank.merging(remote.rank))
    }
}

package struct LibraryRecordRevision: Codable, Equatable, Sendable {
    package let value: LibraryRevision
    package var rank: LibraryRevision? = nil

    package init(value: LibraryRevision, rank: LibraryRevision? = nil) {
        self.value = value
        self.rank = rank
    }
}

package enum LibraryRecord: Codable, Equatable, Sendable {
    package enum Kind: String, Codable, Sendable {
        case folder
        case placement
        case stack
    }

    case folder(LibraryChange<LibraryFolderDetails>)
    case placement(LibraryChange<UUID>)
    case stack(LibraryStackPosition)

    package var kind: Kind {
        switch self {
        case .folder: .folder
        case .placement: .placement
        case .stack: .stack
        }
    }

    package var revision: LibraryRecordRevision {
        switch self {
        case .folder(let change): .init(value: change.revision)
        case .placement(let change): .init(value: change.revision)
        case .stack(let position): .init(value: position.membership.revision, rank: position.rank.revision)
        }
    }
}

/// Identifies one piece of library organisation (a folder, a placement, a Stack position)
/// across devices.
package struct LibraryRecordID: Codable, Hashable, Sendable {
    package let kind: LibraryRecord.Kind
    package let uuid: UUID

    package init(kind: LibraryRecord.Kind, uuid: UUID) {
        self.kind = kind
        self.uuid = uuid
    }
}
