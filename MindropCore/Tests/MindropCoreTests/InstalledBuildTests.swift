import Foundation
@testable import MindropWidgetData
import Testing

@Suite("Installed build")
struct InstalledBuildTests {
    private func makeDefaults() -> UserDefaults {
        let name = "InstalledBuildTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test("The first launch of a build reports a change, later launches of it don't")
    func reportsEachBuildOnce() {
        let defaults = makeDefaults()
        #expect(InstalledBuild.recordLaunch(of: "3", in: defaults))
        #expect(!InstalledBuild.recordLaunch(of: "3", in: defaults))
        #expect(InstalledBuild.recordLaunch(of: "4", in: defaults))
        #expect(!InstalledBuild.recordLaunch(of: "4", in: defaults))
    }

    @Test("Going back to an earlier build is a change too")
    func reportsDowngrade() {
        let defaults = makeDefaults()
        _ = InstalledBuild.recordLaunch(of: "4", in: defaults)
        #expect(InstalledBuild.recordLaunch(of: "3", in: defaults))
    }
}
