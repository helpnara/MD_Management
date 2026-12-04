import XCTest
@testable import Core

/// **머리글로 건너뛰기** (345). 기댓값은 `Tools/golden/generate.py` 의 `headingCases` — markdown-it 의 줄 지도와
/// 보이는 한 줄 쌍둥이로 셈했다.
final class NoteHeadingsGoldenTests: XCTestCase {

    struct Golden: Decodable {
        struct Heading: Decodable {
            let level: Int
            let title: String
            let line: Int
            let block: Int
        }
        struct Case: Decodable {
            let name: String
            let text: String
            let headings: [Heading]
        }
        let headingCases: [Case]
    }

    func testMatchesGolden() throws {
        let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let data = try Data(contentsOf: here.appendingPathComponent("Golden/expected.json"))
        let cases = try JSONDecoder().decode(Golden.self, from: data).headingCases
        XCTAssertFalse(cases.isEmpty)
        for item in cases {
            let made = NoteHeadings.headings(markdown: item.text)
            XCTAssertEqual(made.map(\.level), item.headings.map(\.level), "단계 — [\(item.name)]")
            XCTAssertEqual(made.map(\.title), item.headings.map(\.title), "이름 — [\(item.name)]")
            XCTAssertEqual(made.map(\.line), item.headings.map(\.line), "줄 — [\(item.name)]")
            XCTAssertEqual(made.map(\.block), item.headings.map(\.block), "블록 — [\(item.name)]")
        }
    }
}
