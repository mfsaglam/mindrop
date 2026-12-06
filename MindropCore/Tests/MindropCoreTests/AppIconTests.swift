import Foundation
import MindropTheme
import Testing

@Suite("App icons")
struct AppIconTests {
    @Test("Cobalt is the primary icon; every other has its own alternate name")
    func names() {
        #expect(AppIcon.cobalt.alternateIconName == nil)
        let names = AppIcon.allCases.compactMap(\.alternateIconName)
        #expect(names.count == AppIcon.allCases.count - 1)
        #expect(Set(names).count == names.count)
        #expect(AppIcon.ocean.alternateIconName == "mindrop_icon_ocean")
    }

    @Test("The icon is read back from the name the system reports", arguments: AppIcon.allCases)
    func roundTrip(icon: AppIcon) {
        #expect(AppIcon(alternateIconName: icon.alternateIconName) == icon)
    }

    @Test("An unknown name reads as the primary icon")
    func unknownName() {
        #expect(AppIcon(alternateIconName: "mindrop_icon_sunset") == .cobalt)
    }

    @Test("Every alternate icon has a package and is listed for the iOS app", arguments: AppIcon.allCases.compactMap(\.alternateIconName))
    func packaged(name: String) throws {
        let root = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let package = root.appending(path: "Mindrop/Resources/\(name).icon")
        #expect(FileManager.default.fileExists(atPath: package.appending(path: "icon.json").path))
        #expect(FileManager.default.fileExists(atPath: package.appending(path: "Assets/01-search-mark.svg").path))
        // Xcode writes the setting as a list or as one space-separated string; either way
        // it runs up to the next setting, the primary icon's name.
        let project = try String(contentsOf: root.appending(path: "Mindrop.xcodeproj/project.xcproj"), encoding: .utf8)
        let setting = try #require(project.firstRange(of: "\"ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES\""))
        let end = try #require(project.firstRange(of: "\"ASSETCATALOG_COMPILER_APPICON_NAME\""))
        let listed = project[setting.upperBound..<end.lowerBound]
            .split { !$0.isLetter && !$0.isNumber && $0 != "_" }
        #expect(listed.contains(Substring(name)))
    }
}
