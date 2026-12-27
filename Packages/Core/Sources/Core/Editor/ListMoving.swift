import Foundation

/// **개요의 덩이를 읽고 항목을 옮기는 일** (362 ~ 366, 2026-12-25 개요 실험).
///
/// 예전에는 목록이 아닌 줄을 만나면 무조건 목록이 끝난 것으로 셌다. 표준은 항목 밑의 **설명 줄**을 그 항목 안의 글로
/// 읽으므로, 설명을 적은 개요는 단계 · 번호 · 들여쓰기가 다 틀렸다. 이제 덩이를 찾는 일 · 단계를 세는 일 · 옮기는 일이
/// 모두 `slots` 하나를 본다. **파이썬 `list_slots` · `list_span` · `move_items` 와 같은 셈이다** — 파이썬은 마구 만든
/// 개요를 마구 밀고 당겨 표준 파서에 대어 보고 온다.
extension ListEditing {

    enum SlotKind: Equatable, Sendable { case blank, item, text }

    /// 줄 하나의 자리. 항목의 단계는 1 부터, 글줄의 단계는 그 글을 품은 항목의 단계(0 은 목록 밖).
    struct Slot: Equatable, Sendable {
        var kind: SlotKind
        var depth: Int
        /// 게으른 이음 — 빈 줄 없이 붙었는데 항목 글 칸보다 덜 들여쓴 글. 칸을 옮기지 않는다.
        var lazy: Bool
    }

    /// **이 줄이 목록을 끝내나** (363). 항목 · 빈 줄은 아니다. 항목 밑의 설명 줄은 목록 안이다 — 빈 줄 없이 붙은 글,
    /// 빈 줄 뒤라도 들여쓴 글. 제목 · 인용 · 표 · 울타리 · 수평선 · 주석은 (들여썼어도) 예전처럼 거기서 끊는다.
    public static func endsList(_ line: String, afterBlank: Bool) -> Bool {
        let rest = line.trimmingCharacters(in: .whitespaces)
        if rest.isEmpty || isItem(line) { return false }
        if BlockContext.kind(of: rest) != .plain || rest.hasPrefix("<!--") { return true }
        return afterBlank && leadingWidth(line) == 0
    }

    static func slots(of lines: [String], items: [Bool]) -> [Slot] {
        var columns: [Int] = []     // 지금 품고 있는 조상들의 **글칸**
        var out: [Slot] = []
        out.reserveCapacity(lines.count)
        var afterBlank = true
        for (index, line) in lines.enumerated() {
            if line.trimmingCharacters(in: .whitespaces).isEmpty {
                out.append(Slot(kind: .blank, depth: columns.count, lazy: false))
                afterBlank = true
                continue
            }
            let width = leadingWidth(line)
            if items[index] {
                while let last = columns.last, last > width { columns.removeLast() }
                columns.append(contentColumn(line) ?? (width + step.count))
                out.append(Slot(kind: .item, depth: columns.count, lazy: false))
            } else {
                var lazy = false
                if endsList(line, afterBlank: afterBlank) {
                    columns.removeAll()
                } else if afterBlank {
                    while let last = columns.last, last > width { columns.removeLast() }
                } else if let last = columns.last {
                    lazy = width < last
                }
                out.append(Slot(kind: .text, depth: columns.count, lazy: lazy))
            }
            afterBlank = false
        }
        return out
    }

    /// 줄마다 항목인가 — 글에 이어지는 `2. ` · 울타리 · 주석 안의 `- ` 는 항목이 아니다. 네 칸 들여쓴 줄은 항목으로 둔다 (112).
    static func itemFlags(_ lines: [String]) -> [Bool] {
        let roles = BlockContext.roles(of: lines)
        var flags: [Bool] = []
        flags.reserveCapacity(lines.count)
        for (index, line) in lines.enumerated() {
            switch roles[index] {
            case .continuation, .code, .comment: flags.append(false)
            case .normal, .indentedCode, .heading1, .heading2, .underline: flags.append(isItem(line))
            }
        }
        return flags
    }

    /// `index` 줄이 든 **목록 한 덩이**. 목록이 아니면 `nil`. 끝의 빈 줄은 뺀다.
    /// `seedMayContinue` — 그 줄이 글에 이어지는 줄로 보여도 거기서 시작하는 목록으로 받는다 (284).
    public static func span(around index: Int, in lines: [String], seedMayContinue: Bool = false) -> Range<Int>? {
        guard lines.indices.contains(index) else { return nil }
        let items = itemFlags(lines)
        if !items[index] {
            guard seedMayContinue, isItem(lines[index]),
                  let rest = span(around: 0, in: Array(lines[index...])) else { return nil }
            return index..<(index + rest.upperBound)
        }
        var start: Int?
        var end = 0
        for (row, slot) in slots(of: lines, items: items).enumerated() {
            if slot.kind == .blank { continue }
            if slot.depth == 0 {
                if row > index { break }
                start = nil
                continue
            }
            if start == nil { start = row }
            end = row + 1
        }
        guard let start else { return nil }
        return start..<end
    }

    /// **이 항목에 딸린 아래 줄들이 어디까지인가** (148). 돌려주는 값은 **끝 다음 자리**다. 설명 줄도 딸린 줄이다 (363).
    /// 끝의 빈 줄은 빼고 돌려준다 — 빈 줄까지 밀면 빈칸만 남은 줄이 생긴다.
    public static func subtreeEnd(from index: Int, in lines: [String]) -> Int {
        guard lines.indices.contains(index) else { return index }
        let slots = Self.slots(of: lines, items: itemFlags(lines))
        return slots[index].kind == .item ? subtreeEnd(from: index, slots: slots) : index + 1
    }

    static func subtreeEnd(from index: Int, slots: [Slot]) -> Int {
        let depth = slots[index].depth
        var last = index + 1
        var row = index + 1
        while row < slots.count {
            let slot = slots[row]
            if slot.kind == .item, slot.depth <= depth { break }
            if slot.kind == .text, slot.depth < depth { break }
            row += 1
            if slot.kind != .blank { last = row }
        }
        return last
    }

    /// 앞 빈칸을 `delta` 만큼. 탭만으로 들여쓴 줄은 네 칸 자리에 서는 동안 탭으로 둔다.
    static func reindented(_ line: String, by delta: Int) -> String {
        let lead = line.prefix { $0 == " " || $0 == "\t" }
        let rest = String(line.dropFirst(lead.count))
        let width = max(0, leadingWidth(line) + delta)
        if !lead.isEmpty, lead.allSatisfy({ $0 == "\t" }), width % 4 == 0 {
            return String(repeating: "\t", count: width / 4) + rest
        }
        return String(repeating: " ", count: width) + rest
    }

    /// **고른 항목들을 한 단계씩** 밀거나 당기고 번호까지 맞춘다. `lines` 는 목록 한 덩이(`span`). 할 일이 없으면 `nil`.
    ///
    /// - 딸린 줄은 함께 간다. 고른 줄이 이미 다른 고른 항목에 딸렸으면 따로 움직이지 않는다 (366).
    /// - **밀기**: 바로 위 **형제**의 자식이 된다 (148) — 그 형제에게 자식이 있으면 마지막 자식과 같은 칸.
    ///   붙을 형제가 없으면 아무 일도 없다 (365 — 예전에는 빈칸 둘을 넣었다).
    /// - **당기기**: 부모와 같은 칸으로. 뒤에 남은 형제들은 당긴 항목의 자식이 되므로 그 글 칸에 맞춘다 (364).
    ///   맨 바깥이면 앞 빈칸만 없앤다 — 없으면 아무 일도 없다 (362 — 예전에는 딸린 줄만 빈칸 둘을 잃었다).
    public static func move(lines: [String], first: Int, count: Int, deeper: Bool) -> [String]? {
        let items = itemFlags(lines)
        var out = lines
        let roots = movingRoots(slots: slots(of: lines, items: items), first: first, count: count)

        for (order, root) in roots.enumerated() {
            let slots = Self.slots(of: out, items: items)
            if deeper {
                guard let target = pushTarget(of: root, in: out, slots: slots) else {
                    if order == 0 { return nil }
                    continue
                }
                let end = subtreeEnd(from: root, slots: slots)
                shift(&out, root..<end, by: target - leadingWidth(out[root]), slots: slots)
            } else if slots[root].depth <= 1 {
                pullOutermost(&out, root: root, slots: slots)
            } else {
                pullNested(&out, root: root, slots: slots)
            }
        }
        guard out != lines else { return nil }
        return renumbered(out, items: items)
    }

    /// 고른 줄 가운데 **따로 움직일 항목**들 — 다른 고른 항목에 딸린 줄은 뺀다.
    private static func movingRoots(slots: [Slot], first: Int, count: Int) -> [Int] {
        var roots: [Int] = []
        var covered = 0
        let start = max(first, 0)
        let stop = min(first + max(count, 1), slots.count)
        guard start < stop else { return [] }
        for row in start..<stop where slots[row].kind == .item && row >= covered {
            roots.append(row)
            covered = subtreeEnd(from: row, slots: slots)
        }
        return roots
    }

    private static func shift(_ lines: inout [String], _ rows: Range<Int>, by delta: Int, slots: [Slot]) {
        guard delta != 0 else { return }
        for row in rows where slots[row].kind != .blank && !slots[row].lazy {
            lines[row] = reindented(lines[row], by: delta)
        }
    }

    /// 밀면 설 칸. 붙을 형제가 없으면 `nil`.
    private static func pushTarget(of root: Int, in lines: [String], slots: [Slot]) -> Int? {
        let depth = slots[root].depth
        var lastChild: Int?
        var row = root - 1
        while row >= 0 {
            let slot = slots[row]
            if slot.kind != .blank, !slot.lazy {
                if slot.depth < depth { return nil }
                if slot.kind == .item, slot.depth == depth {
                    if let lastChild { return leadingWidth(lines[lastChild]) }
                    return contentColumn(lines[row])
                }
                if slot.kind == .item, slot.depth == depth + 1, lastChild == nil { lastChild = row }
            }
            row -= 1
        }
        return nil
    }

    /// 맨 바깥 항목 — 앞 빈칸만 없앤다. 같이 들여써 있던 아래 형제는 그대로 두면 이 항목의 자식이 되므로 함께 나온다.
    private static func pullOutermost(_ lines: inout [String], root: Int, slots: [Slot]) {
        let here = leadingWidth(lines[root])
        guard here > 0 else { return }
        var end = subtreeEnd(from: root, slots: slots)
        shift(&lines, root..<end, by: -here, slots: slots)
        let column = contentColumn(lines[root]) ?? step.count
        while true {
            while end < lines.count, slots[end].kind == .blank { end += 1 }
            guard end < lines.count, slots[end].kind == .item, slots[end].depth == 1 else { return }
            let width = leadingWidth(lines[end])
            guard width >= column else { return }
            let stop = subtreeEnd(from: end, slots: slots)
            shift(&lines, end..<stop, by: -width, slots: slots)
            end = stop
        }
    }

    private static func pullNested(_ lines: inout [String], root: Int, slots: [Slot]) {
        let depth = slots[root].depth
        guard let parent = (0..<root).last(where: { slots[$0].kind == .item && slots[$0].depth == depth - 1 }) else { return }
        let end = subtreeEnd(from: root, slots: slots)
        let stop = subtreeEnd(from: parent, slots: slots)
        shift(&lines, root..<end, by: leadingWidth(lines[parent]) - leadingWidth(lines[root]), slots: slots)

        // 뒤에 남은 줄 — 당긴 항목의 자식이 된다. 그 항목의 자식들과, 없으면 글 칸과 맞춘다.
        guard end < stop else { return }
        let solid = (end..<stop).filter { slots[$0].kind != .blank && !slots[$0].lazy }
        guard let lead = solid.first(where: { slots[$0].kind == .item }) ?? solid.first else { return }
        let width = leadingWidth(lines[lead])
        let column = contentColumn(lines[root]) ?? step.count
        var want = min(max(width, column), column + 3)
        if let child = (root..<end).last(where: { slots[$0].kind == .item && slots[$0].depth == depth + 1 }) {
            want = leadingWidth(lines[child])
        }
        shift(&lines, end..<stop, by: want - width, slots: slots)
    }

    // MARK: - 엔터 · 마커 떼기 뒤의 딸린 줄 (367)

    /// **엔터로 새 항목이 끼어들면 딸린 줄은 새 항목의 것이 된다** (367). 새 마커의 글 칸이 옛 항목과 다르면(`9. ` → `10. `)
    /// 딸린 줄을 그만큼 옮긴다 — 안 옮기면 표준은 세 칸 들여쓴 줄을 `10. ` 의 자식으로 읽지 않아 하위 항목이 형제가 됐다.
    /// `lines` 는 엔터를 치기 **전**의 덩이, `marker` 는 새 줄의 앞머리(앞 빈칸까지). 옮길 것이 없으면 `nil`.
    public static func adopt(lines: [String], row: Int, marker: String) -> [String]? {
        guard lines.indices.contains(row) else { return nil }
        let slots = Self.slots(of: lines, items: itemFlags(lines))
        guard slots[row].kind == .item,
              let before = contentColumn(lines[row]), let after = contentColumn(marker + "가"),
              before != after else { return nil }
        var out = lines
        shift(&out, (row + 1)..<subtreeEnd(from: row, slots: slots), by: after - before, slots: slots)
        return out == lines ? nil : out
    }

    /// **맨 바깥 항목의 마커를 떼면 딸린 줄이 설 칸** (367). 마커를 뗀 줄은 글이 된다 — 딸린 줄을 그대로 두면 네 칸 넘게
    /// 들여쓴 자식은 코드나 이어지는 글로 읽혔다.
    /// - 뗀 줄이 **위 형제 안의 글**로 남으면(빈 줄 없이 이어진다) 딸린 줄은 그 형제의 자식 칸으로.
    /// - 아니면(첫 항목 · 빈 줄 뒤) 맨 앞으로 — 맨 바깥 항목이 된다.
    ///
    /// 돌려주는 것은 **마커까지 뗀** 덩이다. 딸린 줄이 없거나 맨 바깥 항목이 아니면 `nil` — 부른 쪽이 예전대로 마커만 뗀다.
    public static func release(lines: [String], row: Int) -> [String]? {
        guard lines.indices.contains(row) else { return nil }
        let items = itemFlags(lines)
        let slots = Self.slots(of: lines, items: items)
        guard slots[row].kind == .item, slots[row].depth == 1,
              case .replacePrefix(let length, let replacement)? = unlist(lines[row]), replacement.isEmpty else { return nil }
        let rows = (row + 1..<subtreeEnd(from: row, slots: slots)).filter { slots[$0].kind != .blank && !slots[$0].lazy }
        guard let width = rows.map({ leadingWidth(lines[$0]) }).min() else { return nil }

        var out = lines
        out[row] = String(decoding: Array(lines[row].utf16).dropFirst(length), as: UTF16.self)
        var flags = items
        flags[row] = false
        var target = 0
        if Self.slots(of: out, items: flags)[row].depth >= 1 {
            var lastChild: Int?
            var above = row - 1
            while above >= 0 {
                let slot = slots[above]
                if slot.kind == .item, !slot.lazy {
                    if slot.depth == 1 {
                        target = lastChild.map { leadingWidth(lines[$0]) } ?? contentColumn(lines[above]) ?? 0
                        break
                    }
                    if slot.depth == 2, lastChild == nil { lastChild = above }
                }
                above -= 1
            }
        }
        for index in rows { out[index] = reindented(out[index], by: target - width) }
        return out
    }

    private static func renumbered(_ lines: [String], items: [Bool]) -> [String] {
        let block = lines.joined(separator: "\n")
        var units = Array(block.utf16)
        for fix in renumber(block, items: items).reversed() {
            units.replaceSubrange(fix.start..<(fix.start + fix.length), with: Array(fix.number.utf16))
        }
        return String(decoding: units, as: UTF16.self).components(separatedBy: "\n")
    }
}
