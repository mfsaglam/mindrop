@testable import MindropDomain
import Testing

@Suite("Return in a new memory's details")
struct TypedReturnTests {
    @Test("One line break typed anywhere is a Return, and is taken out again", arguments: [
        ("Gate B12", "Gate B12\n"),
        ("Gate B12", "Gate\n B12"),
        ("", "\n"),
        ("Gate B12", "Gate B12\r\n"),
    ])
    func typedReturn(previous: String, text: String) {
        #expect(TypedReturn.textBefore(text, previous: previous) == previous)
    }

    @Test("Typing, deleting and pasting are not a Return", arguments: [
        ("Gate B1", "Gate B12"),
        ("Gate B12", "Gate B1"),
        ("Gate B12", "Gate B12\nTerminal 2"),
        ("Gate B12\n", "Gate B12\n"),
        ("Gate B12", "Gate B12 "),
        ("Gate", "Gate\n\n"),
    ])
    func notAReturn(previous: String, text: String) {
        #expect(TypedReturn.textBefore(text, previous: previous) == nil)
    }
}
