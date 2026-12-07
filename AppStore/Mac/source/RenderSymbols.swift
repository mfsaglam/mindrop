// Renders the SF Symbols the Mac screenshots use as white PNG masks.
// swift AppStore/Mac/source/RenderSymbols.swift AppStore/Mac/source/symbols
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let names = ["checkmark", "timer", "chevron.up.chevron.down", "lock.open", "lock.fill", "xmark", "gearshape", "power", "doc.on.doc", "magnifyingglass", "chevron.right"]
for name in names {
    let config = NSImage.SymbolConfiguration(pointSize: 96, weight: .semibold)
    guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config) else {
        print("missing", name); continue
    }
    let size = symbol.size
    let scale: CGFloat = 2
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    symbol.draw(in: NSRect(origin: .zero, size: size))
    NSColor.white.set()
    NSRect(origin: .zero, size: size).fill(using: .sourceAtop)
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(name + ".png"))
    print(name, size)
}
