import XCTest
@testable import Core

/// 뷰어 HTML (ADR-0004).
///
/// **HTML 문자열을 통째로 견주지 않는다.** 두 구현(`swift-markdown` 과
/// `markdown-it-py`)의 줄바꿈 · 속성 순서 같은 껍데기 차이가 진짜 차이를 덮는다.
/// 파이썬이 따로 센 **구조**(제목 단계 · 목록 · 표 · 이미지 주소)와 견준다.
final class MarkdownHTMLTests: XCTestCase {

    // MARK: - 파이썬 대조

    func testStructureMatchesPython() throws {
        for item in try GoldenTests.loadGolden().cases {
            let rendered = MarkdownHTML.render(
                markdown: item.source,
                notePath: item.notePath,
                existing: Set(item.existing))
            let html = rendered.bodyHTML
            let expected = item.html

            for level in 1...6 {
                XCTAssertEqual(
                    countTag("h\(level)", in: html),
                    expected.headings.filter { $0 == level }.count,
                    "[\(item.name)] h\(level) 개수")
            }
            XCTAssertEqual(countTag("li", in: html), expected.listItems,
                           "[\(item.name)] 목록 항목 개수")
            XCTAssertEqual(countTag("table", in: html), expected.tables,
                           "[\(item.name)] 표 개수")
            XCTAssertEqual(countTag("pre", in: html), expected.codeBlocks,
                           "[\(item.name)] 코드 블록 개수")
            XCTAssertEqual(count(of: "type=\"checkbox\"", in: html),
                           expected.checkboxes.checked + expected.checkboxes.unchecked,
                           "[\(item.name)] 체크박스 개수")
            XCTAssertEqual(count(of: " checked=", in: html), expected.checkboxes.checked,
                           "[\(item.name)] 켜진 체크박스 개수")
        }
    }

    func testImageSourcesMatchPython() throws {
        for item in try GoldenTests.loadGolden().cases {
            let rendered = MarkdownHTML.render(
                markdown: item.source,
                notePath: item.notePath,
                existing: Set(item.existing))
            XCTAssertEqual(imageSources(in: rendered.bodyHTML), item.html.imageSrcs,
                           "[\(item.name)] 이미지 주소")
        }
    }

    /// **사진이 아닌 `![](…)` 는 파일 카드** (295) — PDF 는 첫 쪽 그림(`yb://thumb/`)이 붙고, 누르면 `yb://note/` 링크다.
    func testFileCardsMatchPython() throws {
        for item in try GoldenTests.loadGolden().cases {
            let rendered = MarkdownHTML.render(
                markdown: item.source,
                notePath: item.notePath,
                existing: Set(item.existing))
            XCTAssertEqual(fileCards(in: rendered.bodyHTML), item.html.fileCards, "[\(item.name)] 파일 카드")
        }
    }

    func testMissingAttachmentsMatchPython() throws {
        for item in try GoldenTests.loadGolden().cases {
            let rendered = MarkdownHTML.render(
                markdown: item.source,
                notePath: item.notePath,
                existing: Set(item.existing))
            // 인코딩 차이를 걷어내고 견준다 (GoldenTests 의 같은 이유).
            let decoded = rendered.missingAttachments.map {
                Paths.normalized($0.removingPercentEncoding ?? $0)
            }
            XCTAssertEqual(decoded, item.html.missingDecoded, "[\(item.name)] 없는 첨부")
        }
    }

    // MARK: - 안전 (설계서 ADR-0004 "안전")

    func testRawHTMLIsShownAsTextNotExecuted() {
        let rendered = render("<script>alert(1)</script>\n\n<b>굵게?</b>")
        XCTAssertFalse(rendered.bodyHTML.contains("<script>"),
            "남이 쓴 노트의 스크립트가 그대로 들어가면 안 된다")
        XCTAssertTrue(rendered.bodyHTML.contains("&lt;script&gt;"))
        XCTAssertFalse(rendered.bodyHTML.contains("<b>굵게?</b>"))
    }

    func testCodeBlockShowsHTMLLiterally() {
        // 개발자가 쓰는 가장 흔한 코드 블록이다. 이스케이프가 없으면 코드가
        // 코드로 안 보이고 **진짜 굵은 글씨**가 된다.
        let rendered = render("```html\n<b>x</b>\n```")
        XCTAssertTrue(rendered.bodyHTML.contains("&lt;b&gt;x&lt;/b&gt;"))
        XCTAssertTrue(rendered.bodyHTML.contains("<code class=\"language-html\">"))
    }

    func testInlineCodeAndTextAreEscaped() {
        XCTAssertTrue(render("`a < b`").bodyHTML.contains("<code>a &lt; b</code>"))
        XCTAssertTrue(render("5 < 6 & 7").bodyHTML.contains("5 &lt; 6 &amp; 7"))
    }

    func testQuotesStayStraight() {
        // 파일이 원본이다 — 화면에서 따옴표 모양을 바꾸지 않는다 (ADR-0001).
        let html = render("그가 \"안녕\" 이라고 했다").bodyHTML
        XCTAssertTrue(html.contains("&quot;안녕&quot;"))
        XCTAssertFalse(html.contains("\u{201C}"), "둥근 따옴표로 바뀌면 안 된다")
    }

    // MARK: - 주소

    func testAssetURLEncodesKoreanAndSpaces() {
        XCTAssertEqual(MarkdownHTML.assetURL("assets/내 사진.jpg"),
                       "yb://note/assets/%EB%82%B4%20%EC%82%AC%EC%A7%84.jpg")
    }

    func testAssetURLRemovesQuotes() {
        // `HTMLFormatter` 가 src 를 이스케이프 없이 넣는다. 따옴표가 살아 있으면
        // 속성이 깨진다 — 인코딩이 그것을 막는 유일한 장치다.
        XCTAssertFalse(MarkdownHTML.assetURL("a\"b.png").contains("\""))
    }

    func testRelativePathRoundTrip() {
        let original = "아이디어/assets/내 사진.jpg"
        let url = MarkdownHTML.assetURL(original)
        let path = String(url.dropFirst("yb://note/".count))
        XCTAssertEqual(MarkdownHTML.relativePath(fromURLPath: "/" + path), original)
    }

    func testExternalImageBecomesMissingBox() {
        // 네트워크를 안 쓰는 앱이라 CSP 가 막는다. 조용히 안 뜨는 것보다
        // 왜 안 뜨는지 보이는 편이 낫다.
        let rendered = render("![](https://example.com/a.png)")
        XCTAssertTrue(rendered.bodyHTML.contains("yb-missing"))
        XCTAssertEqual(rendered.missingAttachments, ["https://example.com/a.png"])
    }

    func testExternalLinkIsLeftAlone() {
        let html = render("[사이트](https://example.com)").bodyHTML
        XCTAssertTrue(html.contains("href=\"https://example.com\""))
    }

    // MARK: - 페이지

    func testPageHasCSPAndNoScript() {
        let page = MarkdownHTML.page(bodyHTML: "<p>가</p>", css: ":root{--yb-ink:#000}")
        XCTAssertTrue(page.contains("Content-Security-Policy"))
        XCTAssertTrue(page.contains("default-src 'none'"))
        XCTAssertTrue(page.contains("--yb-ink:#000"))
        XCTAssertTrue(page.contains("font: -apple-system-body"),
            "글꼴을 px 로 적으면 Dynamic Type 이 죽는다")
        XCTAssertFalse(page.contains("<script"))
    }

    // MARK: - 속

    private func render(_ markdown: String, existing: Set<String> = []) -> RenderedNote {
        MarkdownHTML.render(markdown: markdown, notePath: "노트.md", existing: existing)
    }

    func testReferencedPathsListsFolderTargetsOnly() {
        let paths = MarkdownHTML.referencedPaths(
            markdown: "![](assets/a.png) [밖](https://x.com) [위](../b.md) ![또](assets/a.png)",
            notePath: "노트.md")
        XCTAssertEqual(paths, ["assets/a.png"],
            "외부 URL 과 폴더 밖은 빼고, 같은 것은 한 번만")
    }

    /// **코드 상자 · 표 칸의 긴 줄은 화면 폭에서 접는다** (170, 사용자 — 좌우 스크롤과 상하 스크롤을
    /// 같이 해야 해서 불편하다). 규칙이 빠지면 다시 옆으로 흐른다.
    func testLongLinesWrapInsteadOfScrollingSideways() {
        let css = MarkdownHTML.baseCSS
        XCTAssertTrue(css.contains("white-space: pre-wrap"), "코드 상자가 접히지 않는다")
        XCTAssertTrue(css.contains("overflow-wrap: anywhere"), "긴 낱말이 접히지 않는다")
    }

    /// **글줄 최대 폭은 한 값** (348) — 읽기 화면의 `max-width` 가 쓰기 화면이 여백을 재는 `maxLineEm` 과 같아야 한다.
    /// 예전에는 읽기만 폭에서 멈춰 아이패드에서 쓰기 ↔ 읽기를 오갈 때 글줄이 넓어졌다 좁아졌다 했다.
    func testReadingWidthUsesSharedMeasure() {
        XCTAssertTrue(MarkdownHTML.baseCSS.contains("max-width: \(MarkdownHTML.maxLineEm)em;"), "읽기 화면의 글줄 폭이 공용 값과 다르다")
    }

    /// 여는 태그 수 — 속성이 붙어도 센다. 읽기 HTML 의 블록에는 줄 범위가 붙는다 (176).
    private func countTag(_ name: String, in html: String) -> Int {
        count(of: "<\(name)>", in: html) + count(of: "<\(name) ", in: html)
    }

    private func count(of needle: String, in haystack: String) -> Int {
        guard !needle.isEmpty else { return 0 }
        var total = 0
        var index = haystack.startIndex
        while let found = haystack.range(of: needle, range: index..<haystack.endIndex) {
            total += 1
            index = found.upperBound
        }
        return total
    }

    /// `<img ... src="..." ...>` 의 주소를 나온 순서대로. 파일 카드의 첫 쪽 그림(`yb-file-thumb`)은 사진이 아니라 뺀다 (295).
    private func imageSources(in html: String) -> [String] {
        var sources: [String] = []
        var index = html.startIndex
        while let img = html.range(of: "<img", range: index..<html.endIndex) {
            guard let close = html.range(of: ">", range: img.upperBound..<html.endIndex) else { break }
            let tag = html[img.upperBound..<close.lowerBound]
            if !tag.contains("yb-file-thumb"),
               let src = tag.range(of: "src=\""),
               let end = tag.range(of: "\"", range: src.upperBound..<tag.endIndex) {
                sources.append(String(tag[src.upperBound..<end.lowerBound]))
            }
            index = close.upperBound
        }
        return sources
    }

    /// `<a class="yb-file…" href="yb://note/…">…</a>` 하나마다 경로(퍼센트를 푼 것)와 첫 쪽 그림이 있나.
    private func fileCards(in html: String) -> [GoldenTests.Golden.HTMLFacts.FileCard] {
        var out: [GoldenTests.Golden.HTMLFacts.FileCard] = []
        var index = html.startIndex
        while let open = html.range(of: "<a class=\"yb-file", range: index..<html.endIndex) {
            guard let close = html.range(of: "</a>", range: open.upperBound..<html.endIndex) else { break }
            let card = html[open.lowerBound..<close.upperBound]
            if let href = card.range(of: "href=\"yb://note/"),
               let end = card.range(of: "\"", range: href.upperBound..<card.endIndex) {
                let path = MarkdownHTML.relativePath(fromURLPath: "/" + card[href.upperBound..<end.lowerBound])
                out.append(.init(path: path, thumb: card.contains("yb://thumb/")))
            }
            index = close.upperBound
        }
        return out
    }
}
