import Foundation

/// **고른 글에 표시를 걸고 푼다** (T13 1차, 2026-09-18 사용자 — 워드의 도구 띠처럼).
///
/// 여기 있는 것은 **마크다운 표준 안쪽**이 바탕이다 — 굵게 · 기울임 · 취소선 · 인용 · 표.
/// 글자색 · 밑줄은 마크다운에 없어서 넣지 않았다 (로드맵 T13 검토) — **파일에 이 앱만 아는 글자를
/// 심게 되면** ADR-0001(파일이 원본이다)을 어긴다.
///
/// **형광펜 `==글==` 만은 넣었다** (343, 2026-12-04 사용자). 표준은 아니지만 **이 앱만 아는 글자도 아니다** —
/// 옵시디언을 비롯한 여러 마크다운 앱이 같은 꼴로 읽는다. 못 읽는 앱(깃허브 등)에서는 `==` 가 글자로 보일 뿐
/// 글은 그대로 남는다. 규칙은 취소선 `~~` 과 같다 (둘 · 왼쪽 · 오른쪽 기댐) — 정답표는 그 규칙으로 심판한다.
///
/// 순수 함수다. 오프셋은 **UTF-16** (`NSTextStorage` 단위 — `ListEditing` 과 같다).
public enum Formatting {

    /// 고른 글을 **양옆에서 감싸는** 표시.
    public enum Wrap: String, Sendable, Equatable, CaseIterable {
        case bold = "**"
        case italic = "*"
        case strikethrough = "~~"
        /// 줄 안의 코드 (166). 역따옴표 하나씩 — 아이폰 자판에서 세 번 파고 들어가야
        /// 나오는 글자라 단추를 두었다 (2026-09-25 사용자 — *입력하는게 너무 불편해*).
        case code = "`"
        /// 형광펜 (343). 둘씩 — 취소선 `~~` 과 같은 꼴.
        case highlight = "=="

        /// 한쪽에 몇 개를 두나.
        var width: Int { (self == .italic || self == .code) ? 1 : 2 }
    }

    /// 무엇을 어디로 바꾸고, 바꾼 뒤 어디를 고르고 있을 것인가.
    ///
    /// 편집기는 이 하나만 보고 `UITextView.replace(_:withText:)` 를 부른다 —
    /// **되돌리기(`⌘Z`)가 한 번에 되도록** 한 번의 바꾸기로 끝낸다.
    public struct Edit: Equatable, Sendable {
        /// 바꿀 구간 (UTF-16).
        public let start: Int
        public let length: Int
        /// 그 자리에 넣을 글.
        public let text: String
        /// 바꾼 뒤 선택 시작 · 길이. 길이가 0 이면 커서만 놓는다.
        public let selectionStart: Int
        public let selectionLength: Int

        public init(start: Int, length: Int, text: String,
                    selectionStart: Int, selectionLength: Int) {
            self.start = start
            self.length = length
            self.text = text
            self.selectionStart = selectionStart
            self.selectionLength = selectionLength
        }
    }

    // MARK: - 굵게 · 기울임 · 취소선 · 형광펜

    /// **걸려 있으면 풀고, 없으면 건다.**
    ///
    /// **표시의 개수를 센다.** 고른 글 양옆에 같은 글자가 몇 개 이어져 있는지 보고 정한다 —
    /// 별 하나는 기울임, 둘은 굵게, 셋은 둘 다다(`***글***`). 그래서
    ///
    /// - 굵게는 **둘 이상**이면 걸려 있는 것 → 양쪽에서 **둘씩** 뺀다.
    /// - 기울임은 개수가 **홀수**면 걸려 있는 것 → 양쪽에서 **하나씩** 뺀다.
    /// - 없으면 그만큼 **더한다.**
    ///
    /// 이렇게 세면 `***글***` 에서 기울임만 풀어 `**글**` 이 되고, 다시 걸면 제자리로
    /// 돌아온다. **처음에는 껍질을 벗기는 식으로 짰다가 여기서 되돌아오지 않았다** —
    /// 파이썬 대조의 되돌아오기 시험이 잡았다.
    ///
    /// 고른 글이 **표시를 물고 있어도** 된다 (`**글**` 을 통째로 골랐을 때). 그 표시는
    /// 바깥 개수에 함께 센다.
    public static func toggle(_ wrap: Wrap, in text: String, start: Int, length: Int) -> Edit {
        let units = Array(text.utf16)
        let need = wrap.width
        let current = state(wrap, units, start: start, length: length)
        // **355 — 커서를 감싼 표시를 걷는다.** 코드는 뭉치째, 나머지는 `need` 개씩. 고른 자리는 그대로(왼쪽에서 뺀 만큼 당긴다).
        if let around = current.enclosing {
            let cutLeft = wrap == .code ? around.leftCount : need
            let cutRight = wrap == .code ? around.rightCount : need
            let middle = string(units, around.leftStart + around.leftCount, around.rightStart)
            let one = String(wrap.rawValue.prefix(1))
            let piece = String(repeating: one, count: around.leftCount - cutLeft) + middle
                + String(repeating: one, count: around.rightCount - cutRight)
            // 커서만 있으면 그 자리 그대로. 글을 골랐으면 **풀린 글 전체**를 고른다 — 무엇이 풀렸는지 보이고, 다시 누르면 제자리로 돌아온다.
            let span = around.rightStart + around.rightCount - around.leftStart
            if length == 0 {
                return Edit(start: around.leftStart, length: span, text: piece,
                            selectionStart: start - cutLeft, selectionLength: 0)
            }
            return Edit(start: around.leftStart, length: span, text: piece,
                        selectionStart: around.leftStart + around.leftCount - cutLeft,
                        selectionLength: (middle as NSString).length)
        }
        let scan = current.scan
        let (from, to, left, right, isOn) = (scan.from, scan.to, scan.left, scan.right, scan.isOn)

        let newLeft = max(0, isOn ? left - need : left + need)
        let newRight = max(0, isOn ? right - need : right + need)

        let inner = string(units, from, to)
        let one = String(wrap.rawValue.prefix(1))
        let piece = String(repeating: one, count: newLeft) + inner
            + String(repeating: one, count: newRight)
        let editStart = from - left
        let editLength = (to + right) - editStart
        return Edit(start: editStart, length: editLength, text: piece,
                    selectionStart: editStart + newLeft,
                    selectionLength: (inner as NSString).length)
    }

    /// **지금 무엇이 걸려 있나** (128, 사용자 — *선택이 되었는지 안 되었는지가 안 보인다*).
    ///
    /// 워드의 도구 띠처럼 **누르면 눌린 채로 보이게** 하려면 화면이 이것을 알아야 한다.
    /// 판정은 `toggle` 과 **같은 훑기**를 쓴다 — 두 길이 갈리면 *눌린 것처럼 보이는데
    /// 눌러도 안 풀리는* 자리가 생긴다.
    public struct Active: Equatable, Sendable {
        public var bold = false
        public var italic = false
        public var strikethrough = false
        public var quote = false
        /// 줄 안의 코드만 본다 — 울타리 안인지는 문단 하나로는 모른다 (166).
        public var code = false
        /// 형광펜 (343).
        public var highlight = false

        public init(bold: Bool = false, italic: Bool = false,
                    strikethrough: Bool = false, quote: Bool = false, code: Bool = false,
                    highlight: Bool = false) {
            self.bold = bold
            self.italic = italic
            self.strikethrough = strikethrough
            self.quote = quote
            self.code = code
            self.highlight = highlight
        }
    }

    public static func active(in text: String, start: Int, length: Int) -> Active {
        let units = Array(text.utf16)
        var active = Active()
        for wrap in Wrap.allCases {
            let isOn = state(wrap, units, start: start, length: length).isOn
            switch wrap {
            case .bold: active.bold = isOn
            case .italic: active.italic = isOn
            case .strikethrough: active.strikethrough = isOn
            case .code: active.code = isOn
            case .highlight: active.highlight = isOn
            }
        }
        // 인용은 줄 이야기다 — **커서가 선 줄**이 `>` 로 시작하나.
        let block = lineRange(units, start: start, length: length)
        let first = string(units, block.start, block.end).components(separatedBy: "\n").first ?? ""
        active.quote = first.drop(while: { $0 == " " || $0 == "\t" }).hasPrefix(">")
        return active
    }

    /// 커서를 감싼 표시 뭉치 둘 (355) — 왼쪽 뭉치 시작 · 개수, 오른쪽 뭉치 시작 · 개수.
    struct Enclosing {
        let leftStart: Int
        let leftCount: Int
        let rightStart: Int
        let rightCount: Int
    }

    /// **판정과 누르기가 함께 쓰는 하나** (128 · 355). 양옆에 붙은 표시로 먼저 보고, 그것으로 걸린 것이 아니고
    /// 한쪽이라도 붙은 표시가 없으면 **같은 줄에서 커서를 감싸는 표시**를 본다 — 커서가 `**굵은 글**` 한가운데여도 걸린 것이다.
    /// 예전에는 양옆만 봐서 단추가 꺼진 채였고, 누르면 풀리는 대신 그 자리에 `****` 를 넣었다 (2026-12-12 사용자).
    /// 파이썬 `wrap_state` 가 기댓값.
    /// `state` 의 답. 튜플 대신 이름 있는 구조체 — Xcode 의 컴파일러가 겹 튜플 삼항식을 못 풀고 멈췄다 (빌드 170 · 리눅스는 통과).
    struct WrapState {
        let scan: (from: Int, to: Int, left: Int, right: Int, isOn: Bool)
        let enclosing: Enclosing?
        let isOn: Bool
    }

    private static func state(_ wrap: Wrap, _ units: [UInt16], start: Int, length: Int) -> WrapState {
        let scan = scan(wrap, units, start: start, length: length)
        guard !scan.isOn, scan.left == 0 || scan.right == 0,
              let around = enclosing(wrap, units, from: scan.from, to: scan.to) else {
            return WrapState(scan: scan, enclosing: nil, isOn: scan.isOn)
        }
        let both = min(around.leftCount, around.rightCount)
        let on: Bool
        switch wrap {
        case .code: on = around.leftCount == around.rightCount
        case .italic: on = both % 2 == 1
        default: on = both >= wrap.width
        }
        if on {
            return WrapState(scan: scan, enclosing: around, isOn: true)
        }
        return WrapState(scan: scan, enclosing: nil, isOn: false)
    }

    /// **355 — 커서를 감싸는 표시.** 그 줄의 표시 뭉치를 **첫머리부터 짝지어 나가서**, 커서(고른 글)를 품은 가장 안쪽 짝을 찾는다.
    /// 가장 가까운 표시만 보면 `` `a` 와 `b` `` 의 `와` · `**가**와**나**` 의 `와` 처럼 **이미 앞과 짝지어 닫힌 표시**를 여는 표시로
    /// 잘못 읽었다 (빌드 170 검토). 코드(`` ` ``)는 길이가 같은 뭉치끼리 왼쪽부터 짝짓는다(그 사이는 글자). 나머지는 읽기 화면과
    /// 같은 CommonMark 여닫기(`Emphasis`) — 닫을 수 있는 뭉치는 가장 최근의 여는 뭉치와 짝짓고, 아니면 열 수 있을 때 쌓는다.
    /// 파이썬 `enclosing_wrap` 이 기댓값.
    private static func enclosing(_ wrap: Wrap, _ units: [UInt16], from: Int, to: Int) -> Enclosing? {
        let mark = Array(wrap.rawValue.utf16)[0]
        let newline: UInt16 = 0x0A
        var lineStart = from
        while lineStart > 0, units[lineStart - 1] != newline { lineStart -= 1 }
        var lineEnd = to
        while lineEnd < units.count, units[lineEnd] != newline { lineEnd += 1 }

        var runs: [(start: Int, count: Int)] = []
        var k = lineStart
        while k < lineEnd {
            guard units[k] == mark else { k += 1; continue }
            let runStart = k
            while k < lineEnd, units[k] == mark { k += 1 }
            runs.append((runStart, k - runStart))
        }

        var pairs: [Enclosing] = []
        if wrap == .code {
            var used = 0
            while used < runs.count {
                let count = runs[used].count
                guard let partner = ((used + 1)..<runs.count).first(where: { runs[$0].count == count }) else {
                    used += 1
                    continue
                }
                pairs.append(Enclosing(leftStart: runs[used].start, leftCount: count,
                                       rightStart: runs[partner].start, rightCount: runs[partner].count))
                used = partner + 1
            }
        } else {
            let delimiter = Character(wrap.rawValue.unicodeScalars.first!)
            var stack: [(start: Int, count: Int)] = []
            for run in runs {
                let before = scalar(before: run.start, in: units)
                let after = scalar(at: run.start + run.count, in: units)
                if Emphasis.canClose(delimiter, before: before, after: after), let opener = stack.popLast() {
                    pairs.append(Enclosing(leftStart: opener.start, leftCount: opener.count,
                                           rightStart: run.start, rightCount: run.count))
                } else if Emphasis.canOpen(delimiter, before: before, after: after) {
                    stack.append(run)
                }
            }
        }

        var best: Enclosing?
        for pair in pairs where pair.leftStart + pair.leftCount <= from && pair.rightStart >= to {
            if best == nil || pair.leftStart > best!.leftStart { best = pair }
        }
        return best
    }

    /// `index` 바로 앞 글자 (대리쌍은 하나로). 없으면 `nil` — `Emphasis` 는 그것을 빈칸으로 본다.
    private static func scalar(before index: Int, in units: [UInt16]) -> Unicode.Scalar? {
        guard index > 0, index <= units.count else { return nil }
        let low = units[index - 1]
        if (0xDC00...0xDFFF).contains(low), index >= 2, (0xD800...0xDBFF).contains(units[index - 2]) {
            return pair(units[index - 2], low)
        }
        return Unicode.Scalar(UInt32(low)) ?? Unicode.Scalar(0xFFFD)
    }

    /// `index` 자리 글자 (대리쌍은 하나로). 없으면 `nil`.
    private static func scalar(at index: Int, in units: [UInt16]) -> Unicode.Scalar? {
        guard index >= 0, index < units.count else { return nil }
        let high = units[index]
        if (0xD800...0xDBFF).contains(high), index + 1 < units.count, (0xDC00...0xDFFF).contains(units[index + 1]) {
            return pair(high, units[index + 1])
        }
        return Unicode.Scalar(UInt32(high)) ?? Unicode.Scalar(0xFFFD)
    }

    private static func pair(_ high: UInt16, _ low: UInt16) -> Unicode.Scalar? {
        Unicode.Scalar(0x10000 + ((UInt32(high) - 0xD800) << 10) + (UInt32(low) - 0xDC00))
    }

    /// 고른 글의 양옆을 훑어 **표시가 몇 개나 이어져 있나**를 센다. `toggle` 과 `active` 가
    /// 이 하나를 같이 쓴다.
    private static func scan(_ wrap: Wrap, _ units: [UInt16],
                             start: Int,
                             length: Int) -> (from: Int, to: Int, left: Int, right: Int, isOn: Bool) {
        let mark = Array(wrap.rawValue.utf16)[0]
        let need = wrap.width
        var from = clamp(start, 0, units.count)
        var to = clamp(start + length, from, units.count)

        // 고른 글이 표시를 물고 있으면 안쪽으로 물러난다 — 바깥 개수에 함께 센다.
        while from < to, units[from] == mark { from += 1 }
        while to > from, units[to - 1] == mark { to -= 1 }
        // 걸 때는 가장자리 빈칸에서도 물러난다. `** 글**` 은 **마크다운이 아예 안 먹는다**
        // (강조는 빈칸에 붙지 못한다). 낱말을 두 번 눌러 고르면 뒤 빈칸이 흔히 딸려 온다.
        while from < to, isBlank(units[from]) { from += 1 }
        while to > from, isBlank(units[to - 1]) { to -= 1 }

        var left = 0
        while from - left - 1 >= 0, units[from - left - 1] == mark { left += 1 }
        var right = 0
        while to + right < units.count, units[to + right] == mark { right += 1 }

        let both = min(left, right)
        let isOn = wrap == .italic ? (both % 2 == 1) : (both >= need)
        return (from, to, left, right, isOn)
    }

    // MARK: - 코드 (166)

    /// **코드 단추 하나로 셋을 한다.** 고른 것이 한 줄 안이면 역따옴표로 감싸고, 여러 줄이면
    /// 울타리(```` ``` ````)로 감싸고, **빈 줄에 커서만 있으면** 울타리를 만들어 그 안에 커서를
    /// 둔다 — 아이폰에서 역따옴표 셋을 연달아 치는 것이 이 단추를 만든 까닭이다.
    ///
    /// 감싸는 쪽은 `toggle(.code…)` 과 같은 훑기라 걸었다 풀면 제자리로 돌아온다.
    /// 울타리도 **첫 줄과 끝 줄이 울타리면 푼다.**
    public static func toggleCode(in text: String, start: Int, length: Int) -> Edit {
        let units = Array(text.utf16)
        let newline = Array("\n".utf16)[0]
        let from = clamp(start, 0, units.count)
        let to = clamp(start + length, from, units.count)
        let spansLines = units[from..<to].contains(newline)
        let line = lineRange(units, start: start, length: 0)
        let lineIsBlank = string(units, line.start, line.end)
            .trimmingCharacters(in: .whitespaces).isEmpty

        // 빈 줄에 커서만 — 울타리를 세우고 가운데 줄에 커서를 둔다.
        if length == 0, lineIsBlank {
            let fence = "```\n\n```"
            return Edit(start: line.start, length: line.end - line.start, text: fence,
                        selectionStart: line.start + 4, selectionLength: 0)
        }
        guard spansLines else {
            return toggle(.code, in: text, start: start, length: length)
        }

        // 여러 줄 — 울타리로 감싸거나 푼다.
        let block = lineRange(units, start: start, length: length)
        var lines = string(units, block.start, block.end).components(separatedBy: "\n")
        let opens = lines.first.map { $0.trimmingCharacters(in: .whitespaces).hasPrefix("```") } ?? false
        let closes = lines.count >= 2
            && (lines.last.map { $0.trimmingCharacters(in: .whitespaces) == "```" } ?? false)
        if opens, closes {
            lines.removeFirst()
            lines.removeLast()
            let inner = lines.joined(separator: "\n")
            return Edit(start: block.start, length: block.end - block.start, text: inner,
                        selectionStart: block.start, selectionLength: (inner as NSString).length)
        }
        // **울타리 안쪽만 골랐다** — 감싼 직후가 이 모습이다. 위아래 줄이 울타리면 그 둘을 걷어낸다.
        // CI 의 되돌아오기 시험이 잡았다: 감싼 뒤 다시 누르면 울타리 속에 울타리를 또 세웠다.
        if block.start >= 1, block.end < units.count {
            var aboveStart = block.start - 1
            while aboveStart > 0, units[aboveStart - 1] != newline { aboveStart -= 1 }
            var belowEnd = block.end + 1
            while belowEnd < units.count, units[belowEnd] != newline { belowEnd += 1 }
            let above = string(units, aboveStart, block.start - 1).trimmingCharacters(in: .whitespaces)
            let below = string(units, block.end + 1, belowEnd).trimmingCharacters(in: .whitespaces)
            if above.hasPrefix("```"), below == "```" {
                let inner = string(units, block.start, block.end)
                return Edit(start: aboveStart, length: belowEnd - aboveStart, text: inner,
                            selectionStart: aboveStart, selectionLength: (inner as NSString).length)
            }
        }
        let body = string(units, block.start, block.end)
        let piece = "```\n" + body + "\n```"
        return Edit(start: block.start, length: block.end - block.start, text: piece,
                    selectionStart: block.start + 4, selectionLength: (body as NSString).length)
    }

    // MARK: - 인용

    /// **고른 줄들을 인용으로** (`> `). 이미 다 인용이면 푼다.
    ///
    /// 줄 단위 일이라 고른 구간을 **줄 끝까지 넓혀** 바꾼다. 빈 줄에는 `>` 만 붙인다 —
    /// `> ` 로 두면 눈에 안 보이는 빈칸이 파일에 남는다.
    public static func toggleQuote(in text: String, start: Int, length: Int) -> Edit {
        let units = Array(text.utf16)
        let block = lineRange(units, start: start, length: length)
        let lines = string(units, block.start, block.end).components(separatedBy: "\n")

        let meaningful = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let allQuoted = !meaningful.isEmpty && meaningful.allSatisfy { line in
            line.trimmingCharacters(in: .whitespaces).hasPrefix(">")
        }

        let changed: [String] = lines.map { line in
            if allQuoted { return unquote(line) }
            if line.trimmingCharacters(in: .whitespaces).isEmpty { return ">" }
            // **이미 인용인 줄에 또 걸지 않는다** — `> > 첫 줄` 은 인용 속 인용이다.
            return line.drop(while: { $0 == " " || $0 == "\t" }).hasPrefix(">") ? line : "> " + line
        }
        let joined = changed.joined(separator: "\n")
        return Edit(start: block.start, length: block.end - block.start, text: joined,
                    selectionStart: block.start, selectionLength: (joined as NSString).length)
    }

    // MARK: - 표

    /// **표를 넣는다** (GFM). 기본은 3×3 — 머리글 한 줄과 내용 두 줄이라 **보이는 줄이 셋**이다.
    ///
    /// 커서가 선 줄이 비어 있으면 그 자리에, 아니면 **그 줄 다음에** 넣는다. 표는 앞뒤로
    /// 빈 줄이 있어야 표로 읽히므로(GFM) 필요한 만큼 빈 줄을 함께 넣는다.
    /// 넣고 나서 **첫 칸의 글자를 골라 둔다** — 바로 쳐서 덮어쓸 수 있다.
    /// `header` 는 머리 칸의 말 — App 이 앱 언어로 넘긴다 (222 — Core 에는 번역 목록이 없다. 영어에서 `제목 1` 이 **파일에** 들어갔다).
    public static func table(in text: String, start: Int, rows: Int = 3, columns: Int = 3, header: String = "제목") -> Edit {
        let units = Array(text.utf16)
        let columns = max(1, columns)
        let bodyRows = max(1, rows - 1)
        let line = lineRange(units, start: start, length: 0)
        let current = string(units, line.start, line.end)
        let isEmptyLine = current.trimmingCharacters(in: .whitespaces).isEmpty

        let headerWord = header
        let header = "| " + (1...columns).map { "\(headerWord) \($0)" }.joined(separator: " | ") + " |"
        let rule = "| " + Array(repeating: "---", count: columns).joined(separator: " | ") + " |"
        let body = Array(repeating: "|" + String(repeating: "  |", count: columns), count: bodyRows)
        let table = ([header, rule] + body).joined(separator: "\n")

        // 넣을 자리와 앞뒤 빈 줄.
        let insertAt = isEmptyLine ? line.start : line.end
        let before = isEmptyLine ? "" : "\n\n"
        let hasRoomAfter = insertAt >= units.count
        let after = hasRoomAfter ? "\n" : "\n\n"
        let piece = before + table + after

        // 첫 칸의 `제목 1` 을 골라 둔다.
        let lead = ((before + "| ") as NSString).length
        let first = ("\(headerWord) 1" as NSString).length
        return Edit(start: insertAt, length: 0, text: piece,
                    selectionStart: insertAt + lead, selectionLength: first)
    }

    // MARK: - 자잘한 것

    private static func unquote(_ line: String) -> String {
        var rest = Substring(line)
        let leading = rest.prefix { $0 == " " || $0 == "\t" }
        rest = rest.dropFirst(leading.count)
        guard rest.hasPrefix(">") else { return line }
        rest = rest.dropFirst()
        if rest.hasPrefix(" ") { rest = rest.dropFirst() }
        return String(leading) + String(rest)
    }

    private static func isBlank(_ unit: UInt16) -> Bool {
        unit == 0x20 || unit == 0x09 || unit == 0x0A
    }




    private static func lineRange(_ units: [UInt16], start: Int, length: Int) -> (start: Int, end: Int) {
        let newline = Array("\n".utf16)[0]
        var from = clamp(start, 0, units.count)
        var to = clamp(start + length, from, units.count)
        while from > 0, units[from - 1] != newline { from -= 1 }
        while to < units.count, units[to] != newline { to += 1 }
        // 고른 것이 줄바꿈에서 끝났으면 그 줄까지만 본다.
        if to > from, length > 0, units[to - 1] == newline { to -= 1 }
        return (from, to)
    }

    private static func string(_ units: [UInt16], _ from: Int, _ to: Int) -> String {
        guard from < to, from >= 0, to <= units.count else { return "" }
        return String(decoding: units[from..<to], as: UTF16.self)
    }

    private static func clamp(_ value: Int, _ low: Int, _ high: Int) -> Int {
        min(max(value, low), max(low, high))
    }
}
