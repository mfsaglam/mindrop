import Foundation
import MindropDomain
import Testing

@Suite("Naming a link without a title")
struct LinkLabelTests {
    @Test("The site without www, and the last part of the path in words", arguments: [
        ("https://www.example.com/blog/summer-road-trip-aegean-coast", "example.com", "summer road trip aegean coast"),
        ("https://Example.com/menemen_recipe.html", "example.com", "menemen recipe"),
        ("https://example.com/a/b/", "example.com", "b"),
        ("https://example.com/caf%C3%A9-menu", "example.com", "café menu"),
        ("https://maps.apple.com/?q=Moda", "maps.apple.com", nil),
        ("https://example.com", "example.com", nil),
    ] as [(String, String, String?)])
    func label(address: String, site: String, page: String?) throws {
        let url = try #require(URL(string: address))
        let label = try #require(LinkLabel(url: url))
        #expect(label.site == site)
        #expect(label.page == page)
    }

    @Test("No host, no label")
    func noHost() throws {
        #expect(LinkLabel(url: try #require(URL(string: "mailto:me@example.com"))) == nil)
    }
}
