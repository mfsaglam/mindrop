// Renders the SF Symbols the iPhone screenshots use as white PNG masks and writes them,
// inlined, to symbols.css (WebKit refuses masks loaded from file URLs).
// swift AppStore/iPhone/source/MakeSymbols.swift AppStore/iPhone/source/symbols.css
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let names: [(String, String)] = [
    ("lightbulb.fill", "s-bulb"), ("xmark", "s-xmark"), ("checkmark", "s-check"), ("plus", "s-plus"),
    ("document.on.document", "s-copy"), ("square.and.arrow.up", "s-share"), ("magnifyingglass", "s-search"),
    ("eye.slash.fill", "s-eye-slash"), ("chevron.up.chevron.down", "s-chevrons"), ("chevron.forward", "s-forward"),
    ("text.viewfinder", "s-scan"), ("house.fill", "s-house"), ("doc.on.clipboard", "s-paste"),
    ("film", "s-film"), ("square.stack", "s-stack"), ("mic.fill", "s-mic"), ("tag", "s-tag"),
    ("folder", "s-folder"), ("folder.badge.plus", "s-folder-plus"), ("gearshape", "s-gear"),
    ("mappin.circle.fill", "s-pin"), ("square.grid.2x2.fill", "s-grid"), ("doc.text.fill", "s-doc"), ("sidebar.left", "s-sidebar"),
]
var lines = ["/* SF Symbols as masks, inlined. Made by MakeSymbols.swift; rerun after adding a symbol. */"]
for (name, cls) in names {
    let config = NSImage.SymbolConfiguration(pointSize: 96, weight: .semibold)
    guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config) else {
        print("missing", name); continue
    }
    let size = symbol.size
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    symbol.draw(in: NSRect(origin: .zero, size: size))
    NSColor.white.set()
    NSRect(origin: .zero, size: size).fill(using: .sourceAtop)
    NSGraphicsContext.restoreGraphicsState()
    let data = rep.representation(using: .png, properties: [:])!.base64EncodedString()
    let ratio = size.width / size.height
    lines.append(".\(cls) { -webkit-mask-image: url(\"data:image/png;base64,\(data)\"); aspect-ratio: \(String(format: "%.3f", ratio)); }")
}
try lines.joined(separator: "\n").appending("\n").write(to: out, atomically: true, encoding: .utf8)
print("wrote", out.path)
