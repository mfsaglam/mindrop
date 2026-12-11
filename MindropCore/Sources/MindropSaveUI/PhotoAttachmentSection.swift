#if os(iOS)
import MindropDomain
import SwiftUI
import UIKit

/// The photo that will be kept with the memory, small, with a way to leave it out.
/// The share sheet and the editor show the same row.
public struct PhotoAttachmentSection: View {
    let data: Data
    let onRemove: () -> Void

    public init(data: Data, onRemove: @escaping () -> Void) {
        self.data = data
        self.onRemove = onRemove
    }

    public var body: some View {
        Section {
            HStack(spacing: 14) {
                if let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 56, height: 56)
                        .clipShape(.rect(cornerRadius: 12))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Photo", bundle: .module)
                    Text("Kept with the memory and synced, encrypted.", bundle: .module)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button(role: .destructive, action: onRemove) {
                    Label { Text("Remove Photo", bundle: .module) } icon: { Image(systemName: "xmark.circle.fill") }
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
#endif
