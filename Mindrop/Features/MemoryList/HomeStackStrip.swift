#if os(iOS)
import MindropDomain
import MindropWidgetData
import SwiftUI

/// A heading over one part of the iPhone's first screen: Stack, Recently Saved, Folders.
struct HomeSectionHeader<Trailing: View>: View {
    let title: Text
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            title
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 4)
    }
}

/// The Stack on the iPhone's first screen: its first row as the Home Screen widget lays it
/// out (`StackWidgetMosaic`), drawn in lines with no background, as the widget looks on a
/// clear Home Screen. The Stack screen previews the widget at its real size; here the row
/// is only as tall as its text, so it never runs out of room at large text sizes. There
/// each memory takes a whole row, two at most.
///
/// A tap opens the memory, a long press offers Copy and Remove from Stack, as a card does.
struct HomeStackStrip: View {
    let memories: [Memory]
    let open: (Memory) -> Void
    let remove: (Memory) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var tiles: [StackWidgetMosaic.Tile] {
        let records = memories.map(StackWidgetSnapshot.Record.init(memory:))
        let row = StackWidgetMosaic(records: records, rowCount: 1).rows.first ?? []
        return dynamicTypeSize.isAccessibilitySize ? Array(row.prefix(2)) : row
    }

    var body: some View {
        let tiles = tiles
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 0) {
                    ForEach(tiles, id: \.index) { tile in
                        self.tile(tile, width: .full)
                            .overlay(alignment: .top) {
                                if tile.index != tiles.first?.index {
                                    StackWidgetGrid.divider.frame(height: 1)
                                }
                            }
                    }
                }
            } else {
                ProportionalRow(fractions: tiles.map { StackWidgetMosaic.fraction(of: $0, in: tiles) }) {
                    ForEach(tiles, id: \.index) { tile in
                        self.tile(tile, width: tile.width)
                            .overlay(alignment: .leading) {
                                if tile.index != tiles.first?.index {
                                    StackWidgetGrid.divider.frame(width: 1)
                                }
                            }
                    }
                }
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                .strokeBorder(Color(.stackWidgetAccent).opacity(0.24), lineWidth: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .clipShape(.rect(cornerRadius: CornerRadius.card, style: .continuous))
    }

    @ViewBuilder
    private func tile(_ tile: StackWidgetMosaic.Tile, width: StackWidgetMosaic.Width) -> some View {
        if memories.indices.contains(tile.index) {
            let memory = memories[tile.index]
            Menu {
                Button {
                    Clipboard.copy(memory)
                } label: {
                    Label("Copy", systemImage: "document.on.document")
                }
                Button("Remove from Stack", systemImage: "minus.circle") { remove(memory) }
            } label: {
                HomeStackTile(memory: memory, width: width)
            } primaryAction: {
                open(memory)
            }
            .buttonStyle(.plain)
            .accessibilityAction(named: Text("Copy")) { Clipboard.copy(memory) }
        }
    }
}

/// One memory in the strip: the small cobalt keyword over a value that is larger the less
/// of the row it takes, as in the widget.
private struct HomeStackTile: View {
    let memory: Memory
    let width: StackWidgetMosaic.Width

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !memory.keyword.isEmpty {
                Text(memory.keyword)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.stackWidgetAccent))
                    .lineLimit(1)
            }
            Text(memory.value)
                .font(valueFont)
                .monospacedDigit()
                .lineLimit(width == .full ? 2 : 1)
                .minimumScaleFactor(width == .full ? 0.9 : 0.6)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var valueFont: Font {
        switch width {
        case .third: .title2.bold()
        case .half: .title3.bold()
        case .full: .headline
        }
    }
}
#endif
