@testable import MindropIntents
import Testing

@Suite("New memory requests")
@MainActor
struct NewMemoryRequestTests {
    @Test("Only the Stack widget's request starts the editor in the Stack, and the next request forgets it")
    func stackFlag() {
        let request = NewMemoryRequest()

        request.request(scanning: false, addingToStack: true)
        #expect(request.isPending)
        #expect(request.addsToStack)
        #expect(!request.scans)

        request.isPending = false
        request.request(scanning: true)
        #expect(request.isPending)
        #expect(request.scans)
        #expect(!request.addsToStack)
    }
}
