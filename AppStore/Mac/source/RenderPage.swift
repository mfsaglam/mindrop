// Renders an HTML page to a PNG of an exact pixel size with WebKit, the engine that draws
// SF Pro and SF Mono like the app does.
// swift RenderPage.swift <page.html> <out.png> <width> <height> [fragment]
// With RENDER_ALPHA=1 in the environment the page's transparent parts stay transparent
// (for the website's pictures); without it the PNG has no alpha channel, as App Store
// Connect requires.
import AppKit
import WebKit

let args = CommandLine.arguments
let file = URL(fileURLWithPath: args[1])
let page = args.count > 5 ? URL(string: file.absoluteString + "#" + args[5])! : file
let output = URL(fileURLWithPath: args[2])
let width = Int(args[3])!, height = Int(args[4])!
let keepsAlpha = ProcessInfo.processInfo.environment["RENDER_ALPHA"] == "1"

@MainActor
final class Renderer: NSObject, WKNavigationDelegate {
    let view = WKWebView(frame: NSRect(x: 0, y: 0, width: width, height: height))
    let window = NSWindow(contentRect: NSRect(x: -20000, y: 0, width: width, height: height),
                          styleMask: [.borderless], backing: .buffered, defer: false)

    func start() {
        if keepsAlpha { view.setValue(false, forKey: "drawsBackground") }
        window.contentView = view
        window.orderBack(nil)
        view.navigationDelegate = self
        view.loadFileURL(page, allowingReadAccessTo: file.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent())
    }

    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            // Let web fonts and masks settle.
            _ = try? await webView.evaluateJavaScript("document.fonts.ready.then(() => true)")
            try? await Task.sleep(for: .milliseconds(600))
            let config = WKSnapshotConfiguration()
            config.rect = NSRect(x: 0, y: 0, width: width, height: height)
            config.snapshotWidth = NSNumber(value: width)
            webView.takeSnapshot(with: config) { image, error in
                guard let image, let source = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                    print(error ?? "no image"); exit(1)
                }
                // RGB with no alpha channel: App Store Connect refuses screenshots with transparency.
                let alpha = keepsAlpha ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast
                let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                        bitmapInfo: alpha.rawValue)!
                context.interpolationQuality = .high
                context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
                let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
                try! rep.representation(using: .png, properties: [:])!.write(to: output)
                print("wrote", output.path, width, "x", height)
                exit(0)
            }
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let renderer = MainActor.assumeIsolated { Renderer() }
MainActor.assumeIsolated { renderer.start() }
app.run()
