import XCTest
@testable import Core

/// **개요에서 항목을 한 칸 미는 일** (148 · 150).
///
/// 세 번을 같은 자리에서 걸렸다.
/// 1. 붙을 자리를 **바로 위 줄**로 봐서 두 단계가 들어갔다 (148).
/// 2. 딸린 줄을 두고 가서 **자식이 형제가 됐다** (148).
/// 3. 딸린 줄을 **한 줄 덜** 데려갔다 (150, 사용자 · 빌드 45 —
///    *모델링은 따라오는데 시스템화는 못 따라온다*).
///
/// 셋째는 **시험이 닿지 못하는 곳**에 있었다 — 줄 차례를 글자 자리로 바꾸는 셈이
/// 편집기 쪽에 흩어져 있었다. 이제 옮기는 일 전체가 Core 에 있다(`span` · `move`).
///
/// 362 ~ 366 — 설명 줄 · 맨 바깥 항목 · 깊이가 다른 여러 줄. 기댓값은 파이썬이 표준 파서에 대어 보고 온다.
final class OutlineGoldenTests: XCTestCase {

    struct Golden: Decodable {
        struct Case: Decodable {
            let name: String
            let lines: [String]
            let at: Int
            let count: Int
            let deeper: Bool
            let subtreeEnd: Int
            let span: [Int]
            let applied: String?
            let roundTrip: String?
        }
        struct SpanCase: Decodable {
            let name: String
            let lines: [String]
            let spans: [[Int]]
        }
        struct AdoptCase: Decodable {
            let name: String
            let op: String
            let lines: [String]
            let row: Int
            let marker: String?
            let applied: String?
        }
        let outlineCases: [Case]
        let spanCases: [SpanCase]
        let adoptCases: [AdoptCase]
    }

    static func load() throws -> Golden {
        let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let url = here.appendingPathComponent("Golden/expected.json")
        return try JSONDecoder().decode(Golden.self, from: try Data(contentsOf: url))
    }

    func testMoveMatchesGolden() throws {
        for item in try Self.load().outlineCases {
            let moved = ListEditing.move(lines: item.lines, first: item.at, count: item.count, deeper: item.deeper)
            XCTAssertEqual(moved?.joined(separator: "\n"), item.applied, "[\(item.name)]")
            XCTAssertEqual(ListEditing.subtreeEnd(from: item.at, in: item.lines), item.subtreeEnd,
                           "딸린 줄의 끝 — [\(item.name)]")
        }
    }

    func testSpansMatchGolden() throws {
        let golden: Golden = try Self.load()     // 형을 적는다 — 애플 쪽 NSObject.load() 와 겹친다
        for item in golden.spanCases {
            for (index, want) in item.spans.enumerated() {
                let made = ListEditing.span(around: index, in: item.lines).map { [$0.lowerBound, $0.upperBound] } ?? []
                XCTAssertEqual(made, want, "\(index)번째 줄 — [\(item.name)]")
            }
        }
        for item in golden.outlineCases {
            let made = ListEditing.span(around: item.at, in: item.lines).map { [$0.lowerBound, $0.upperBound] } ?? []
            XCTAssertEqual(made, item.span, "[\(item.name)]")
        }
    }

    /// 엔터 · 마커 떼기 뒤에 딸린 줄이 설 칸 (367).
    func testAdoptAndReleaseMatchGolden() throws {
        let golden: Golden = try Self.load()
        for item in golden.adoptCases {
            let made: [String]?
            if item.op == "return" {
                // 새 줄의 앞머리는 엔터의 셈이 준다 — 두 셈이 같은 마커를 보는지도 함께 본다.
                guard case .insert(let inserted)? = ListEditing.returnPressed(in: item.lines[item.row]) else {
                    XCTFail("엔터가 새 항목을 안 만든다 — [\(item.name)]")
                    continue
                }
                let marker = String(inserted.dropFirst())
                XCTAssertEqual(marker, item.marker, "새 줄의 앞머리 — [\(item.name)]")
                made = ListEditing.adopt(lines: item.lines, row: item.row, marker: marker)
            } else {
                made = ListEditing.release(lines: item.lines, row: item.row)
            }
            XCTAssertEqual(made?.joined(separator: "\n"), item.applied, "[\(item.name)]")
        }
    }

    /// **밀었다 당기면 제자리다.** 사용자가 걸린 자리다 — 시스템화만 못 돌아왔다.
    func testRoundTripReturns() throws {
        for item in try Self.load().outlineCases {
            guard let applied = item.applied, let want = item.roundTrip else { continue }
            let back = ListEditing.move(lines: applied.components(separatedBy: "\n"),
                                        first: item.at, count: 1, deeper: !item.deeper)
            XCTAssertEqual(back?.joined(separator: "\n"), want, "[\(item.name)]")
            XCTAssertEqual(back.map { ListEditing.depths(in: $0) }, ListEditing.depths(in: item.lines),
                           "도로 당겼더니 제자리가 아니다 — [\(item.name)]")
        }
    }

    /// 줄 차례 → 글자 자리(UTF-16). 덩이를 이어 붙인 글에서 그 줄이 정말 거기서 시작한다 (150).
    func testOffsetsPointAtLines() throws {
        for item in try Self.load().outlineCases {
            let units = Array(item.lines.joined(separator: "\n").utf16)
            for (index, line) in item.lines.enumerated() {
                let at = ListEditing.offset(ofLine: index, in: item.lines)
                let end = at + line.utf16.count
                guard end <= units.count else { XCTFail("글 밖 — [\(item.name)]"); continue }
                XCTAssertEqual(String(decoding: units[at..<end], as: UTF16.self), line, "[\(item.name)]")
            }
        }
    }
}
