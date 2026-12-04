import XCTest
@testable import Core

/// **제목 초성 찾기** (246). 기댓값은 `Tools/golden/generate.py` 의 `initialsCases` — 글자 이름으로 셈한 파이썬 쌍둥이.
final class InitialsGoldenTests: XCTestCase {

    struct Golden: Decodable {
        struct Initial: Decodable {
            let name: String
            let title: String
            let result: String
        }
        struct Query: Decodable {
            let name: String
            let raw: String
            let result: String?
        }
        struct Match: Decodable {
            let name: String
            let title: String
            let raw: String
            let result: Bool
        }
        /// 344 — 본문 초성.
        struct Body: Decodable {
            let name: String
            let body: String
            let raw: String
            let initials: String
            let lines: [Int]
        }
        struct Cases: Decodable {
            let initials: [Initial]
            let queries: [Query]
            let matches: [Match]
            let bodies: [Body]
        }
        let initialsCases: Cases
    }

    private func load() throws -> Golden.Cases {
        let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let url = here.appendingPathComponent("Golden/expected.json")
        return try JSONDecoder().decode(Golden.self, from: try Data(contentsOf: url)).initialsCases
    }

    func testInitialsMatchGolden() throws {
        let cases = try load().initials
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            XCTAssertEqual(HangulInitials.initials(of: c.title), c.result, c.name)
        }
    }

    func testQueriesMatchGolden() throws {
        let cases = try load().queries
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            XCTAssertEqual(HangulInitials.query(c.raw), c.result, c.name)
        }
    }

    /// 344 — 본문은 줄마다 · 낱말마다. 맞은 줄 번호가 미리보기 줄이 된다.
    func testBodiesMatchGolden() throws {
        let cases = try load().bodies
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let initials = HangulInitials.bodyInitials(of: c.body)
            XCTAssertEqual(initials, c.initials, "첫소리 — \(c.name)")
            let lines = HangulInitials.query(c.raw).map { HangulInitials.matchingLines(bodyInitials: initials, query: $0) } ?? []
            XCTAssertEqual(lines, c.lines, "맞는 줄 — \(c.name)")
        }
    }

    func testMatchesMatchGolden() throws {
        let cases = try load().matches
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let got = HangulInitials.query(c.raw).map { HangulInitials.matches(title: c.title, query: $0) } ?? false
            XCTAssertEqual(got, c.result, c.name)
        }
    }
}
