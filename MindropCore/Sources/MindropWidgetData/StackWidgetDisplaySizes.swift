import Foundation

/// The Stack widget's real sizes on this device, in points, as WidgetKit gives them to the
/// widget extension (`context.displaySize`). Home Screen widget sizes differ from iPhone to
/// iPhone and Apple publishes no table for the newer ones, so the widget records each size
/// it is drawn at, the widget gallery's previews included, and Mindrop draws the Stack's
/// preview at exactly that size. A size not drawn yet is estimated.
public struct StackWidgetDisplaySizes: Codable, Equatable, Sendable {
    public struct Size: Codable, Equatable, Sendable {
        public let width: Double
        public let height: Double

        public init(width: Double, height: Double) {
            self.width = width
            self.height = height
        }
    }

    private var sizes: [StackWidgetSize: Size]

    public init(_ sizes: [StackWidgetSize: Size] = [:]) {
        self.sizes = sizes
    }

    public static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.mfsaglam.Mindrop.widget")
            .map { $0.appending(path: "widget-sizes.json") }
    }

    public static func read(from url: URL?) -> Self {
        guard let url, let data = try? Data(contentsOf: url),
              let sizes = try? JSONDecoder().decode(Self.self, from: data)
        else { return Self() }
        return sizes
    }

    public func write(to url: URL?) throws {
        guard let url else { return }
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }

    public func recorded(_ size: StackWidgetSize) -> Size? {
        sizes[size]
    }

    /// These sizes with `size` measured at `width` × `height`. An empty measure, which
    /// WidgetKit gives before it knows, changes nothing.
    public func recording(_ size: StackWidgetSize, width: Double, height: Double) -> Self {
        guard width > 0, height > 0 else { return self }
        var copy = self
        copy.sizes[size] = Size(width: width, height: height)
        return copy
    }

    // MARK: - The preview's frame

    /// A medium or large widget's width on a 6.3-inch iPhone, the estimate's widest column.
    static let estimatedColumn = 364.0
    /// Between two small widgets, and between the two columns of an extra-large one.
    static let gap = 24.0
    /// How much taller a large widget is than two small ones stacked.
    static let largeExtra = 42.0

    /// The frame the Stack's preview takes for `size` when `available` points are offered:
    /// the recorded size, shrunk to fit if the room is narrower (an iPad's split view), or an
    /// estimate drawn from the width of any size already recorded.
    public func frame(for size: StackWidgetSize, available: Double) -> Size {
        let exact = sizes[size] ?? estimate(size, available: available)
        guard exact.width > available, available > 0 else { return exact }
        let scale = available / exact.width
        return Size(width: available, height: exact.height * scale)
    }

    private func estimate(_ size: StackWidgetSize, available: Double) -> Size {
        let columns = Double(size.columnCount)
        let room = (available - Self.gap * (columns - 1)) / columns
        let known = knownColumn ?? Self.estimatedColumn
        let column = min(room, known)
        let side = (column - Self.gap) / 2
        // Large and extra large share a height, which an iPad keeps square.
        let tall = knownTall.map { $0 * column / known } ?? side * 2 + Self.largeExtra
        switch size {
        case .small: return Size(width: side, height: side)
        case .medium: return Size(width: column, height: side)
        case .large: return Size(width: column, height: tall)
        case .extraLarge: return Size(width: column * 2 + Self.gap, height: tall)
        }
    }

    /// A medium or large widget's width, from whichever size is recorded.
    private var knownColumn: Double? {
        if let size = sizes[.large] ?? sizes[.medium] { return size.width }
        if let size = sizes[.extraLarge] { return (size.width - Self.gap) / 2 }
        if let size = sizes[.small] { return size.width * 2 + Self.gap }
        return nil
    }

    /// A large or extra-large widget's height, from whichever of the two is recorded.
    private var knownTall: Double? {
        (sizes[.large] ?? sizes[.extraLarge])?.height
    }
}
