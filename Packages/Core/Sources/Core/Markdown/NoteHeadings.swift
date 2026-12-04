import Foundation

/// 노트 안의 머리글 하나 (345).
public struct NoteHeading: Equatable, Sendable, Identifiable {
    /// 1 ~ 6.
    public let level: Int
    /// 보이는 이름 — 마크다운 표시를 뗀 한 줄 (`PreviewLine.plain`).
    public let title: String
    /// 원문 줄 번호, 0 부터 · **머리말 줄도 센다** — 편집기 자리 (`LineMap`).
    public let line: Int
    /// 읽기 화면의 블록 순번 — 웹뷰의 `[data-line]` 차례와 같다 (`LineMap.blocks`).
    public let block: Int

    public var id: Int { line }

    public init(level: Int, title: String, line: Int, block: Int) {
        self.level = level
        self.title = title
        self.line = line
        self.block = block
    }
}

/// **머리글로 건너뛰기** (345, 2026-12-04 사용자 — 1.1.33 에 더할 기능으로 골랐다).
///
/// 목록은 **줄 지도(`LineMap.blocks`)의 `h1`~`h6` 블록 그대로**다 — 읽기 ↔ 쓰기 자리 잇기(176)가 이미 재는 값이라
/// 따로 머리글을 찾지 않는다 (CLAUDE.md §1 — 같은 것을 재는 곳이 둘이면 갈린다). 그래서 코드 상자 안의 `#` · `#태그` 는
/// 머리글이 아니고 밑줄 머리글(`===` · `---`)은 머리글이다 — 읽기 화면(cmark-gfm)이 읽는 그대로.
/// 줄 번호로 편집기에서, 블록 순번으로 읽기 화면에서 그 자리로 간다.
///
/// 파이썬 쌍둥이: `Tools/golden/generate.py` 의 `headings` (`headingCases`).
public enum NoteHeadings {

    public static func headings(markdown: String) -> [NoteHeading] {
        let lines = String(String.UnicodeScalarView(markdown.unicodeScalars.filter { $0 != "\r" }))
            .components(separatedBy: "\n")
        var out: [NoteHeading] = []
        for (index, block) in LineMap.blocks(markdown: markdown).enumerated() {
            let tag = Array(block.tag)
            guard tag.count == 2, tag[0] == "h", let level = tag[1].wholeNumberValue,
                  lines.indices.contains(block.line) else { continue }
            out.append(NoteHeading(level: level, title: PreviewLine.plain(lines[block.line]),
                                   line: block.line, block: index))
        }
        return out
    }
}
