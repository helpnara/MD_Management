import SwiftUI
import UIKit
import UniformTypeIdentifiers
import Core

/// 하드웨어 키보드의 **탭 · 시프트 탭**을 받으려고 둔 껍데기 (빌드 29 · 1번).
///
/// `UITextView` 는 탭을 제 입력으로 쓰지 않고 다음 칸으로 넘긴다.
/// `wantsPriorityOverSystemBehavior` 로 우리가 먼저 받는다.
final class MarkdownTextView: UITextView {

    /// **밑줄(마킹)이 있으면 확정하고 키보드에 알린다** (180 → 186).
    ///
    /// 진단 기록(빌드 65)으로 안 것: **이 앱에서 쓰는 한글 키보드는 조합에 마킹을 쓰지 않는다** — 앱은 조합 중인지
    /// 알 수 없고, 이 함수는 그 키보드에서는 한 번도 돌지 않는다. 마킹을 쓰는 다른 입력기(일본어 · 중국어 · 일부
    /// 앱 키보드)를 위해 남긴다. 한글 문제의 진짜 답은 `Coordinator.indentPlainLine` (190).
    func finishComposition() {
        guard markedTextRange != nil else { return }
        let input = inputDelegate
        input?.selectionWillChange(self)
        input?.textWillChange(self)
        unmarkText()
        input?.textDidChange(self)
        input?.selectionDidChange(self)
    }

    // MARK: 글줄 폭 (348)

    /// 마지막으로 여백을 잰 폭 · 글자 크기. 둘 다 같으면 다시 재지 않는다.
    private var fittedWidth: CGFloat = 0
    private var fittedCategory: UIContentSizeCategory?

    /// **읽기 화면과 같은 글줄 폭** (348). 칸이 넓으면 글줄을 `MarkdownHTML.maxLineEm` × 본문 글자 크기에서 멈추고
    /// 가운데에 둔다 — 읽기 화면의 `body { max-width: …em; margin: 0 auto }` 와 같은 자리다. 좁으면(아이폰) 예전 그대로 `gutter`.
    /// 칸 열고 닫기 · 돌리기 · 창 크기로 폭이 바뀌면 여기서 다시 잰다. 코드 상자는 글 상자 폭을 따라가므로 같이 좁아진다.
    override func layoutSubviews() {
        fitLineWidth()
        super.layoutSubviews()
        // 347 — 크기가 잡히거나 바뀌면 도구 줄 제목을 다시 잰다. 처음 그리기 전(크기 0)에 잰 값은 버렸으므로 여기서 첫 값이 나온다.
        if bounds.size != laidOutSize {
            laidOutSize = bounds.size
            onLayoutChanged?()
        }
    }
    private var laidOutSize = CGSize.zero
    /// 크기가 바뀐 뒤 (347).
    var onLayoutChanged: (@MainActor () -> Void)?

    /// 글자 크기가 바뀌면 다시 재라고 부른다 (폭이 그대로면 `layoutSubviews` 만으로는 모른다).
    func refitLineWidth() {
        fittedWidth = 0
        setNeedsLayout()
    }

    private func fitLineWidth() {
        let width = bounds.width
        let category = traitCollection.preferredContentSizeCategory
        guard width > 0, width != fittedWidth || category != fittedCategory else { return }
        fittedWidth = width
        fittedCategory = category
        let body = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection).pointSize
        let column = CGFloat(MarkdownHTML.maxLineEm) * body
        // 글자는 여백 + 줄 조각 안쪽 여백(`lineFragmentPadding`)에서 시작한다 — 그만큼 빼야 읽기 화면과 같은 자리에 선다.
        let side = max(Metrics.gutter, ((width - column) / 2 - textContainer.lineFragmentPadding).rounded(.down))
        guard side != textContainerInset.left || side != textContainerInset.right else { return }
        var inset = textContainerInset
        inset.left = side
        inset.right = side
        textContainerInset = inset
    }

    /// `true` 면 들여쓰기, `false` 면 내어쓰기.
    var onTab: (@MainActor (Bool) -> Void)?
    /// **붙여넣을 것을 한 번 손볼 기회** (144 · 157 · 158 · 159).
    /// 고칠 것이 없으면 `nil` 을 돌려준다.
    var onPaste: (@MainActor (PastedItem) -> String?)?
    /// **이 편집기가 보여 주는 노트** (177 둘째). 복사할 때 클립보드에 함께 싣는다 — 붙이는 쪽이
    /// 링크를 **이름으로 짐작하지 않고** 원래 폴더에서 정확히 옮겨 적게.
    var notePath: String?
    /// 클립보드에 싣는 우리 갈래. 다른 앱은 모르는 이름이라 무시한다.
    static let sourceType = "com.helpnara.markdown.source"

    /// **클립보드가 실어 온 것** — 갈래를 읽는 길은 **여기 하나**다.
    ///
    /// 예전에는 `UIPasteboard.general.string` **평문 한 갈래**만 봤다. 사파리 · 클로드 ·
    /// 쳇GPT 가 같이 보내는 **HTML · 주소 갈래를 버리고 있었다** — 157 과 159 가 바로
    /// 그 자료를 쓰는 일이다. 셋이 같은 자리에서 시작하므로 읽는 길을 하나로 둔다
    /// (`CLAUDE.md` §1 — 같은 것을 재는 곳이 둘이면 갈린다).
    struct PastedItem {
        /// 평문 갈래. 없으면 빈 글자.
        let plain: String
        /// `public.html` 갈래 — 표가 여기 온다.
        let html: String?
        /// **마크다운 갈래** (`net.daringfireball.markdown`) — 메모가 HTML 과 함께 싣는다 (빌드 74 사용자 진단).
        let markdown: String?
        /// 주소 갈래와 그 이름.
        let url: String?
        let urlName: String?
        /// 커서가 선 줄에서 **커서 앞까지**. 158 이 겹친 마커를 보는 데 쓴다.
        let lineBefore: String
        /// 고른 글 — 있으면 링크의 이름이 된다 (152 와 같은 규칙).
        let selection: String
        /// **이 앱에서 복사한 글이면 원래 노트의 경로** (177 둘째). 다른 곳에서 왔거나, 복사한 뒤
        /// 클립보드가 바뀌었으면 `nil` — 그때는 이름으로 찾는다(144).
        let sourceNote: String?
        /// 클립보드에 실린 갈래 이름들 — 진단 화면이 마지막 붙여넣기를 보여 줄 때 쓴다 (206).
        let types: [String]
        /// **클립보드의 모든 항목의 글 · 주소** (252 · 빌드 110). `plain` 은 첫 항목뿐이다 — 카카오맵은 `[카카오맵] 우레` 와
        /// `https://kko.to/…` 를 다른 항목으로 싣는다.
        let pieces: [String]
        /// **서식 있는 글에 든 첨부들** (207 · 243) — 문서 차례. 사진만이 아니다 — 메모의 녹음(m4a) · 문서도 여기 같이 온다.
        /// 첨부 자리가 있을 때만 읽으므로 늦게 부른다.
        let loadAttachments: @MainActor () -> [Attachment]
    }

    /// 붙여넣은 글에 든 첨부 하나 (243).
    struct Attachment {
        /// 파일 바이트. **못 읽은 첨부도 자리는 지킨다**(`nil`) — 빼 버리면 뒤의 것들이 한 칸씩 당겨져
        /// 엉뚱한 사진이 엉뚱한 자리에 간다.
        let data: Data?
        /// 첨부가 실어 온 이름 (`새로운 녹음 3.m4a`). 없을 수 있다.
        let name: String?
    }

    // MARK: 복사 — 원래 노트를 함께 싣는다 (177 둘째)

    override func copy(_ sender: Any?) {
        super.copy(sender)
        tagClipboard()
    }

    override func cut(_ sender: Any?) {
        super.cut(sender)
        tagClipboard()
    }

    /// 방금 복사한 글과 **원래 노트의 경로**를 클립보드에 싣는다. 글도 같이 적어 두는 까닭:
    /// 붙일 때 클립보드의 글이 이것과 같을 때만 믿는다 — 그 사이 다른 앱에서 복사했으면 안 믿는다.
    ///
    /// **클립보드를 새 항목 하나로 갈아 끼운다** (184) — 마크다운 원문(글자)과 우리 기록뿐이다.
    /// UIKit 이 넣어 둔 서식 있는 글에는 편집기의 **보기용 속성**(흐린 기호 · 숨긴 표시)이 묻어
    /// 있어 다른 앱에 붙이면 안 보이는 글자가 딸려 간다. 파일이 원본이다 — 원문만 건넨다.
    private func tagClipboard() {
        let board = UIPasteboard.general
        guard let copied = board.string else { return }
        var item: [String: Any] = [UTType.utf8PlainText.identifier: copied]
        if let notePath,
           let data = try? JSONSerialization.data(withJSONObject: ["note": notePath, "text": copied]) {
            item[Self.sourceType] = data
        }
        board.setItems([item])
    }

    private static func sourceNote(from board: UIPasteboard, plain: String) -> String? {
        guard let data = board.data(forPasteboardType: sourceType),
              let record = try? JSONSerialization.jsonObject(with: data) as? [String: String],
              record["text"] == plain else { return nil }
        return record["note"]
    }

    /// **붙여넣기** — 갈래를 읽어 모델에 넘기고, 모델이 바꾼 글을 한 번에 넣는다.
    ///
    /// `replace(_:withText:)` 한 번으로 끝낸다 — **되돌리기가 한 번에 걸린다.** 그래야
    /// 사람이 고침을 무를 수 있다 (앱이 본문을 고치는 자리라 무를 수 있어야 한다).
    override func paste(_ sender: Any?) {
        // **조합 중이면 먼저 끝낸다** (180) — 밑줄 친 글자를 확정한 뒤 그 뒤에 붙인다. 조합 범위를
        // 들고 있는 입력기 옆에서 글을 바꾸면 입력기가 낡은 범위로 움직인다.
        finishComposition()
        let board = UIPasteboard.general
        let plain = board.string ?? ""
        guard let target = selectedTextRange else {
            super.paste(sender)
            return
        }
        let item = PastedItem(plain: plain,
                              html: Self.html(from: board),
                              markdown: Self.text(from: board, type: "net.daringfireball.markdown"),
                              url: board.url?.absoluteString,
                              urlName: Self.urlName(from: board),
                              lineBefore: lineBeforeCaret(),
                              selection: text(in: target) ?? "",
                              sourceNote: Self.sourceNote(from: board, plain: plain),
                              types: board.types,
                              pieces: (board.strings ?? []) + (board.urls ?? []).map(\.absoluteString),
                              loadAttachments: { Self.attachments(from: board) })
        guard let made = onPaste?(item), made != plain else {
            super.paste(sender)
            return
        }
        replace(target, withText: made)
    }

    /// 커서가 선 줄에서 **커서 앞까지**의 글자.
    private func lineBeforeCaret() -> String {
        let caret = selectedRange.location
        let whole = textStorage.string as NSString
        guard caret <= whole.length else { return "" }
        var start = caret
        while start > 0, whole.character(at: start - 1) != 0x0A { start -= 1 }
        return whole.substring(with: NSRange(location: start, length: caret - start))
    }

    /// `public.html` 갈래. **글자로 못 읽으면 없는 것으로 본다** — 모르면 안 건드린다.
    private static func html(from board: UIPasteboard) -> String? {
        text(from: board, type: "public.html")
    }

    /// 글자 갈래 하나 — 글자로 못 읽으면 `nil`.
    private static func text(from board: UIPasteboard, type: String) -> String? {
        guard let value = board.value(forPasteboardType: type) else { return nil }
        if let text = value as? String { return text }
        if let data = value as? Data { return String(data: data, encoding: .utf8) }
        return nil
    }

    /// **서식 있는 글 속의 첨부** (207 · 243) — 메모 · 메일처럼 글과 사진 · 녹음을 함께 복사하면 그것들은 RTFD 갈래의 첨부로 온다.
    /// 문서 차례대로 원래 파일 그대로(PNG · JPEG · HEIC · M4A …)를 이름과 함께 준다. 그 갈래가 없으면 클립보드의 사진들.
    /// 무엇인지는 모델이 가른다 (`Core.PastedFile`) — 예전에는 모두 사진으로 여겨 녹음을 사진으로 저장하려다 실패했다.
    private static func attachments(from board: UIPasteboard) -> [Attachment] {
        for type in ["com.apple.flat-rtfd", "com.apple.rtfd"] {
            guard let data = board.data(forPasteboardType: type),
                  let text = try? NSAttributedString(
                    data: data, options: [.documentType: NSAttributedString.DocumentType.rtfd],
                    documentAttributes: nil) else { continue }
            var found: [Attachment] = []
            text.enumerateAttribute(.attachment, in: NSRange(location: 0, length: text.length)) { value, _, _ in
                guard let attachment = value as? NSTextAttachment else { return }
                let wrapper = attachment.fileWrapper
                let name = wrapper?.preferredFilename ?? wrapper?.filename
                if let contents = wrapper?.regularFileContents ?? attachment.contents {
                    found.append(Attachment(data: contents, name: name))
                } else if let png = attachment.image?.pngData() {
                    found.append(Attachment(data: png, name: nil))
                } else {
                    found.append(Attachment(data: nil, name: name))
                }
            }
            if !found.isEmpty { return found }
        }
        return (board.images ?? []).compactMap { $0.pngData() }.map { Attachment(data: $0, name: nil) }
    }

    /// 주소와 함께 오는 **페이지 이름**. 사파리가 이 갈래로 제목을 실어 준다.
    private static func urlName(from board: UIPasteboard) -> String? {
        for type in ["public.url-name", "public.title"] {
            if let text = board.value(forPasteboardType: type) as? String,
               !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return text
            }
        }
        return nil
    }

    /// 서식 단축키의 이름 (230) — 주 메뉴(`NotebookApp` 의 `.commands`)가 `LibraryModel.shortcut` 으로 부른다. 도구 띠의 단추와 **같은 길**이다.
    /// 빌드 148 까지는 여기 `keyCommands` 에 ⌘B · ⌘I · ⌘K · ⌘⇧D 를 걸었다 — 눌리긴 했지만 아이패드의 단축키 목록에 안 섰다 (309 · 9번).
    enum Shortcut { case bold, italic, link, stamp }

    override var keyCommands: [UIKeyCommand]? {
        // ⌘ 가 없는 것만 여기 — 주 메뉴에는 못 거는 글쇠다. Tab · ⇧Tab 은 띠 · ⌘] ⌘[ 과 같은 길(`onTab` → `format(.shift)`).
        let deeper = UIKeyCommand(input: "\t", modifierFlags: [], action: #selector(indentPressed))
        let shallower = UIKeyCommand(input: "\t", modifierFlags: .shift, action: #selector(outdentPressed))
        // **↑↓ 는 우리가 옮긴다** (294 — 아래 `moveCaretVertically`). 수정 키가 붙은 것(⇧ 고르기 · ⌥ · ⌘)은 UIKit 그대로.
        let up = UIKeyCommand(input: UIKeyCommand.inputUpArrow, modifierFlags: [], action: #selector(upPressed))
        let down = UIKeyCommand(input: UIKeyCommand.inputDownArrow, modifierFlags: [], action: #selector(downPressed))
        let all = [deeper, shallower, up, down]
        for command in all { command.wantsPriorityOverSystemBehavior = true }
        return all
    }

    @objc private func indentPressed() { onTab?(true) }
    @objc private func outdentPressed() { onTab?(false) }
    @objc private func upPressed() { moveCaretVertically(up: true) }
    @objc private func downPressed() { moveCaretVertically(up: false) }

    // MARK: - ↑↓ (294)

    /// 세로로 옮길 때 지키는 **가로 자리** — 짧은 줄을 지나도 원래 칸으로 돌아온다. 커서가 다른 길로 움직였으면 버린다.
    private var verticalGoal: (caret: Int, x: CGFloat)?

    /// **↑↓ 를 앱이 옮긴다** (294, 2026-11-01 사용자 — 아이패드 외장 키보드로 글머리표 목록을 오가면 커서가 문서 처음 · 끝으로 튐.
    /// 칠하기를 한 바퀴 미룬 빌드 140 에서도 같은 1초에 *1532 → 0 · 0 → 1733* 두 번 튀었다 — 반만 고친 것이었다).
    ///
    /// UIKit 의 ↑↓ 는 **커서 네모의 위아래 한 줄 자리를 화면에서 되묻는** 식이라, 그 자리의 배치 조각이 아직 없으면(커서 문단의
    /// 기호 · 링크 주소를 드러내고 숨기며 줄 높이가 바뀐 직후 · 키를 누르고 있을 때) 문서 **처음 · 끝**으로 떨어진다. 여기서는
    /// 글 배치 엔진에게 **커서가 든 줄 조각과 그 이웃 줄을 직접** 묻는다 — 배치를 보장하며(`ensuresLayout`) 글자 자리로 간다.
    /// 조각을 못 얻는 자리(글 끝 · 조합 중 · 고른 글이 있을 때)는 UIKit 의 이동(`position(from:in:offset:)`)으로 물러난다.
    private func moveCaretVertically(up: Bool) {
        if selectedRange.length == 0, markedTextRange == nil, let target = lineNeighbor(up: up) {
            selectedRange = NSRange(location: target, length: 0)
            return
        }
        verticalGoal = nil
        guard let range = selectedTextRange,
              let moved = position(from: up ? range.start : range.end, in: up ? .up : .down, offset: 1) else { return }
        selectedTextRange = textRange(from: moved, to: moved)
    }

    /// 커서가 든 줄의 **위 · 아래 줄**에서 같은 가로 자리의 글자 자리. 문서 처음 · 끝을 넘어가면 처음 · 끝. 조각을 못 얻는 드문 자리만 `nil`.
    private func lineNeighbor(up: Bool) -> Int? {
        guard let layout = textLayoutManager, let content = layout.textContentManager else { return nil }
        let text = textStorage.string as NSString
        guard text.length > 0 else { return nil }
        let caret = min(max(selectedRange.location, 0), text.length)
        let origin = content.documentRange.location
        guard let location = content.location(origin, offsetBy: caret) else { return nil }

        // 커서가 든 배치 조각(문단). 글 끝(마지막 줄바꿈 뒤)에는 조각이 없을 수 있다 — 한 글자 앞의 조각을 쓴다.
        var found: NSTextLayoutFragment?
        layout.enumerateTextLayoutFragments(from: location, options: [.ensuresLayout]) { fragment in
            found = fragment
            return false
        }
        if found == nil, caret > 0, let before = content.location(origin, offsetBy: caret - 1) {
            layout.enumerateTextLayoutFragments(from: before, options: [.ensuresLayout]) { fragment in
                found = fragment
                return false
            }
        }
        guard let fragment = found else { return nil }
        let start = content.offset(from: origin, to: fragment.rangeInElement.location)
        let inside = caret - start
        let lines = fragment.textLineFragments
        guard !lines.isEmpty, let last = lines.last else { return nil }
        // 커서가 든 줄 조각 — 줄 끝과 다음 줄 첫 글자는 같은 자리라, 글자가 든 줄을 먼저 보고 맨 끝만 마지막 줄로.
        guard let index = lines.firstIndex(where: { NSLocationInRange(inside, $0.characterRange) })
                ?? (inside == NSMaxRange(last.characterRange) ? lines.count - 1 : nil) else { return nil }
        let line = lines[index]
        // 줄 조각의 좌표는 **줄 제 자리** 기준이다 (Apple 의 TextKit 2 본보기 — `draw(at: typographicBounds.origin)`). 글 끝 등에서 값이
        // 안 나오면(NaN) 줄 첫머리로 본다.
        let localCaretX = line.locationForCharacter(at: inside).x
        let caretX = line.typographicBounds.minX + (localCaretX.isFinite ? max(0, localCaretX) : 0)
        let goalX = verticalGoal?.caret == caret ? verticalGoal!.x : caretX

        // 목표 줄 — 같은 문단의 이웃 줄, 없으면 이웃 문단의 끝 · 첫 줄.
        //
        // **이웃 문단은 글(문자열)로 자리를 정하고, 그 범위의 배치를 앞으로 보장한 뒤 조각을 받는다** (빌드 141 — 거꾸로 훑기
        // `.reverse` 는 배치를 보장하지 못해, 커서가 떠나며 기호를 숨긴 **직전 문단**(배치가 지워진 상태)에서 빈손으로 돌아왔다.
        // 그때 UIKit 이동으로 물러나 처음으로 튀었고(*321 → 0*), 문단 끝에서 ↑ 가 안 먹다가 한 칸 오른쪽으로 가면 먹었다).
        // 문서 처음 · 끝은 여기서 바로 정한다 — UIKit 으로 물러나는 길이 평평한 ↑↓ 에는 더 없다.
        var targetLine: NSTextLineFragment?
        var targetStart = start
        let next = up ? index - 1 : index + 1
        if lines.indices.contains(next) {
            targetLine = lines[next]
        } else {
            let end = content.offset(from: origin, to: fragment.rangeInElement.endLocation)
            let neighborRange: NSRange
            if up {
                guard start > 0 else { verticalGoal = (0, goalX); return 0 }           // 문서 첫 문단 — 처음으로 (UIKit 과 같다)
                neighborRange = text.paragraphRange(for: NSRange(location: start - 1, length: 0))
            } else {
                guard end < text.length else { verticalGoal = (text.length, goalX); return text.length }   // 마지막 문단 — 끝으로
                neighborRange = text.paragraphRange(for: NSRange(location: end, length: 0))
            }
            // 조각을 끝내 못 받으면 글자 자리로 — 위는 이웃 문단의 끝(줄바꿈 앞), 아래는 이웃 문단의 첫 글자. 멀리 튀는 일은 없다.
            let byText = up
                ? max(neighborRange.location, NSMaxRange(neighborRange) - (text.character(at: NSMaxRange(neighborRange) - 1) == 0x0A ? 1 : 0))
                : neighborRange.location
            guard let nStart = content.location(origin, offsetBy: neighborRange.location),
                  let nEnd = content.location(origin, offsetBy: NSMaxRange(neighborRange)),
                  let whole = NSTextRange(location: up ? nStart : fragment.rangeInElement.location,
                                          end: up ? fragment.rangeInElement.endLocation : nEnd) else {
                verticalGoal = (byText, goalX)
                return byText
            }
            layout.ensureLayout(for: whole)
            var neighbor: NSTextLayoutFragment?
            layout.enumerateTextLayoutFragments(from: nStart, options: [.ensuresLayout]) { candidate in
                neighbor = candidate
                return false
            }
            guard let neighbor, let edge = up ? neighbor.textLineFragments.last : neighbor.textLineFragments.first else {
                verticalGoal = (byText, goalX)
                return byText
            }
            targetLine = edge
            targetStart = content.offset(from: origin, to: neighbor.rangeInElement.location)
        }
        guard let target = targetLine else { return nil }

        // 목표 줄에서 같은 가로 자리의 글자. 줄 끝의 줄바꿈 글자 뒤로는 안 간다 — 그 자리는 다음 줄 첫 글자다.
        //
        // **돌아온 번호를 더하기 전에 줄 안으로 가둔다** (빌드 142 크래시 — `EXC_BREAKPOINT`, 키 반복 ↓ 에서). 줄 조각은 점이 줄 밖이면
        // `NSNotFound`(정수 최댓값)를 돌려주고, 거기에 문단 자리를 더하면 **정수가 넘쳐** Swift 가 덫을 세운다. 세로 자리를 줄 제 자리 기준
        // (높이의 반)으로 물어 안 나오면 문단 기준(`midY`)으로 한 번 더 묻고, 그래도 없으면 줄 끝으로.
        let localX = max(0, goalX - target.typographicBounds.minX)
        let lineLength = NSMaxRange(target.characterRange)
        var offset = target.characterIndex(for: CGPoint(x: localX, y: target.typographicBounds.height / 2))
        if offset == NSNotFound || offset < 0 || offset > lineLength {
            offset = target.characterIndex(for: CGPoint(x: localX, y: target.typographicBounds.midY))
        }
        if offset == NSNotFound || offset < 0 || offset > lineLength { offset = lineLength }
        let lineStart = targetStart + target.characterRange.location
        let lineEnd = targetStart + lineLength
        var result = min(max(targetStart + offset, lineStart), min(lineEnd, text.length))
        if result > lineStart, result == lineEnd, text.character(at: result - 1) == 0x0A {
            result -= 1
        } else if result > lineStart, result == lineEnd, result < text.length {
            // **359 — 화면 폭으로 접힌 줄의 끝은 다음 줄 첫머리와 같은 자리다** (2026-12-14 사용자 — *링크가 있는 개요에서 커서가 위가 끝인 것처럼
            // 더 이상 위로 이동이 안 된다 · 좌우로 옮기다 보면 다시 올라간다*). 목표 줄이 커서 가로 자리보다 짧아 그 끝으로 보내면, 커서는 **지금 줄 맨 앞**에
            // 그대로 서고 다음 ↑ 도 같은 계산을 되풀이했다(↓ 는 두 줄을 건너뛸 수 있었다). 링크 항목은 주소가 드러나 길게 접히고 개요의 접힌 줄은 들여 시작해
            // 짧아 잘 났다. 그 줄의 **마지막 글자 앞**에 둔다 — 여러 칸 글자(한글 조합 · 이모지)는 통째로.
            result = max(lineStart, text.rangeOfComposedCharacterSequence(at: result - 1).location)
        }
        verticalGoal = (result, goalX)
        return result
    }
}

/// 라이브 편집기 (ADR-0005 L1).
///
/// `UITextView`(TextKit 2) 하나 안에서 원문은 그대로 두고 **속성만** 바꾼다.
/// 저장은 `textStorage.string` 을 그대로 쓴다 — 매핑 버그가 생길 자리가 없다.
struct MarkdownEditor: UIViewRepresentable {

    /// 어느 노트인가. 이것이 바뀌면 원문을 통째로 갈아 끼운다.
    let noteID: String
    /// 파일에서 읽은 원문.
    let text: String
    /// 한 글자 바뀔 때마다. 자동 저장이 여기서 시작한다.
    ///
    /// **`@MainActor` 를 붙여 둔다.** `LibraryModel` 이 주 액터라 그 메서드를
    /// 그냥 넘기면 격리가 벗겨져 Swift 6 가 막는다.
    let onEdit: @MainActor (String) -> Void
    /// 커서 자리에 넣을 글 (사진 링크). 넣고 나면 `onInserted` 로 알린다.
    var insertion: LibraryModel.Insertion? = nil
    var onInserted: @MainActor () -> Void = {}
    /// 편집 도구 띠의 부탁 (127). 하고 나면 `onFormatted` 로 알린다.
    var format: LibraryModel.FormatRequest? = nil
    var onFormatted: @MainActor () -> Void = {}
    /// 커서가 **제목 줄(머리말 뒤 첫 줄)** 에 있나. 바뀔 때만 알린다 — 그 줄을 떠나야
    /// 파일명을 바꾼다 (89). 치는 중간마다 바꾸면 iCloud 가 그 하나하나를 퍼뜨려 충돌을 부른다.
    var onTitleLineChanged: @MainActor (Bool) -> Void = { _ in }
    /// 커서가 편집기에 붙었나 · 떨어졌나 (98). 아이폰에는 키보드를 내릴 길이 없어
    /// 이 값으로 `키보드 내리기` 단추를 띄운다.
    var onFocusChanged: @MainActor (Bool) -> Void = { _ in }
    /// 커서가 있는 줄이 **사진 줄**이면 그 주소 (ADR-0005 의 L3 후퇴판).
    /// 편집기 안에 사진을 그리는 대신, 아래 띠에 작게 띄우고 눌러서 전체화면으로 본다.
    var onImageLineChanged: @MainActor (String?) -> Void = { _ in }
    /// 커서 자리에 **지금 걸려 있는 표시** (128). 도구 띠가 눌린 모습으로 보여 준다.
    var onActiveChanged: @MainActor (Formatting.Active) -> Void = { _ in }
    /// 커서 앞에 `>>` · `[[` 가 있나 (147). `nil` 이면 목록을 닫으라는 뜻이다.
    var onLinkQueryChanged: @MainActor (NoteLinking.Query?) -> Void = { _ in }
    /// 붙여넣을 글을 이 노트 기준으로 고친다 (144). 고칠 것이 없으면 `nil`.
    /// 붙여넣을 것을 바꿔 준다 (144 · 157 · 158 · 159). 규칙은 모델과 Core 가 정한다.
    var onPasteLinks: @MainActor (MarkdownTextView.PastedItem) -> String? = { _ in nil }
    /// 이 편집기가 보여 주는 노트의 경로 — 복사할 때 클립보드에 싣는다 (177 둘째).
    var notePath: String? = nil
    /// **보던 자리를 묻는다** (176). 새 값이 오면 화면 맨 위 줄을 재서 `onSpot` 으로 답한다.
    var spotRequest: UUID? = nil
    var onSpot: @MainActor (LibraryModel.Spot?) -> Void = { _ in }
    /// 읽기에서 넘어왔을 때 **맨 위에 둘 줄.** 키보드는 올리지 않는다.
    var restore: LibraryModel.SpotRestore? = nil
    var onRestored: @MainActor () -> Void = {}
    /// 최근 일에 한 줄 남긴다 (216 — 화면이 저절로 크게 움직이면 그 직전에 무엇이 돌았는지).
    var onLog: @MainActor (String) -> Void = { _ in }
    /// **노트 안에서 찾기** (304 · 314). 받으면 iOS 찾기 막대를 열거나 다음 · 이전으로 가고 `onFindHandled` 로 알린다.
    var findRequest: LibraryModel.FindRequest? = nil
    var onFindHandled: @MainActor () -> Void = {}
    /// **본문의 제목 줄이 화면 위로 밀려났나** (347). 바뀔 때만 알린다 — 참이면 도구 줄에 노트 제목을 보인다.
    /// 본문에 도구 줄 제목이 되풀이되지 않는 노트(`FrontMatterParser.repeatedTitleLine` 이 `nil`)는 늘 참이다.
    var onTitleAway: @MainActor (Bool) -> Void = { _ in }
    func makeCoordinator() -> Coordinator {
        Coordinator(onEdit: onEdit, onTitleLine: onTitleLineChanged,
                    onFocus: onFocusChanged, onImageLine: onImageLineChanged,
                    onActive: onActiveChanged,
                    onLinkQuery: onLinkQueryChanged,
                    onPasteLinks: onPasteLinks)
    }

    func makeUIView(context: Context) -> UITextView {
        // **TextKit 2 를 손으로 조립하지 않는다.** 빌드 7 에서 NSTextContentStorage ·
        // NSTextLayoutManager · 커스텀 NSTextStorage 를 직접 엮었다가 빈 화면이
        // 떴다 — 오류 하나 없이. 여기서는 컴파일해 볼 수 없는 조립이다.
        // 이 생성자가 같은 TextKit 2 를 만들어 주고, 칠하는 일은 대리자로 붙는다.
        let view = MarkdownTextView(usingTextLayoutManager: true)
        view.delegate = context.coordinator
        view.textStorage.delegate = context.coordinator
        // 코드 덩어리의 회색 상자 (210) — 줄 조각을 대신 만든다. 먼저 달린 대리자는 이어 받는다.
        if let layout = view.textLayoutManager {
            context.coordinator.codeBoxes.forwarded = layout.delegate
            layout.delegate = context.coordinator.codeBoxes
        }

        view.backgroundColor = Palette.paperUIColor     // 316 — 종이
        view.alwaysBounceVertical = true
        view.keyboardDismissMode = .interactive
        // **곧은 따옴표를 곡선으로 바꾸지 않는다.** 마크다운에서 `"` 는 글자 그대로다.
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.smartInsertDeleteType = .no
        // 빈 노트에 첫 글자를 칠 때 쓸 기본값. 없으면 12pt 로 찍힌다.
        view.font = .preferredFont(forTextStyle: .body)
        view.textColor = Palette.inkUIColor

        let gutter = Metrics.gutter
        view.textContainerInset = UIEdgeInsets(top: gutter, left: gutter,
                                               bottom: gutter * 3, right: gutter)

        // **iOS 찾기 막대** (304, 2026-11-07 사용자 — *바꾸기도 넣자*). 원문(마크다운)에서 찾고, 쓰기 화면이라 바꾸기 · 모두 바꾸기도 준다.
        // 바꾼 글은 편집기의 글이다 — 저장 쪽에 알리는 길은 `reportEdit` 와 그 안전망(`checkUnreportedEdit`)이 맡는다.
        view.isFindInteractionEnabled = true
        context.coordinator.view = view
        context.coordinator.sheet = EditorStyleSheet()
        // 늘 보이는 스크롤 막대 (202) — 읽기 화면과 같은 것.
        ScrollGaugeView.attach(to: view)
        view.onLayoutChanged = { [weak coordinator = context.coordinator, weak view] in
            guard let view else { return }
            coordinator?.reportTitleAway(view)
        }
        view.onTab = { [weak coordinator = context.coordinator] deeper in
            coordinator?.shiftIndent(deeper)
        }
        view.onPaste = { [weak coordinator = context.coordinator] pasted in
            coordinator?.convertPasted(pasted)
        }
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        let coordinator = context.coordinator
        // 클로저는 화면이 다시 그려질 때마다 새로 온다. 묵은 것을 들고 있으면
        // 저장이 **이전 노트로** 간다.
        coordinator.onEdit = onEdit
        coordinator.onTitleLine = onTitleLineChanged
        coordinator.onFocus = onFocusChanged
        coordinator.onImageLine = onImageLineChanged
        coordinator.onActive = onActiveChanged
        coordinator.onLinkQuery = onLinkQueryChanged
        coordinator.onPasteLinks = onPasteLinks
        (view as? MarkdownTextView)?.notePath = notePath
        coordinator.refreshStyleIfNeeded(for: view.traitCollection)
        coordinator.load(noteID: noteID, text: text)
        if let insertion, coordinator.insert(insertion) { onInserted() }
        if let format, coordinator.apply(format) { onFormatted() }
        coordinator.onRestored = onRestored
        coordinator.onLog = onLog
        coordinator.onTitleAway = onTitleAway
        coordinator.titleFileChanged(notePath, in: view)      // 347 — 도구 줄에 찍히는 이름이 바뀌면(첫 줄을 따라 이름 바꾸기) 다시 잰다
        if let restore { coordinator.restore(restore, in: view) }
        if let spotRequest, coordinator.answeredSpot != spotRequest {
            coordinator.answeredSpot = spotRequest
            onSpot(coordinator.spot(of: view))
        }
        if let findRequest, coordinator.answeredFind != findRequest.id {
            coordinator.answeredFind = findRequest.id
            coordinator.find(findRequest.kind, in: view)
            let handled = onFindHandled
            DispatchQueue.main.async { handled() }   // 그리는 중에 모델을 바꾸지 않는다
        }
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate, NSTextStorageDelegate {
        var onEdit: @MainActor (String) -> Void
        var onTitleLine: @MainActor (Bool) -> Void
        var onFocus: @MainActor (Bool) -> Void
        var onImageLine: @MainActor (String?) -> Void
        var onActive: @MainActor (Formatting.Active) -> Void
        var onLinkQuery: @MainActor (NoteLinking.Query?) -> Void
        var onPasteLinks: @MainActor (MarkdownTextView.PastedItem) -> String?
        /// 코드 덩어리 상자를 그리는 줄 조각 대리자 (210). 대리자는 약하게 잡히므로 여기서 붙든다.
        let codeBoxes = CodeBoxLayout()
        /// 마지막으로 알린 표시 상태 (128). 바뀔 때만 알린다 — 커서가 움직일 때마다
        /// 화면을 다시 그리면 값도 없이 비싸다.
        private var lastActive: Formatting.Active?
        private var lastLinkQuery: NoteLinking.Query?
        /// 마지막으로 한 편집 도구 부탁 (127). 같은 것을 두 번 하지 않는다.
        private var lastFormatID: UUID?
        /// 지난 선택 (132). 어느 쪽 끝이 움직였는지 알려면 견줄 것이 있어야 한다.
        private var lastSelection: NSRange?
        /// 칠하기를 한 바퀴 미뤄 둔 상태 (294) — 여러 번 바뀌어도 한 번만 칠한다.
        private var focusRefreshQueued = false
        /// 커서 튐을 가리는 지난 자리 (294 ③) — 글자 자리 · 그때 글 길이.
        private var lastLeap: (location: Int, length: Int)?
        /// 마지막으로 알린 사진 주소. 바뀔 때만 알린다.
        private var lastImageLine: String??
        /// 마지막으로 알린 값. 바뀔 때만 알린다.
        private var wasOnTitleLine = false
        weak var view: UITextView?
        var sheet: EditorStyleSheet?

        // MARK: 화면 튐 기록 (216)

        var onLog: @MainActor (String) -> Void = { _ in }
        /// **직전에 돈 길** — 칠하기 · 드러내기 · 커서 맞추기 · 갈아 끼우기 · 자리 되돌리기. 화면이 저절로 크게 움직이면
        /// 이것을 최근 일에 적는다. 짐작으로 고치지 않고 기록으로 가르려고 둔다 (190 의 교훈 · CLAUDE.md §3-4).
        var lastPath = "" { didSet { lastPathAt = Date() } }
        private var lastPathAt = Date.distantPast
        /// 지난번 커서 맞추기가 잰 커서 자리 (글자 자리 · 세로 자리). 어림 자리를 가려내는 데 쓴다.
        var lastCaret: (location: Int, y: CGFloat)?
        private var lastOffsetY: CGFloat?

        func note(_ message: String) {
            onLog("쓰기 화면 — \(message)")
        }

        /// 손으로 밀지 않았는데 화면이 **한 화면 가까이** 움직였으면 적는다. 키보드가 올라와 있을 때만 — 그때가 쓰는 중이다.
        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            if let textView = scrollView as? UITextView { reportTitleAway(textView) }     // 347
            let y = scrollView.contentOffset.y
            defer { lastOffsetY = y }
            guard let last = lastOffsetY, let textView = scrollView as? UITextView, textView.isFirstResponder,
                  !scrollView.isTracking, !scrollView.isDragging, !scrollView.isDecelerating else { return }
            let jump = y - last
            let screen = scrollView.bounds.height - scrollView.adjustedContentInset.top
                - scrollView.adjustedContentInset.bottom
            guard screen > 0, abs(jump) > screen * 0.8 else { return }
            let age = Date().timeIntervalSince(lastPathAt)
            let path = lastPath.isEmpty || age > 5 ? "모름" : "\(lastPath) (\(String(format: "%.1f", age))초 전)"
            note("화면이 저절로 \(Int(jump))pt 움직임 · 커서 \(textView.selectedRange.location) · 직전: \(path)")
        }

        private var loadedNoteID: String?
        private var loadedText = ""
        /// 받은 찾기 요청 (304).
        var answeredFind: UUID?
        /// 저장 쪽에 마지막으로 알린 글 (304 — 안전망이 견준다).
        private var reportedText: String?
        private var editCheckPending = false

        /// **저장 쪽에 알리는 문은 하나** — 편집기의 모든 고침이 여기로 간다 (CLAUDE §1).
        func reportEdit(_ text: String) {
            reportedText = text
            repeatedTitleKnown = false      // 347 — 제목 줄이 바뀌었을 수 있다. 다음에 잴 때 다시 센다
            onEdit(text)
        }

        // MARK: 도구 줄 제목 (347)

        /// 2026-12-10 사용자 — *#제목과 파일명이 동일하다보니 제목이 2번 반복되는 느낌.* 도구 줄의 노트 제목은 본문의 제목 줄이
        /// 화면 위로 밀려난 뒤에만 보인다. 재는 줄은 Core 가 정한다(`repeatedTitleLine` — 읽기 화면도 같은 줄의 블록을 잰다).
        var onTitleAway: @MainActor (Bool) -> Void = { _ in }
        private var lastTitleAway: Bool?
        /// 되풀이되는 제목 줄 — 글이 바뀌면 다시 센다. 스크롤마다 글 전체를 훑지 않으려고 붙들어 둔다.
        private var repeatedTitleKnown = false
        private var repeatedTitleLine: Int?
        /// **제목 줄 끝까지의 앞머리** (352). 제목 줄은 *첫 의미 있는 줄* 이라 그 아래를 고쳐도 바뀌지 않는다 — 앞머리가 그대로면
        /// 다시 세지 않는다. 예전에는 글자마다 셈이 풀려, 스크롤 · 엔터마다 문서 전체를 여러 번 훑었다(큰 노트에서 치는 것이 느려질 수 있었다).
        /// 줄바꿈으로 끝나야만 붙든다 — 마지막 줄이 제목이면 그 뒤에 친 글자가 제목을 바꾼다.
        private var titleHead: String?
        /// 제목 줄 끝(줄바꿈 앞)의 UTF-16 자리. 스크롤마다 줄을 다시 세지 않는다.
        private var titleEnd = 0

        /// 노트 · 파일 이름 · 글이 통째로 바뀌었다 — 앞머리도 버린다.
        private func forgetTitle() {
            repeatedTitleKnown = false
            titleHead = nil
        }
        /// 도구 줄에 찍히는 이름의 출처 — 이 노트의 파일 경로. *겹치나* 는 본문 첫 줄과 **이 이름**을 견준다 (빌드 167 — 머리말 `title:` 로 견줘 틀렸다).
        private var titlePath: String?

        func titleFileChanged(_ path: String?, in view: UITextView) {
            guard path != titlePath else { return }
            titlePath = path
            forgetTitle()
            DispatchQueue.main.async { [weak self, weak view] in
                guard let view else { return }
                self?.reportTitleAway(view)
            }
        }

        /// 노트를 갈아 끼우면 처음부터 다시 잰다 — 같은 값이어도 한 번은 알린다(모델은 노트를 바꿀 때 제목을 숨겨 둔다).
        private func resetTitleAway(_ view: UITextView) {
            forgetTitle()
            lastTitleAway = nil
            DispatchQueue.main.async { [weak self, weak view] in
                guard let view else { return }
                self?.reportTitleAway(view)
            }
        }

        func reportTitleAway(_ view: UITextView) {
            // **그려지기 전에는 재지 않는다** (빌드 167 아이패드 — 크기 0 에서 잰 값이 *밀려났다* 로 남았다). 크기가 잡히면 `onLayoutChanged` 로 다시 온다.
            guard view.window != nil, view.bounds.height > 0 else { return }
            let whole = view.textStorage.string as NSString
            if !repeatedTitleKnown, let head = titleHead {
                let headLength = (head as NSString).length
                if headLength <= whole.length, whole.substring(to: headLength) == head { repeatedTitleKnown = true }   // 352
            }
            if !repeatedTitleKnown {
                repeatedTitleKnown = true
                titleHead = nil
                let text = view.textStorage.string
                if let source = FrontMatterParser.titleSourceLine(of: text) {
                    repeatedTitleLine = titlePath.flatMap { FrontMatterParser.repeatedTitleLine(of: text, fileName: $0) }
                    let start = min(Self.utf16Offset(ofLine: source, in: whole), whole.length)
                    let lineEnd = NSMaxRange(whole.lineRange(for: NSRange(location: start, length: 0)))
                    var end = lineEnd
                    while end > start, whole.character(at: end - 1) == 10 || whole.character(at: end - 1) == 13 { end -= 1 }
                    titleEnd = end
                    // 머리말을 열고 아직 닫지 않은 글(`---` 로 시작하는데 머리말 길이 0)은 붙들지 않는다 — 아래에 닫는 `---` 를 치면
                    // 머리말이 생기며 제목 줄이 바뀐다 (빌드 169 검토).
                    let unclosedHeader = whole.hasPrefix("---") && headerLength == 0
                    if lineEnd > end, whole.character(at: lineEnd - 1) == 10, !unclosedHeader { titleHead = whole.substring(to: lineEnd) }
                } else {
                    repeatedTitleLine = nil
                }
            }
            var away = true
            var measured = ""
            if repeatedTitleLine != nil {
                let end = min(titleEnd, whole.length)
                // 줄 끝의 커서 자리 — 긴 제목이 두 줄로 접혀도 마지막 줄의 아래 끝이다. 잴 수 없으면 숨긴 채 둔다(본문에 제목이 있다).
                if let position = view.position(from: view.beginningOfDocument, offset: end) {
                    let rect = view.caretRect(for: position)
                    if rect.maxY.isFinite, !rect.isNull {
                        // **화면에 보이는 자리로 견준다** (빌드 167 아이패드). 예전에는 스크롤 여백(`adjustedContentInset`)으로 위 끝을 셌는데,
                        // 도구 줄 밑으로 글이 들어가는지가 기기 · 칸 배치마다 달라 아이패드에서 늘 *밀려났다* 가 나왔다.
                        // 지금은 제목 줄의 아래 끝과 **안전 영역 위 끝**(도구 줄 바로 아래)을 둘 다 창 좌표로 바꿔 본다.
                        let bottom = view.convert(CGPoint(x: 0, y: rect.maxY), to: nil).y
                        let top = view.convert(CGPoint(x: 0, y: view.bounds.minY), to: nil).y + view.safeAreaInsets.top
                        away = bottom <= top
                        measured = " · 제목 아래 \(Int(bottom)) · 보이는 위 \(Int(top))"
                    } else {
                        away = false
                    }
                } else {
                    away = false
                }
            }
            guard away != lastTitleAway else { return }
            lastTitleAway = away
            note("도구 줄 제목 \(away ? "보임" : "숨김")\(measured)")       // 다시 어긋나면 최근 일의 숫자로 가른다
            onTitleAway(away)
        }

        /// **안전망** (304). iOS 찾기 막대의 바꾸기 · 모두 바꾸기가 `textViewDidChange` 를 거치는지 애플 문서에 없다 — 안 거치면
        /// 바뀐 글이 저장되지 않고, 파일 쪽 글이 그것을 덮을 수 있다(`load` 는 *손대지 않았을 때만* 갈아 끼운다). 글자가 바뀐 뒤 한 박자
        /// 늦게 견주어, 불러온 글과도 마지막으로 알린 글과도 다르면 알린다. 보통 입력은 이미 알렸으므로 아무 일도 없다.
        func checkUnreportedEdit() {
            guard !editCheckPending else { return }
            editCheckPending = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.editCheckPending = false
                guard let view = self.view, view.markedTextRange == nil else { return }
                let text = view.text ?? ""
                guard text != self.loadedText, text != self.reportedText else { return }
                self.lastPath = "찾기 막대 바꾸기"
                self.reportEdit(text)
            }
        }

        /// 찾기 막대를 연다 · 다음 · 이전 (304 · 314). 낱말이 오면 채우고 첫 자리로 간다 — 화면이 창에 서기 전이면 조금 뒤에.
        func find(_ kind: LibraryModel.FindRequest.Kind, in view: UITextView, attempt: Int = 0) {
            guard view.window != nil else {
                guard attempt < 8 else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self, weak view] in
                    guard let self, let view else { return }
                    self.find(kind, in: view, attempt: attempt + 1)
                }
                return
            }
            guard let interaction = view.findInteraction else { return }
            switch kind {
            case .open(let text):
                if let text { interaction.searchText = text }
                interaction.presentFindNavigator(showingReplace: false)
                if text != nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { interaction.findNext() }
                }
            case .next:
                interaction.findNext()
            case .previous:
                interaction.findPrevious()
            }
        }
        private var isStyling = false
        /// 지난번 머리말 길이. 바뀌면 그 구간을 통째로 다시 칠한다 (`MarkdownStyler.restyle`).
        private var headerLength = 0
        /// 지난번 코드 울타리 줄 수 (200). 바뀌면 고친 자리부터 글 끝까지 다시 칠한다 (`MarkdownStyler.restyle`).
        private var fenceCount = -1
        /// **지금 어느 줄이 원문을 드러내고 있나** (162). 무엇을 지우고 무엇을 드러낼지는
        /// `Core` 의 `MarkerFocus` 가 정한다 — 여기서는 커서 자리와 *지금 칠해도 되나* 만
        /// 말하고 그 결과를 옮긴다. 예전에는 대리자 셋이 각자 판단했고, **화면은 안 지운 채
        /// 기억만 지우는 길**이 있어 드러난 줄이 쌓였다.
        private var focus = MarkerFocus.State()

        /// 한글 조합 중에는 속성을 건드리지 않는다 — 조합이 끊겨 자음과 모음이
        /// 따로 찍힌다 (안정화 기준 S10).
        private var isComposing = false
        /// 번호를 다시 매기는 중. 그 사이에 오는 선택 변화로 되돌아오지 않게 한다.
        private var isRenumbering = false
        private var sizeCategory = UIApplication.shared.preferredContentSizeCategory

        init(onEdit: @escaping @MainActor (String) -> Void,
             onTitleLine: @escaping @MainActor (Bool) -> Void,
             onFocus: @escaping @MainActor (Bool) -> Void,
             onImageLine: @escaping @MainActor (String?) -> Void,
             onActive: @escaping @MainActor (Formatting.Active) -> Void,
             onLinkQuery: @escaping @MainActor (NoteLinking.Query?) -> Void,
             onPasteLinks: @escaping @MainActor (MarkdownTextView.PastedItem) -> String?) {
            self.onEdit = onEdit
            self.onTitleLine = onTitleLine
            self.onFocus = onFocus
            self.onImageLine = onImageLine
            self.onActive = onActive
            self.onLinkQuery = onLinkQuery
            self.onPasteLinks = onPasteLinks
        }

        /// 붙여넣을 것을 바꿔 준다 (144 · 157 · 158 · 159). 규칙은 모델과 Core 가 정한다.
        func convertPasted(_ pasted: MarkdownTextView.PastedItem) -> String? { onPasteLinks(pasted) }

        /// **커서 앞에 방아쇠가 있나** (147). 규칙은 Core 의 `NoteLinking.query` 가 정한다.
        ///
        /// **조합 중에도 알린다.** 읽기만 하므로 조합을 깨지 않고, `>>회` 처럼 한글을 만드는
        /// 동안에도 목록이 따라와야 쓸 만하다. 글을 바꾸는 쪽(`applyLink`)만 조합을 피한다.
        private func reportLinkQuery(_ textView: UITextView) {
            let selection = textView.selectedRange
            guard selection.length == 0 else {
                if lastLinkQuery != nil { lastLinkQuery = nil; onLinkQuery(nil) }
                return
            }
            // **352 — 커서가 선 줄만 넘긴다.** `query` 는 줄 하나 안(방아쇠 ~ 커서)만 보는데, 예전에는 커서가 움직일 때마다
            // 문서 전체를 배열로 복사했다(큰 노트에서 치는 것이 무거워질 수 있었다). 결과 자리는 문서 기준으로 되돌린다.
            let whole = textView.textStorage.string as NSString
            let line = Self.lines(around: NSRange(location: selection.location, length: 0), in: whole)
            let found = NoteLinking.query(in: whole.substring(with: line), caret: selection.location - line.location)
                .map { NoteLinking.Query(start: $0.start + line.location, length: $0.length, text: $0.text, trigger: $0.trigger) }
            guard found != lastLinkQuery else { return }
            lastLinkQuery = found
            onLinkQuery(found)
        }

        /// **한글 조합을 먼저 끝낸다** (180). 글자에 밑줄이 있는 채(조합 중) 도구 띠 · 탭 · 사진 넣기가
        /// 글을 바꾸면 입력기가 **낡은 범위**를 들고 움직인다 — 글자가 엉키거나 UIKit 안에서 범위
        /// 예외로 꺼진다. 누른 것은 버리지 않는다: 조합 중인 글자를 확정하고, 확정된 글 위에서 바꾼다.
        /// 예전에는 링크 넣기만 조합 중에 멈췄다 — 이제는 모두 여기를 거친다.
        func commitComposition(_ view: UITextView) {
            guard view.markedTextRange != nil || isComposing else { return }
            (view as? MarkdownTextView)?.finishComposition()
            isComposing = false
            // 조합 중에 건너뛴 칠하기를 다음 번에 갚는다 — 조합이 저절로 끝날 때와 같다 (162).
            focus = MarkerFocus.nudged(focus)
        }

        /// 고른 노트를 커서 자리에 넣는다 (147). 방아쇠는 **다시 찾는다** — 사이에 커서가
        /// 움직였을 수 있다. 없으면 아무 일도 하지 않는다.
        func applyLink(title: String, path: String, noteFolder: String) -> Bool {
            guard let view, !isComposing, view.markedTextRange == nil else { return false }
            // 방아쇠(`>>` · `[[`)를 쳤으면 그 글자를 덮고, 아니면 **커서 자리에** 넣는다.
            // 방아쇠를 **요구**하고 있어서 메뉴에서 고른 길(145)이 먹통이었다 (빌드 46).
            let selection = view.selectedRange
            let edit: Formatting.Edit
            let hadTrigger: Bool
            if let found = NoteLinking.query(in: view.textStorage.string,
                                             caret: selection.location) {
                edit = NoteLinking.link(to: title, path: path, from: noteFolder, replacing: found)
                hadTrigger = true
            } else {
                // **고른 글이 있으면 그것이 링크 이름이 된다** (152). 고른 글을 지우고
                // 파일 이름을 넣으면 사람이 친 글자가 조용히 사라진다.
                edit = NoteLinking.link(to: title, path: path, from: noteFolder,
                                        wrapping: selection.location, length: selection.length,
                                        in: view.textStorage.string)
                hadTrigger = false
            }
            let done = apply(edit, in: view)
            if done, hadTrigger { lastLinkQuery = nil; onLinkQuery(nil) }
            return done
        }

        /// **커서 자리에 지금 무엇이 걸려 있나** (128). 규칙은 Core 의 `Formatting.active` 가
        /// 정한다 — 도구 띠를 누를 때와 **같은 훑기**라 눌린 모습과 실제 동작이 안 갈린다.
        private func reportActiveFormats(_ textView: UITextView) {
            // **지금 실제로 조합 중인지만 본다** (356).
            // `isComposing` 은 글이 바뀔 때만 다시 맞춰져, 한글을 치고 다른 곳을 누르면(입력기가 글자를 확정할 뿐 글은 안 바뀐다)
            // *조합 중* 으로 남을 수 있다 — 그동안 커서를 옮겨도 판정이 건너뛰어질 수 있었다(빌드 170 뒤 코드 점검 · 356).
            guard textView.markedTextRange == nil else { return }
            let selection = textView.selectedRange
            // 352 — 고른 구간이 걸친 줄만. `active` 는 고른 글 양옆에 **붙어 있는** 표시만 세고 줄바꿈을 넘지 않는다 — 결과가 같다.
            let whole = textView.textStorage.string as NSString
            let span = Self.lines(around: selection, in: whole)
            let active = Formatting.active(in: whole.substring(with: span),
                                           start: selection.location - span.location, length: selection.length)
            guard active != lastActive else { return }
            lastActive = active
            onActive(active)
        }

        /// **커서 줄에 사진이 있나** (L3 후퇴판). 규칙은 Core 의 `MarkdownLinks` 가 정한다 —
        /// 줄 하나만 주고 첫 그림 링크의 주소를 가져온다. 바뀔 때만 바깥에 알린다.
        func reportImageLine(_ textView: UITextView) {
            let text = textView.textStorage.string as NSString
            var found: String?
            if text.length > 0 {
                let location = min(textView.selectedRange.location, text.length)
                let line = text.paragraphRange(for: NSRange(location: min(location, text.length - 1), length: 0))
                found = MarkdownLinks.extract(from: text.substring(with: line))
                    .first { $0.kind == .image }?.destination
            }
            guard lastImageLine != .some(found) else { return }
            lastImageLine = .some(found)
            onImageLine(found)
        }

        /// 커서가 제목 줄에 있나 — 머리말 뒤 **첫 문단**이 제목 줄이다.
        /// 바뀌었을 때만 바깥에 알린다 (89).
        func reportTitleLine(_ textView: UITextView) {
            let text = textView.textStorage.string as NSString
            let start = min(headerLength, max(0, text.length))
            let titleLine = text.length > 0
                ? text.paragraphRange(for: NSRange(location: min(start, text.length - 1), length: 0))
                : NSRange(location: 0, length: 0)
            let cursor = min(textView.selectedRange.location, text.length)
            let onLine = cursor >= titleLine.location && cursor <= NSMaxRange(titleLine)
            guard onLine != wasOnTitleLine else { return }
            wasOnTitleLine = onLine
            onTitleLine(onLine)
        }

        /// 노트를 열 때 · 파일 글이 뒤늦게 올 때.
        ///
        /// **글은 화면보다 늦게 온다.** 노트를 고르면 화면이 먼저 그려지고 파일은
        /// 그 뒤에 읽힌다. 그 사이 한 번은 빈 문자열로 그려지는데, 노트 이름만
        /// 보고 건너뛰면 **편집기가 빈 채로 남는다** — 빌드 7 스크린샷에서 잡혔다.
        func load(noteID: String, text: String) {
            guard let view else { return }

            if noteID != loadedNoteID {
                loadedNoteID = noteID
                loadedText = text
                lostStart = nil
                pendingFollow = nil
                // 조합 중에 노트를 바꾸면 **조합 기억도 끝낸다** (184) — 남아 있으면 새 노트에서
                // 칠하기 · 번호 맞추기가 조합 중인 줄 알고 멈춘다.
                commitComposition(view)
                lastCaret = nil
                lastPath = "노트 열기"
                view.text = text
                // **되돌리기 기록을 비운다** (226, 2026-10-09 전수 조사). 편집기 하나를 모든 노트가 함께 쓴다 — 비우지 않으면
                // 노트를 바꾼 뒤 되돌리기가 **앞 노트의 고침**을 지금 노트의 엉뚱한 자리에 되풀이한다.
                view.undoManager?.removeAllActions()
                refreshFocus(view)
                placeLaunchCaret(view)
                resetTitleAway(view)        // 347
                return
            }
            // 편집기와 파일이 이미 같다 (방금 저장했다).
            if view.text == text {
                loadedText = text
                return
            }
            // 글이 바뀌었다. **사용자가 손대지 않았을 때만** 갈아 끼운다 —
            // 손댄 뒤라면 그것이 최신이고, 덮으면 자료가 사라진다.
            guard view.text == loadedText else { return }
            loadedText = text
            lastCaret = nil
            lastPath = "갈아 끼우기"
            // **같은 노트의 글을 갈아 끼울 때는 커서 · 화면 자리를 지킨다** (216). 글을 통째로 넣으면 UIKit 은 커서를 글 끝으로 보낸다 —
            // 다른 기기의 고침을 받아도 보던 자리에 머문다. 이 길을 탔다는 것은 최근 일에 남긴다 (커서가 튀면 여기부터 의심한다).
            let selection = view.selectedRange
            let offset = view.contentOffset
            note("열린 노트의 글을 갈아 끼움 — \((view.text as NSString).length)자 → \((text as NSString).length)자")
            view.text = text
            forgetTitle()      // 347 — 다른 기기의 고침이 제목 줄을 바꿨을 수 있다
            // 글을 통째로 갈아 끼웠다 — 옛 글의 자리를 가리키는 되돌리기 기록은 이제 틀린 자리다 (226).
            view.undoManager?.removeAllActions()
            let length = (text as NSString).length
            view.selectedRange = NSRange(location: min(selection.location, length), length: 0)
            view.setContentOffset(offset, animated: false)
            // **갈아 끼운 뒤에 한 번 맞춘다** (162). 글을 통째로 넣으면 저장소 대리자가
            // 첫 문단을 드러낸 채 칠하는데, 초점이 없으면 그 뒤에 아무도 정리를 안 부른다.
            refreshFocus(view)
        }

        /// **스토어 스크린샷만 쓴다** (219 · `store-shots.yml`). `-caretAt 글` 이 있으면 처음 연 노트에서 그 글 **끝**에 커서를 두고
        /// 키보드를 올린다 — 커서 줄만 마크다운 원문으로 보이는 모습을 찍으려고. 사람 손에서는 이 인자가 없어 아무 일도 안 한다.
        private var launchCaretPlaced = false
        private func placeLaunchCaret(_ view: UITextView) {
            let arguments = ProcessInfo.processInfo.arguments
            guard !launchCaretPlaced, let index = arguments.firstIndex(of: "-caretAt"),
                  index + 1 < arguments.count else { return }
            let found = (view.text as NSString).range(of: arguments[index + 1])
            guard found.location != NSNotFound else { return }
            launchCaretPlaced = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak view] in
                guard let view else { return }
                view.becomeFirstResponder()
                view.selectedRange = NSRange(location: found.location + found.length, length: 0)
            }
        }

        // MARK: 보던 자리 (176)

        var answeredSpot: UUID?
        var onRestored: @MainActor () -> Void = {}
        private var restoredID: UUID?

        /// 화면 맨 위 줄(원문 줄 번호, 0 부터)과 전체 비율. 편집기의 글은 원문 그대로라
        /// 글자 자리에서 줄바꿈을 세면 곧 줄 번호다 (ADR-0005).
        func spot(of view: UITextView) -> LibraryModel.Spot {
            let top = view.contentOffset.y + view.adjustedContentInset.top
            let point = CGPoint(x: view.textContainerInset.left + 2, y: top + view.textContainerInset.top + 2)
            var spot = LibraryModel.Spot(ratio: Self.ratio(of: view))
            if let position = view.closestPosition(to: point) {
                let offset = view.offset(from: view.beginningOfDocument, to: position)
                spot.line = Self.line(atUTF16: offset, in: view.textStorage.string as NSString)
            }
            return spot
        }

        /// 넘어온 자리로 간다. 화면 크기가 잡히고 글이 들어온 뒤라야 한다 — 새로 만든 편집기는
        /// 첫 `updateUIView` 에서 아직 크기가 0 이다. 한 바퀴 뒤에 가고, 레이아웃이 어림값일 수
        /// 있어(TextKit 2) 조금 뒤에 한 번 더 맞춘다.
        func restore(_ request: LibraryModel.SpotRestore, in view: UITextView) {
            guard restoredID != request.id else { return }
            restoredID = request.id
            let spot = request.spot
            lastPath = "자리 되돌리기"
            DispatchQueue.main.async { [weak self, weak view] in
                guard let view else { return }
                self?.scroll(view, to: spot)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self, weak view] in
                    guard let view else { return }
                    self?.scroll(view, to: spot)
                    self?.reportTitleAway(view)     // 347 — 옮긴 자리에서 다시 잰다
                    self?.onRestored()
                }
            }
        }

        private func scroll(_ view: UITextView, to spot: LibraryModel.Spot) {
            view.layoutIfNeeded()
            let whole = view.textStorage.string as NSString
            let minY = -view.adjustedContentInset.top
            let maxY = max(minY, view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom)
            var target = minY + CGFloat(spot.ratio) * (maxY - minY)
            if let line = spot.line {
                let offset = Self.utf16Offset(ofLine: line, in: whole)
                guard let position = view.position(from: view.beginningOfDocument, offset: offset) else {
                    view.setContentOffset(CGPoint(x: view.contentOffset.x, y: min(max(target, minY), maxY)), animated: false)
                    return
                }
                // **353 — 그 줄까지만 배치를 확정한다.** 줄의 높이는 그 **앞** 글의 배치로 정해진다. 예전에는 문서 전체를 배치해
                // 큰 노트를 보던 자리로 열 때 멈칫했다(주 스레드). 범위를 못 만들면 예전처럼 전체.
                if let layout = view.textLayoutManager {
                    let head = layout.documentRange.location
                    if let content = layout.textContentManager,
                       let upTo = content.location(head, offsetBy: offset),
                       let range = NSTextRange(location: head, end: upTo) {
                        layout.ensureLayout(for: range)
                    } else {
                        layout.ensureLayout(for: layout.documentRange)
                    }
                }
                let rect = view.caretRect(for: position)
                if rect.minY.isFinite {
                    target = rect.minY - view.textContainerInset.top - view.adjustedContentInset.top
                }
            }
            view.setContentOffset(CGPoint(x: view.contentOffset.x, y: min(max(target, minY), maxY)),
                                  animated: false)
        }

        static func ratio(of view: UIScrollView) -> Double {
            let top = view.contentOffset.y + view.adjustedContentInset.top
            let range = view.contentSize.height - view.bounds.height
                + view.adjustedContentInset.top + view.adjustedContentInset.bottom
            guard range > 0 else { return 0 }
            return min(1, max(0, Double(top / range)))
        }

        /// 글자 자리(UTF-16) 앞의 줄바꿈 수 = 줄 번호.
        static func line(atUTF16 offset: Int, in text: NSString) -> Int {
            let end = min(max(offset, 0), text.length)
            var count = 0
            var index = 0
            while index < end {
                if text.character(at: index) == 0x0A { count += 1 }
                index += 1
            }
            return count
        }

        /// **구간이 걸친 줄들** (352) — 앞의 `\n` 다음부터 뒤의 `\n` 앞까지. 줄은 `\n` 으로만 나눈다(Core 와 같은 셈).
        static func lines(around range: NSRange, in whole: NSString) -> NSRange {
            let length = whole.length
            let low = min(max(range.location, 0), length)
            let high = min(max(NSMaxRange(range), low), length)
            let before = whole.range(of: "\n", options: [.literal, .backwards], range: NSRange(location: 0, length: low))
            let start = before.location == NSNotFound ? 0 : NSMaxRange(before)
            let after = whole.range(of: "\n", options: .literal, range: NSRange(location: high, length: length - high))
            let end = after.location == NSNotFound ? length : after.location
            return NSRange(location: start, length: max(0, end - start))
        }

        /// 줄 번호 → 그 줄 첫 글자의 자리(UTF-16). 줄이 모자라면 글 끝.
        static func utf16Offset(ofLine line: Int, in text: NSString) -> Int {
            guard line > 0 else { return 0 }
            var seen = 0
            var index = 0
            while index < text.length {
                if text.character(at: index) == 0x0A {
                    seen += 1
                    if seen == line { return index + 1 }
                }
                index += 1
            }
            return text.length
        }

        private var lastInsertionID: UUID?

        /// 커서 자리에 한 줄로 넣는다. 줄 가운데면 앞뒤에 줄바꿈을 붙여 제 줄을 갖게.
        /// 같은 요청은 한 번만 넣는다 — `updateUIView` 는 여러 번 불린다.
        func insert(_ insertion: LibraryModel.Insertion) -> Bool {
            guard insertion.id != lastInsertionID, let view else { return false }
            lastInsertionID = insertion.id
            commitComposition(view)

            let text = view.textStorage.string as NSString
            let range = view.selectedRange
            let atLineStart = range.location == 0 || text.character(at: range.location - 1) == 0x0A
            let atLineEnd = NSMaxRange(range) >= text.length
                || text.character(at: NSMaxRange(range)) == 0x0A
            let piece = (atLineStart ? "" : "\n") + insertion.text + (atLineEnd ? "" : "\n")

            guard let target = textRange(view, range) else { return false }
            view.replace(target, withText: piece)
            view.selectedRange = NSRange(location: range.location + (piece as NSString).length, length: 0)
            reportEdit(view.text)
            return true
        }

        /// **편집 도구 띠의 부탁을 한 번의 바꾸기로** (127 · T13 1차).
        ///
        /// 무엇을 넣을지는 `Core` 의 순수 함수가 정한다(`Formatting`) — 여기서는 그 결과를
        /// `UITextView` 에 그대로 옮기기만 한다. **한 번의 `replace` 로 끝내는 것이 중요하다** —
        /// 되돌리기(`⌘Z`)가 한 번에 걸린다.
        func apply(_ request: LibraryModel.FormatRequest) -> Bool {
            guard request.id != lastFormatID, let view else { return false }
            lastFormatID = request.id
            commitComposition(view)

            switch request.kind {
            case .shift(let deeper):
                shiftIndent(deeper)
                return true
            case .wrap(let wrap):
                let selection = view.selectedRange
                return apply(Formatting.toggle(wrap, in: view.textStorage.string,
                                               start: selection.location,
                                               length: selection.length), in: view)
            case .code:
                let selection = view.selectedRange
                return apply(Formatting.toggleCode(in: view.textStorage.string,
                                                   start: selection.location,
                                                   length: selection.length), in: view)
            case .quote:
                let selection = view.selectedRange
                return apply(Formatting.toggleQuote(in: view.textStorage.string,
                                                    start: selection.location,
                                                    length: selection.length), in: view)
            case .table:
                let selection = view.selectedRange
                // 머리 칸의 말은 앱 언어로 (222) — 파일에 들어가는 글이다. 한국어는 `제목`, 영어는 `Header`.
                return apply(Formatting.table(in: view.textStorage.string,
                                              start: selection.location,
                                              header: String(localized: "table.header", defaultValue: "제목")), in: view)
            case .link(let title, let path, let noteFolder):
                return applyLink(title: title, path: path, noteFolder: noteFolder)
            case .list(let marker):
                restyleList(marker, in: view)
                return true
            case .repairLineBreaks:
                // 287 — 글 전체를 한 번에 (되돌리기 한 번). 글 길이가 같으므로(한 글자 → 한 글자) 고른 자리를 그대로 둔다.
                let text = view.textStorage.string
                let fixed = LineBreaks.repaired(text)
                guard fixed != text else { return true }
                let selection = view.selectedRange
                return apply(Formatting.Edit(start: 0, length: (text as NSString).length, text: fixed,
                                             selectionStart: selection.location,
                                             selectionLength: selection.length), in: view)
            }
        }

        /// **목록 모양 바꾸기** (193). 규칙은 `ListEditing.restyle` 이 정한다 — 여기서는 줄 덩이를 골라 한 번의
        /// 바꾸기로 갈아 끼우고(되돌리기 한 번), 번호를 다시 맞춘다(104).
        ///
        /// 덩이는 커서 줄이 든 **목록 전체**다 — 바꾼 줄에 딸린 줄들을 함께 밀어야 하기 때문이다. 목록이 아니면
        /// 고른 줄들만. **빈 줄**에서 누르면 그 줄에 마커만 넣는다(메모 앱에서 빈 줄에 목록을 켜는 것과 같다).
        private func restyleList(_ requested: ListMarker?, in view: UITextView) {
            let text = view.textStorage.string as NSString
            let selection = view.selectedRange
            let start = min(selection.location, max(text.length - 1, 0))
            var picked = text.length == 0
                ? NSRange(location: 0, length: 0)
                : text.paragraphRange(for: NSRange(location: start,
                                                    length: min(selection.length, text.length - start)))
            if picked.length > 0, text.character(at: NSMaxRange(picked) - 1) == 0x0A { picked.length -= 1 }

            // 빈 줄 — 마커만 넣고 커서를 그 뒤에.
            let pickedText = text.substring(with: picked)
            if !pickedText.contains("\n"), pickedText.trimmingCharacters(in: .whitespaces).isEmpty {
                let marker = (requested ?? .bullet)
                guard marker != .plain, let target = textRange(view, picked) else { return }
                let piece = pickedText + marker.text
                view.replace(target, withText: piece)
                view.selectedRange = NSRange(location: picked.location + (piece as NSString).length, length: 0)
                renumberList(around: view.selectedRange.location, in: view)
                reportActiveFormats(view)
                reportEdit(view.text)
                return
            }

            var region = picked
            if let run = listRun(in: text, around: picked.location),
               run.location <= picked.location, NSMaxRange(picked) <= NSMaxRange(run) {
                region = run
                if region.length > 0, text.character(at: NSMaxRange(region) - 1) == 0x0A { region.length -= 1 }
            }
            let lines = text.substring(with: region).components(separatedBy: "\n")
            let head = text.substring(with: NSRange(location: region.location, length: picked.location - region.location))
            let first = head.isEmpty ? 0 : head.components(separatedBy: "\n").count - 1
            let count = pickedText.components(separatedBy: "\n").count
            guard lines.indices.contains(first) else { return }
            let marker = requested ?? ListEditing.toggleTarget(lines[first])
            // **첫 번호 항목을 번호 아닌 것으로** 바꾸면 아래 번호는 그 번호로 시작한다 — 첫 항목을 지운 것과 같다 (192 · 195).
            // 안 그러면 `가 · 2. 나 · 3. 다` 가 남아 읽기 화면에서 **한 문단으로 붙는다** — 마크다운은 1 이 아닌 번호로
            // 글 바로 밑에서 목록을 시작하지 않는다.
            let lostNumber = marker != .number && Self.isFirstItem(text, text.paragraphRange(for: NSRange(location: picked.location, length: 0)))
                ? ListEditing.orderedNumber(lines[first]) : nil
            let restyled = ListEditing.restyle(lines: lines, first: first, count: count, to: marker)
            guard restyled != lines, let target = textRange(view, region) else { return }

            // 커서가 선 줄의 마커 길이가 바뀐 만큼 커서를 민다. 마커 안에 있었으면 새 마커 뒤로.
            let caretLine = Self.line(atUTF16: selection.location, in: text) - Self.line(atUTF16: region.location, in: text)
            var caret = selection.location
            if lines.indices.contains(caretLine), restyled.indices.contains(caretLine) {
                let before = lines[caretLine], after = restyled[caretLine]
                let oldPrefix = (before as NSString).length - (String(ListEditing.splitMarker(before).body) as NSString).length
                let newPrefix = (after as NSString).length - (String(ListEditing.splitMarker(after).body) as NSString).length
                let lineStart = region.location + lines[..<caretLine].reduce(0) { $0 + ($1 as NSString).length + 1 }
                let column = max(selection.location - lineStart - oldPrefix, 0)
                caret = lineStart + newPrefix + column
            }
            let joined = restyled.joined(separator: "\n")
            view.replace(target, withText: joined)
            let length = (view.textStorage.string as NSString).length
            if selection.length > 0 {
                // 고른 줄들을 그대로 골라 둔다 — 이어서 다른 모양을 눌러도 같은 줄에 걸린다.
                let before = restyled[..<first].reduce(0) { $0 + ($1 as NSString).length + 1 }
                let chosen = restyled[first..<min(first + count, restyled.count)]
                let span = chosen.reduce(0) { $0 + ($1 as NSString).length + 1 } - 1
                view.selectedRange = NSRange(location: region.location + before, length: max(span, 0))
            } else {
                view.selectedRange = NSRange(location: max(0, min(caret, length)), length: 0)
            }
            // 번호는 커서 줄의 목록에서 맞춘다. 커서 줄이 목록이 아니게 됐으면(해제) **고른 줄 바로 아래**에서.
            let after = view.textStorage.string as NSString
            let here = min(view.selectedRange.location, max(after.length - 1, 0))
            let below = region.location + restyled[..<min(first + count, restyled.count)]
                .reduce(0) { $0 + ($1 as NSString).length + 1 }
            let anchor = after.length > 0 && !Self.isItemLine(after, after.paragraphRange(for: NSRange(location: here, length: 0)))
                && below < after.length ? (Self.nextItem(after, from: below)?.location ?? below) : view.selectedRange.location
            // 번호를 넘길 때는 **고른 첫 줄부터**만 (284) — 빈 줄을 건너 묶음이 위 목록까지 이어지면(281) 그 목록의 첫 항목이 바뀐다.
            let firstStart = region.location + restyled[..<first].reduce(0) { $0 + ($1 as NSString).length + 1 }
            renumberList(around: anchor, in: view, start: lostNumber, from: lostNumber != nil ? firstStart : nil,
                         seedMayContinue: lostNumber != nil)
            keepCaretVisible(view)
            reportActiveFormats(view)
            reportEdit(view.text)
        }

        private func apply(_ edit: Formatting.Edit, in view: UITextView) -> Bool {
            let range = NSRange(location: edit.start, length: edit.length)
            guard let target = textRange(view, range) else { return false }
            view.replace(target, withText: edit.text)
            view.selectedRange = NSRange(location: edit.selectionStart, length: edit.selectionLength)
            keepCaretVisible(view)
            reportActiveFormats(view)
            reportLinkQuery(view)
            reportEdit(view.text)
            return true
        }

        /// Dynamic Type 이 바뀌면 값 묶음을 새로 만들어 전체를 다시 칠한다.
        func refreshStyleIfNeeded(for traits: UITraitCollection) {
            guard traits.preferredContentSizeCategory != sizeCategory else { return }
            sizeCategory = traits.preferredContentSizeCategory
            sheet = EditorStyleSheet()
            (view as? MarkdownTextView)?.refitLineWidth()       // 348 — 글줄 폭도 글자 크기를 따른다
            guard let view, let sheet else { return }
            let storage = view.textStorage
            let text = storage.string as NSString
            // 초점이 없으면 드러낼 줄도 없다. 예전에는 초점과 상관없이 커서 자리를 넘겨
            // **초점이 없는데도 한 줄이 드러난 채** 칠해졌다 (162).
            let caret = view.isFirstResponder
                ? min(max(view.selectedRange.location, 0), text.length) : nil
            isStyling = true
            // 352 — 한 묶음으로. 예전에는 문단마다 따로 알려 글자 크기를 바꿀 때 큰 노트에서 길게 멈췄다.
            storage.beginEditing()
            headerLength = MarkdownStyler.restyleAll(storage, with: sheet, fences: &fenceCount,
                                                     cursor: caret ?? MarkdownStyler.noCursor)
            storage.endEditing()
            isStyling = false
            focus = MarkerFocus.afterWholeRepaint(cursor: caret.map { paragraph(at: $0, in: text) })
        }

        // MARK: - NSTextStorageDelegate

        /// **속성을 바꾸라고 애플이 정해 둔 자리다.** 여기서만 칠하면 되돌리기
        /// 스택이 속성 변경까지 기록하지 않는다 — 밖에서 바꾸면 `⌘Z` 가 이상해진다.
        ///
        /// `nonisolated` 로 두고 주 액터를 가정한다. 이 대리자는 언제나 주
        /// 스레드에서 불리고, 이렇게 적으면 UIKit 이 이 프로토콜에 `@MainActor` 를
        /// 붙였든 안 붙였든 컴파일된다.
        nonisolated func textStorage(_ storage: NSTextStorage,
                                     didProcessEditing editedMask: NSTextStorage.EditActions,
                                     range editedRange: NSRange,
                                     changeInLength delta: Int) {
            // 건너보내는 것은 값뿐이다. 저장소는 안에서 `view` 로 다시 집는다 —
            // `NSTextStorage` 는 `Sendable` 이 아니라 그대로 넘기면 막힌다.
            let mask = editedMask
            let edited = editedRange
            // 주 스레드가 아니면 칠하지 않는다 — 가정이 틀리면 앱이 꺼진다 (184). 칠하기는 다음 편집이 갚는다.
            guard Thread.isMainThread else { return }
            MainActor.assumeIsolated {
                if mask.contains(.editedCharacters), !isComposing { checkUnreportedEdit() }
                guard mask.contains(.editedCharacters),
                      !isComposing, !isStyling,
                      let sheet, let storage = view?.textStorage else { return }
                isStyling = true
                lastPath = "칠하기"
                // 고치는 중인 문단에 커서가 있다 — 선택값은 아직 옛것일 수 있으므로 고친 자리를 쓴다.
                let cursor = edited.location
                headerLength = MarkdownStyler.restyle(storage, touching: edited, with: sheet,
                                                      previousHeader: headerLength, fences: &fenceCount,
                                                      cursor: cursor)
                isStyling = false
                // **여기서도 문단 하나가 드러난다.** 적어 두지 않으면 아무도 그것을 못 지운다
                // (162). *갚을 것이 있다* 고 함께 적어, 선택이 자리를 잡으면 반드시 맞춘다.
                focus = MarkerFocus.State(
                    dressed: paragraph(at: cursor, in: storage.string as NSString), owes: true)
            }
        }

        // MARK: - UITextViewDelegate

        /// 글자가 바뀌기 **전에** 조합 중인지 본다. 조합 중 속성 갱신은 조합을
        /// 끊는다. 여기서 세운 것이 맞는지는 **실기기만 판정할 수 있다** (S10).
        /// 줄이 통째로 지워졌다 — 바뀐 뒤에 번호를 맞출 자리 (104).
        private var pendingRenumber: Int?

        /// **지운 첫 항목의 번호와 자리** (192). 목록의 첫 항목을 지우기 시작하면 그 번호를 적어 두고,
        /// 줄이 없어져 번호를 맞출 때 아래 목록을 그 번호로 시작한다 — `Core` 의 규칙은 첫 항목의 번호를
        /// 그대로 두므로(`5.` 로 시작하는 목록) 적어 두지 않으면 `2.` 가 남는다. 한 글자씩 지우면 첫 항목이
        /// `1.` → `1` → 빈 줄로 **여러 번에 걸쳐** 사라지므로, 그 사이 내내 들고 있어야 한다.
        private struct LostStart {
            var number: Int
            var anchor: Int
        }
        private var lostStart: LostStart?

        private func noteListEdit(in textView: UITextView, range: NSRange, replacement: String) {
            let storage = textView.textStorage.string as NSString
            if var lost = lostStart {
                let line = storage.paragraphRange(
                    for: NSRange(location: min(lost.anchor, max(storage.length - 1, 0)), length: 0))
                // 그 줄에 **새로 쳐서 다른 번호**가 되면(`1.` 을 `5.` 로 손으로 고침) 적어 둔 것을 버린다.
                if !replacement.isEmpty, storage.length > 0,
                   range.location >= line.location, range.location <= NSMaxRange(line) {
                    let inLine = NSRange(location: range.location - line.location,
                                         length: min(range.length, NSMaxRange(line) - range.location))
                    let after = (storage.substring(with: line) as NSString)
                        .replacingCharacters(in: inLine, with: replacement)
                    if let number = ListEditing.orderedNumber(after), number != lost.number {
                        lostStart = nil
                        return
                    }
                }
                // 앞에서 글이 늘거나 줄면 자리도 따라 민다.
                let delta = (replacement as NSString).length - range.length
                if NSMaxRange(range) <= lost.anchor {
                    lost.anchor += delta
                } else if range.location < lost.anchor {
                    lost.anchor = range.location
                }
                lostStart = lost
            }
            guard range.length > 0, storage.length > 0 else { return }
            let line = storage.paragraphRange(for: NSRange(location: min(range.location, storage.length - 1), length: 0))
            guard let number = ListEditing.orderedNumber(Self.line(storage, line)),
                  Self.isFirstItem(storage, line) else { return }
            lostStart = LostStart(number: number, anchor: line.location)
        }

        /// **첫 항목의 번호를 손으로 바꿨다** (195) — 바뀐 뒤(`textViewDidChange`)에 아래 번호를 따라오게 한다.
        private var pendingFollow: Int?

        /// 첫 항목의 번호를 `1.` → `5.` 로 고치면 **그 자리에서** 아래가 `6. · 7.` 로 따라온다 (195, 빌드 67 · 4~5번).
        ///
        /// 예전에는 치는 동안 번호를 안 건드려(106) `5. 가 · 2. 다` 로 남았다가, 뒤에 **엔터 · 들여쓰기 같은 다른
        /// 일**을 할 때 느닷없이 `6.` 으로 바뀌었다 — 원인과 결과가 떨어져 있었다. 읽기 화면은 처음부터 `5 · 6` 으로
        /// 보여 준다(마크다운은 첫 번호만 본다). 그래서 **첫 항목**의 번호가 바뀐 순간에만 맞춘다. 가운데 항목에 손으로
        /// 친 번호는 여전히 그대로 둔다(106) — 첫 항목이 아니면 여기에 안 걸린다.
        private func noteStartEdit(in textView: UITextView, range: NSRange, replacement: String) {
            let storage = textView.textStorage.string as NSString
            guard storage.length > 0, !replacement.contains("\n"), NSMaxRange(range) <= storage.length else { return }
            let line = storage.paragraphRange(for: NSRange(location: min(range.location, storage.length - 1), length: 0))
            var body = line
            if body.length > 0, storage.character(at: NSMaxRange(body) - 1) == 0x0A { body.length -= 1 }
            // 한 줄 안의 고침만 — 줄바꿈을 지우거나 넣는 것은 104 의 몫이다.
            guard range.location >= body.location, NSMaxRange(range) <= NSMaxRange(body) else { return }
            let before = storage.substring(with: body)
            let after = (before as NSString).replacingCharacters(
                in: NSRange(location: range.location - body.location, length: range.length), with: replacement)
            guard let number = ListEditing.orderedNumber(after), number != ListEditing.orderedNumber(before),
                  Self.isFirstItem(storage, line) else { return }
            pendingFollow = body.location
        }

        /// 이 줄이 **번호 목록의 첫 항목**인가 — 위로 (빈 줄을 건너) **번호 항목**이 없다 (281 — 빈 줄은 몇 줄이든).
        /// 글머리표 · 글줄은 번호를 끊으므로 그 밑의 `1.` 은 첫 항목이다 (284, 빌드 129 15번 — 위에 `- 사과` 가 있어 첫 항목으로 안 봐서
        /// 첫 항목을 글머리표로 바꿔도 아래가 1 부터가 안 됐다). 글에 이어지는 줄(198)은 항목으로 치지 않는다 — `listRun` 과 같은 판정.
        /// 첫 항목을 지울 때 번호 적어 두기(192) · 첫 번호를 손으로 고칠 때(195) · 목록 모양 바꾸기 · 마커를 뗀 뒤 번호 넘기기가 다 이 잣대를 쓴다.
        private static func isFirstItem(_ text: NSString, _ paragraph: NSRange) -> Bool {
            let width = leadingWidth(line(text, paragraph))
            var at = paragraph.location
            // 363 — 윗항목 밑의 설명 줄과 딸린 (더 깊은) 항목은 건너뛴다. 예전에는 바로 윗줄이 설명이면 가운데 항목도 첫 항목으로 봤다.
            while at > 0, let above = nonBlankLine(text, above: at) {
                let string = line(text, above)
                if isItemLine(text, above) {
                    if leadingWidth(string) <= width {
                        if continuesText(text, above) { return true }
                        return LineStyler.style(paragraph: string).block != .orderedItem
                    }
                } else if ListEditing.endsList(string, afterBlank: followsBlank(text, above)) {
                    return true
                }
                at = above.location
            }
            return true
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange,
                      replacementText text: String) -> Bool {
            isComposing = textView.markedTextRange != nil
            // **글 밖의 자리는 손대지 않는다** (285). 빌드 128 의 충돌 원인은 이것이 아니었다(`continueList` 가 글을 바꾼 뒤
            // 옛 범위로 읽은 것) — 그래도 들어오는 값을 믿지 않는 울타리로 둔다. 보통 글 상자처럼 시스템에 맡긴다.
            let length = (textView.textStorage.string as NSString).length
            guard range.location >= 0, range.length >= 0, NSMaxRange(range) <= length else { return true }
            if !isRenumbering {
                noteListEdit(in: textView, range: range, replacement: text)
                noteStartEdit(in: textView, range: range, replacement: text)
            }
            // **줄이 없어졌나.** 지워진 자리에 줄바꿈이 끼어 있으면 항목 하나가 사라진
            // 것이다 — 아래 번호가 어긋난다. 바뀐 뒤(`textViewDidChange`)에 맞춘다.
            // **커서가 줄을 떠날 때마다 맞추지 않는다** — 그러면 `6.` 다음에 손으로 친
            // `5.` 까지 `7.` 로 덮는다 (빌드 32 · 7번, 사용자). 손으로 친 번호는 그대로 둔다.
            if range.length > 0, !isRenumbering {
                let storage = textView.textStorage.string as NSString
                if NSMaxRange(range) <= storage.length,
                   storage.substring(with: range).contains("\n") {
                    pendingRenumber = range.location
                }
            }
            // 조합 중의 줄바꿈은 건드리지 않는다 — 조합을 끊는다.
            if text == "\n", !isComposing, continueList(in: textView, at: range) {
                return false
            }
            // **글 맨 앞에서 지우기 — 마커를 뗀다** (280). 한 글자 지우기만 (고른 글을 지우는 것은 그대로).
            if text.isEmpty, range.length == 1, !isComposing, !isRenumbering, unlistOnBackspace(in: textView, at: range) {
                return false
            }
            // 빈칸은 **키보드가 넣는다** (217) — 가로채면 마침표 단축키 · 영어 자동 수정이 깨진다. 아래 `되돌리기` 메모.
            return true
        }

        // MARK: 되돌리기 (53 → 217)
        //
        // **되돌리기는 아이폰 기본을 따른다** (2026-10-06 사용자 결정 — *마침표 유지*). 빌드 16~81 은 빈칸을 앱이 직접 넣어
        // 되돌리기를 낱말 단위로 끊었는데(53), 그 길이 키보드의 *방금 빈칸을 쳤다* 기억을 지워 스페이스 두 번 → 마침표가 안 됐다 (217).
        // UIKit 은 쉬지 않고 친 글을 **맨 위 타이핑 기록에 이어 붙여** 묶는다 — 되돌리기 모음을 닫았다 여는 것(빌드 82)으로는
        // 안 끊긴다 (빌드 82 · 4번). 끊으려면 기록 하나를 따로 올려야 하고, 그것이 곧 키보드의 기억을 지운다. 두 기능이 한 손잡이다.
        // 둘 다 가지려면 되돌리기를 앱이 직접 관리해야 한다 — 한글 조합 중의 고침까지 기록하는 일이라 186~190 과 같은 땅이다 (뺐다).

        /// **목록에서 줄바꿈** — 아이폰 메모처럼. 규칙은 Core 의 `ListEditing` 이 정한다.
        /// 여기서는 그 결과를 넣고 커서를 옮기기만 한다. `replace(_:withText:)` 를
        /// 쓰므로 되돌리기에도 한 번의 편집으로 남는다.
        private func continueList(in textView: UITextView, at range: NSRange) -> Bool {
            let text = textView.textStorage.string as NSString
            guard range.location <= text.length else { return false }
            let paragraph = text.paragraphRange(for: NSRange(location: range.location, length: 0))
            guard NSMaxRange(paragraph) <= text.length else { return false }     // 285 — 글 밖이면 보통 줄바꿈
            var line = paragraph
            if line.length > 0, text.character(at: NSMaxRange(line) - 1) == 0x0A { line.length -= 1 }
            // **글에 이어지는 줄은 목록이 아니다** (198, 빌드 69 · 11번) — `가나다` 밑의 `2. 나` 에서 엔터를 쳐도 `3. ` 을
            // 잇지 않는다. 표준이 그 줄을 같은 문단의 글로 읽는다 (화면도 보통 글로 칠한다).
            if Self.continuesText(text, paragraph) { return false }

            // **빈 항목에서 나올 때 얕은 위 줄까지** 간다 (141 뒷이야기). 단계의 너비는
            // 부모의 마커에 따라 다르므로 빈칸 둘로는 어느 단계에도 못 선다.
            let here = Self.leadingWidth(text.substring(with: line))
            let shallower = Self.line(text, above: paragraph.location, shallowerThan: here)
            // **커서가 줄의 어디에 있는지 넘긴다** (278) — 마커 앞이면 `nil` 이 와서 보통 줄바꿈(줄이 통째로 내려간다),
            // 마커 안이면 글 바로 앞에 넣으라는 `insertAt` 이 온다.
            let caret = range.location - line.location
            guard let action = ListEditing.returnPressed(in: text.substring(with: line), caret: caret,
                                                         outdentingTo: shallower) else {
                return false
            }
            switch action {
            case .insert(let marker):
                // 367 — 딸린 줄이 설 칸은 **글을 바꾸기 전에** 셈해 둔다 (285).
                let adopted = range.length == 0 ? adoptedChildren(in: text, line: line, marker: marker) : nil
                guard let target = textRange(textView, range) else { return false }
                textView.replace(target, withText: marker)
                textView.selectedRange = NSRange(location: range.location + (marker as NSString).length, length: 0)
                moveAdopted(adopted, in: textView, pushedBy: (marker as NSString).length)
            case .insertAt(let offset, let marker):
                // 고른 글이 있으면 그 글을 바꾸는 것이 먼저다 — 시스템에 맡긴다.
                guard range.length == 0 else { return false }
                let adopted = adoptedChildren(in: text, line: line, marker: marker)
                guard let target = textRange(textView, NSRange(location: line.location + offset, length: 0)) else { return false }
                textView.replace(target, withText: marker)
                textView.selectedRange = NSRange(location: line.location + offset + (marker as NSString).length, length: 0)
                moveAdopted(adopted, in: textView, pushedBy: (marker as NSString).length)
            case .replacePrefix(let length, let replacement):
                // 겹친 항목이 한 단계 나오는 것은 내어쓰기와 같은 일이다 (364) — 딸린 줄 · 뒤 형제까지 같은 셈으로.
                if !replacement.isEmpty, moveItems(in: textView, picked: line, selection: range, deeper: false) { return true }
                // 딸린 줄이 있는 맨 바깥 항목 — 마커를 떼며 딸린 줄도 제 칸으로 (367).
                if replacement.isEmpty, releaseItem(in: textView, line: line, width: here) { return true }
                let prefix = NSRange(location: line.location, length: min(length, line.length))
                // **글을 바꾸기 전에 읽는다** (285, 빌드 126 · 128 아이패드 충돌). `text` 는 저장소의 **살아 있는** 문자열이라
                // `replace` 뒤에는 옛 범위가 글 밖일 수 있다 — 문서 끝의 빈 항목에서 엔터를 치면 마커를 뗀 만큼 글이 줄어
                // `substring` 이 `NSRangeException` 으로 죽었다. 바꾼 뒤에 필요한 값은 다시 받는다 (`renumberAfterUnlist`).
                let number = ListEditing.orderedNumber(text.substring(with: line))
                guard let target = textRange(textView, prefix) else { return false }
                textView.replace(target, withText: replacement)
                textView.selectedRange = NSRange(location: line.location + (replacement as NSString).length, length: 0)
                if replacement.isEmpty {
                    // 마커를 뗐다 — 뗀 줄은 목록이 아니므로 아래 줄에서 맞춘다 (283). 첫 항목이었으면 아래가 1 부터 (192).
                    renumberAfterUnlist(in: textView, lineWidth: here, number: number)
                    lostStart = nil
                    keepCaretVisible(textView)
                    reportEdit(textView.text)
                    return true
                }
            }
            // 가운데에 끼워 넣었으면 아래 번호들이 어긋난다 — 여기서 맞춘다 (104).
            renumberList(around: textView.selectedRange.location, in: textView)
            keepCaretVisible(textView)
            reportEdit(textView.text)
            return true
        }

        /// **글 맨 앞에서 지우기 — 마커를 뗀다** (280, 2026-10-26 번호 점검). 아이폰 메모처럼: 항목 글의 첫 글자 앞에서 지우기를
        /// 누르면 글자 대신 번호 · 글머리표가 없어지고, 겹친 항목이면 한 단계 나온다 (빈 항목에서 엔터와 같은 셈 — `ListEditing.unlist`).
        /// 예전에는 마커 뒤 빈칸만 지워져 `2.나` 가 남았다 — 표준은 그 줄을 윗글에 이어지는 글로 읽어 읽기 화면에 `1. 가 2.나` 로 붙었다.
        ///
        /// 맨 바깥 항목을 뗐으면 **아래 항목은 그 번호부터** (192 와 같은 셈 — 첫 항목이면 1, 가운데면 그 번호. 뗀 줄은 윗항목에
        /// 이어지는 글이라 읽기 화면은 번호를 이어 센다). 아래 줄이 더 깊으면(뗀 항목의 자식) 번호를 넘기지 않는다 — 그 목록의 첫 항목이 된다.
        private func unlistOnBackspace(in textView: UITextView, at range: NSRange) -> Bool {
            let text = textView.textStorage.string as NSString
            guard range.location < text.length else { return false }
            let paragraph = text.paragraphRange(for: NSRange(location: range.location, length: 0))
            guard NSMaxRange(paragraph) <= text.length else { return false }     // 285
            var line = paragraph
            if line.length > 0, text.character(at: NSMaxRange(line) - 1) == 0x0A { line.length -= 1 }
            if Self.continuesText(text, paragraph) { return false }
            let string = text.substring(with: line)
            let here = Self.leadingWidth(string)
            let shallower = Self.line(text, above: paragraph.location, shallowerThan: here)
            // 지우기는 커서 바로 앞 한 글자 — 커서는 `range` 의 끝이다.
            guard case .replacePrefix(let length, let replacement)? =
                    ListEditing.backspacePressed(in: string, caret: NSMaxRange(range) - line.location, outdentingTo: shallower),
                  let target = textRange(textView, NSRange(location: line.location, length: min(length, line.length))) else { return false }
            if !replacement.isEmpty {
                let caret = NSRange(location: NSMaxRange(range), length: 0)
                if moveItems(in: textView, picked: line, selection: caret, deeper: false) { return true }
            }
            if replacement.isEmpty, releaseItem(in: textView, line: line, width: here) { return true }     // 367
            let number = replacement.isEmpty ? ListEditing.orderedNumber(string) : nil
            textView.replace(target, withText: replacement)
            textView.selectedRange = NSRange(location: line.location + (replacement as NSString).length, length: 0)

            renumberAfterUnlist(in: textView, lineWidth: here, number: number)
            lostStart = nil
            keepCaretVisible(textView)
            reportEdit(textView.text)
            return true
        }

        /// **마커를 뗀 뒤 번호 맞추기** (280 · 283) — 지우기와 빈 항목에서 엔터가 같이 쓴다. 뗀 줄은 더는 목록이 아니므로
        /// **아래의 빈 줄 아닌 첫 줄**에서 목록을 찾는다 (커서 줄에서 찾으면 아무것도 안 맞춘다 — 가운데 빈 항목에서 엔터로 나오면 아래 번호가 남았다).
        ///
        /// `number` — 뗀 항목이 맨 바깥 번호 항목이었으면 그 번호. **아래 목록이 따로 시작할 때만** 그 번호부터 (192 와 같은 셈 —
        /// 첫 항목이면 1 · 가운데 글줄이 남았으면 그 번호). 뗀 줄이 **빈 줄**이면 아래 목록은 위 목록과 한 묶음이라(281) 번호가 저절로
        /// 이어진다 — 그때 번호를 넘기면 **위 목록의 첫 항목이 그 번호로 바뀐다** (283, 빌드 125 사용자 녹화 — 마지막 빈 항목 `9. ` 을
        /// 지웠더니 몇 줄 아래 `- 사과` 를 기준으로 잡은 묶음이 위까지 이어져 `1. 가` 가 `9. 가` 로). 묶음이 아래 줄에서 시작할 때만 넘긴다.
        /// 아래 줄이 더 깊으면(뗀 항목의 자식) 넘기지 않는다 — 그 목록의 첫 항목이 된다.
        /// `fallback` — 아래에서 목록을 못 찾았을 때 대신 맞출 자리 (367). 뗀 항목의 설명 문단이 목록을 끊으면 그 뒤로 나온 자식들이 여기다.
        private func renumberAfterUnlist(in textView: UITextView, lineWidth here: Int, number: Int?, fallback: Int? = nil) {
            let text = textView.textStorage.string as NSString
            var anchor = textView.selectedRange.location
            var start: Int?
            var from: Int?
            if text.length > 0 {
                let caretLine = text.paragraphRange(for: NSRange(location: min(anchor, text.length - 1), length: 0))
                let below = Self.isItemLine(text, caretLine) ? nil : Self.nextItem(text, from: NSMaxRange(caretLine))
                if below == nil, !Self.isItemLine(text, caretLine), let fallback { anchor = min(fallback, text.length - 1) }
                if let below {
                    anchor = below.location
                    if let number, listRun(in: text, around: below.location, seedMayContinue: true) != nil,
                       Self.leadingWidth(Self.line(text, below)) <= here {
                        // **아래 목록이 위 목록과 한 묶음인가** (284, 빌드 126 사용자 — 위에 `- 사과` 가 있는 노트에서 첫 항목을 떼도
                        // 아래가 1 부터가 안 됐다). 빈 줄을 건너 위로 올라가 만나는 첫 줄이 **번호 항목**이면 한 묶음 — 번호가 저절로
                        // 이어진다(283). 글머리표거나 묶음의 시작이면 **따로 시작하는 목록** — 그 줄부터 뗀 번호로 (`from`).
                        // 같은 잣대 하나 — `isFirstItem` (284). 아래 줄이 번호 목록의 첫 항목이면 따로 시작하는 목록이다.
                        if Self.isFirstItem(text, below) {
                            start = number
                            from = below.location
                            // **뗀 줄에 글이 남아 빈 줄 없이 이어지면 1 부터** (367). 표준에서 문단을 끊고 시작할 수 있는 번호 목록은
                            // 1 로 시작하는 것뿐이다 — `9.` 로 두면 아래 목록이 통째로 윗글에 이어지는 글이 됐다.
                            let gap = NSRange(location: caretLine.location, length: below.location - caretLine.location)
                            let joined = text.substring(with: gap).components(separatedBy: "\n").dropLast()
                            if joined.allSatisfy({ !$0.trimmingCharacters(in: .whitespaces).isEmpty }) { start = 1 }
                        }
                    }
                }
            }
            renumberList(around: anchor, in: textView, start: start, from: from, seedMayContinue: start != nil)
        }

        // MARK: 엔터 · 마커 떼기 뒤의 딸린 줄 (367)

        /// 바꿔 넣을 딸린 줄 — 옛 글에서의 범위와 새 글.
        private struct Rehomed {
            var range: NSRange
            var text: String
            /// 칸이 바뀐 첫 항목이 새 글에서 시작하는 자리 (바꿔 넣은 글 안에서).
            var kid: Int?
        }

        /// 덩이의 줄 가운데 달라진 것만 추린다 — `top` 은 반드시 넣을 첫 줄(없으면 처음 달라진 줄).
        private func rehomed(_ moved: [String], from lines: [String], run: NSRange, top forced: Int? = nil) -> Rehomed? {
            guard moved.count == lines.count,
                  let changed = lines.indices.first(where: { lines[$0] != moved[$0] }),
                  let bottom = lines.indices.last(where: { lines[$0] != moved[$0] }) else { return nil }
            let top = min(forced ?? changed, changed)
            let from = run.location + ListEditing.offset(ofLine: top, in: lines)
            let to = run.location + ListEditing.offset(ofLine: bottom, in: lines) + lines[bottom].utf16.count
            var kid: Int?
            if let row = (top...bottom).first(where: { $0 > top && lines[$0] != moved[$0] && ListEditing.isItem(moved[$0]) }) {
                kid = ListEditing.offset(ofLine: row, in: moved) - ListEditing.offset(ofLine: top, in: moved)
            }
            return Rehomed(range: NSRange(location: from, length: to - from),
                           text: moved[top...bottom].joined(separator: "\n"), kid: kid)
        }

        /// **엔터로 새 항목이 끼어들 때 딸린 줄이 설 칸** (367) — `9. ` 끝에서 엔터를 치면 새 항목은 `10. ` 이라 글 칸이 한 칸 밀린다.
        /// 규칙은 Core 의 `ListEditing.adopt`. 옮길 것이 없으면 `nil`.
        private func adoptedChildren(in text: NSString, line: NSRange, marker: String) -> Rehomed? {
            guard text.length > 0, let run = listRun(in: text, around: line.location) else { return nil }
            let lines = text.substring(with: run).components(separatedBy: "\n")
            let row = Self.line(atUTF16: line.location, in: text) - Self.line(atUTF16: run.location, in: text)
            guard lines.indices.contains(row),
                  let moved = ListEditing.adopt(lines: lines, row: row, marker: String(marker.drop { $0 == "\n" })) else { return nil }
            return rehomed(moved, from: lines, run: run)
        }

        /// 셈해 둔 딸린 줄을 바꿔 넣는다. 딸린 줄은 커서 아래에 있다 — 방금 넣은 마커 길이만큼 밀려 있고, 커서는 그대로다.
        private func moveAdopted(_ adopted: Rehomed?, in textView: UITextView, pushedBy length: Int) {
            guard var range = adopted?.range, let replacement = adopted?.text else { return }
            range.location += length
            guard NSMaxRange(range) <= (textView.textStorage.string as NSString).length,
                  let target = textRange(textView, range) else { return }
            let caret = textView.selectedRange
            textView.replace(target, withText: replacement)
            textView.selectedRange = caret
        }

        /// **딸린 줄이 있는 맨 바깥 항목의 마커를 뗀다** (367) — 마커와 딸린 줄의 칸을 한 번에 바꾸고 번호를 맞춘다.
        /// 규칙은 Core 의 `ListEditing.release`. 딸린 줄이 없으면 `false` — 부른 쪽이 예전대로 마커만 뗀다.
        private func releaseItem(in textView: UITextView, line: NSRange, width here: Int) -> Bool {
            let text = textView.textStorage.string as NSString
            guard text.length > 0, let run = listRun(in: text, around: line.location) else { return false }
            let lines = text.substring(with: run).components(separatedBy: "\n")
            let row = Self.line(atUTF16: line.location, in: text) - Self.line(atUTF16: run.location, in: text)
            guard lines.indices.contains(row),
                  let moved = ListEditing.release(lines: lines, row: row),
                  let freed = rehomed(moved, from: lines, run: run, top: row),
                  freed.range.location == line.location,
                  let target = textRange(textView, freed.range) else { return false }
            let number = ListEditing.orderedNumber(lines[row])
            textView.replace(target, withText: freed.text)
            textView.selectedRange = NSRange(location: line.location, length: 0)
            renumberAfterUnlist(in: textView, lineWidth: here, number: number, fallback: freed.kid.map { line.location + $0 })
            lostStart = nil
            keepCaretVisible(textView)
            reportEdit(textView.text)
            return true
        }

        /// **번호 목록을 1 · 2 · 3 으로 맞춘다** (104, 사용자 요청).
        ///
        /// 규칙은 Core 의 `ListEditing.renumber` 가 정하고 여기서는 **숫자만** 바꿔 넣는다.
        /// 줄 전체를 갈아 끼우지 않으므로 커서와 되돌리기가 덜 흔들린다. 뒤에서부터 넣어
        /// 앞의 자리가 밀리지 않게 한다.
        /// `from` — 묶음을 **이 자리부터**만 맞춘다 (284). 빈 줄을 건너 묶음이 위 목록까지 이어져도(281) `start` 는 이 줄에 걸려야 한다 —
        /// 글머리표 · 글줄로 끊긴 뒤 새로 시작하는 목록에 뗀 번호를 넘길 때. 없으면 묶음 전체.
        /// `seedMayContinue` — 씨앗 줄이 **글에 이어지는 줄로 보여도** 목록으로 받는다 (284, 빌드 130 15번). `1. 가` 를 보통 글로 풀면 표준은 바로 밑의
        /// `2. 나` 를 문단 `가` 에 이어지는 글로 읽는다(1 로 시작하는 목록만 문단을 끊는다) — 그래서 묶음을 못 잡고 번호를 못 넘겼다.
        /// 번호를 1 로 고쳐야 비로소 목록이 되니, 번호를 넘길 때만은 그 줄을 씨앗으로 받는다.
        private func renumberList(around location: Int, in textView: UITextView, start: Int? = nil, from: Int? = nil,
                                  seedMayContinue: Bool = false) {
            guard !isRenumbering, !isComposing, textView.markedTextRange == nil else { return }
            let text = textView.textStorage.string as NSString
            guard text.length > 0, var run = listRun(in: text, around: location, seedMayContinue: seedMayContinue) else { return }
            if let from, from > run.location, from < NSMaxRange(run) {
                run = NSRange(location: from, length: NSMaxRange(run) - from)
            }
            let fixes = ListEditing.renumber(text.substring(with: run), start: start)
            guard !fixes.isEmpty else { return }

            isRenumbering = true
            defer { isRenumbering = false }
            var caret = textView.selectedRange.location
            for fix in fixes.reversed() {
                let range = NSRange(location: run.location + fix.start, length: fix.length)
                guard NSMaxRange(range) <= text.length, let target = textRange(textView, range) else { continue }
                textView.replace(target, withText: fix.number)
                if range.location < caret { caret += (fix.number as NSString).length - fix.length }
            }
            let length = (textView.textStorage.string as NSString).length
            textView.selectedRange = NSRange(location: max(0, min(caret, length)), length: 0)
        }

        /// **줄이 없어진 뒤 번호를 맞춘다** (104 → 192).
        ///
        /// 지운 자리의 줄이 목록이 아니면(제목 끝에서 빈 줄을 지웠다 — 첫 항목을 한 글자씩 지운 마지막 걸음)
        /// **바로 아래 줄**에서 목록을 찾는다. 예전에는 거기서 멈춰 아래 목록을 못 봤다. 적어 둔 첫 번호가 있고
        /// 이 목록이 그 자리에서(사이에 빈 줄만 두고) 시작하면 그 번호로 시작한다.
        private func renumberAfterRemoval(at location: Int, in textView: UITextView) {
            let text = textView.textStorage.string as NSString
            defer { lostStart = nil }
            guard text.length > 0 else { return }
            var at = min(max(location, 0), text.length - 1)
            let line = text.paragraphRange(for: NSRange(location: at, length: 0))
            if !Self.isItemLine(text, line), NSMaxRange(line) < text.length {
                at = NSMaxRange(line)
                // 지운 항목의 설명 줄이 남았으면 그 아래 항목에서 (363).
                let next = text.paragraphRange(for: NSRange(location: at, length: 0))
                if !Self.isBlankLine(text, next), let item = Self.nextItem(text, from: at) { at = item.location }
            }
            var start: Int?
            if let lost = lostStart, let run = listRun(in: text, around: at), lost.anchor <= run.location {
                let gap = NSRange(location: lost.anchor, length: run.location - lost.anchor)
                if NSMaxRange(gap) <= text.length,
                   text.substring(with: gap).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    start = lost.number
                }
            }
            renumberList(around: at, in: textView, start: start)
        }

        /// 커서가 있는 줄을 둘러싼 **목록 한 덩이**. 목록 줄이 아니면 `nil`.
        /// 빈 줄 · 항목 밑의 설명 줄은 목록을 끊지 않는다 (281 · 363). 어디서 끊기는지는 Core 의 `ListEditing.span` 이 정하고,
        /// 여기서는 그 셈에 줄 만큼만 위아래 줄을 모은다.
        private func listRun(in text: NSString, around location: Int, seedMayContinue: Bool = false) -> NSRange? {
            let seed = text.paragraphRange(for: NSRange(location: min(location, text.length - 1), length: 0))
            // **글에 이어지는 줄은 목록이 아니다** (198, 빌드 70 · 2번) — `가나다` 밑의 `2. 나` 를 목록에 넣으면 빈 줄 아래
            // 새로 친 `1. 가` 가 그 뒤를 이어 `3.` 이 됐다. 읽기 화면은 `2. 나` 를 글로, `1. 가` 를 새 목록의 첫 항목으로 그린다.
            guard Self.isItemLine(text, seed), seedMayContinue || !Self.continuesText(text, seed) else { return nil }

            var above: [NSRange] = []
            var at = seed.location
            while at > 0 {
                let previous = text.paragraphRange(for: NSRange(location: at - 1, length: 0))
                let string = Self.line(text, previous)
                if ListEditing.endsList(string, afterBlank: false) { break }
                above.append(previous)
                at = previous.location
                if ListEditing.endsList(string, afterBlank: Self.followsBlank(text, previous)) { break }
            }
            var paragraphs = Array(above.reversed())
            let index = paragraphs.count
            paragraphs.append(seed)
            var end = NSMaxRange(seed)
            var afterBlank = false
            while end < text.length {
                let next = text.paragraphRange(for: NSRange(location: end, length: 0))
                if NSMaxRange(next) <= end || ListEditing.endsList(Self.line(text, next), afterBlank: afterBlank) { break }
                afterBlank = Self.isBlankLine(text, next)
                paragraphs.append(next)
                end = NSMaxRange(next)
            }
            let lines = paragraphs.map { Self.line(text, $0) }
            guard let span = ListEditing.span(around: index, in: lines, seedMayContinue: seedMayContinue) else { return nil }
            let start = paragraphs[span.lowerBound].location
            return NSRange(location: start, length: NSMaxRange(paragraphs[span.upperBound - 1]) - start)
        }

        /// 이 문단 바로 위가 빈 줄(또는 글의 처음)인가.
        private static func followsBlank(_ text: NSString, _ paragraph: NSRange) -> Bool {
            guard paragraph.location > 0 else { return true }
            return isBlankLine(text, text.paragraphRange(for: NSRange(location: paragraph.location - 1, length: 0)))
        }

        /// `location` 부터 아래로 **같은 목록 안에서** 만나는 첫 항목 줄 (363) — 빈 줄 · 설명 줄은 건너뛴다. 없으면 `nil`.
        private static func nextItem(_ text: NSString, from location: Int) -> NSRange? {
            var at = location
            while at < text.length {
                let paragraph = text.paragraphRange(for: NSRange(location: at, length: 0))
                if isItemLine(text, paragraph) { return paragraph }
                if ListEditing.endsList(line(text, paragraph), afterBlank: followsBlank(text, paragraph)) { return nil }
                guard NSMaxRange(paragraph) > at else { return nil }
                at = NSMaxRange(paragraph)
            }
            return nil
        }

        /// `location` 위로 올라가며 만나는 **빈 줄이 아닌 첫 문단**의 범위 (281). 없으면 `nil`.
        private static func nonBlankLine(_ text: NSString, above location: Int) -> NSRange? {
            var at = location
            while at > 0 {
                let paragraph = text.paragraphRange(for: NSRange(location: at - 1, length: 0))
                if !isBlankLine(text, paragraph) { return paragraph }
                at = paragraph.location
            }
            return nil
        }

        /// 이 줄이 **앞 글에 이어지는 줄**인가 (198) — 위로 빈 줄까지 모아 `BlockContext.roles` 에 묻는다.
        /// **코드 울타리 안의 줄**도 목록 항목이 아니다 (200) — 엔터가 `- ` 를 잇거나 번호를 다시 매기지 않는다.
        private static func continuesText(_ text: NSString, _ paragraph: NSRange) -> Bool {
            var lines = [line(text, paragraph)]
            var at = paragraph.location
            while at > 0, lines.count < 200 {
                let above = text.paragraphRange(for: NSRange(location: at - 1, length: 0))
                guard above.location < at else { break }
                let string = line(text, above)
                if string.trimmingCharacters(in: .whitespaces).isEmpty {
                    // **빈 줄 너머가 목록 항목이나 들여쓴 줄이면 같은 목록 안** — 거기까지 모은다 (282, 2026-10-26 코드 재점검).
                    // 예전에는 빈 줄에서 끊어 `1. 가 · 빈 줄 · ␣␣␣설명 · 2. 나` 의 `2. 나` 를 (열린 목록을 못 본 채) 이어지는 글로 봤다 —
                    // 화면(`MarkdownStyler` 는 전체 문맥)은 항목으로 칠하는데 엔터만 번호를 안 이었다. 빈 줄 너머가 보통 글이면 목록이 닫힌 것이라 거기서 끊는다.
                    guard let beyond = nonBlankLine(text, above: above.location),
                          isItemLine(text, beyond) || leadingWidth(line(text, beyond)) > 0 else { break }
                    lines.insert("", at: 0)
                    at = above.location
                    continue
                }
                lines.insert(string, at: 0)
                at = above.location
            }
            let role = BlockContext.roles(of: lines).last
            return role == .continuation || role == .code
        }

        private static func line(_ text: NSString, _ paragraph: NSRange) -> String {
            var line = paragraph
            if line.length > 0, text.character(at: NSMaxRange(line) - 1) == 0x0A { line.length -= 1 }
            return text.substring(with: line)
        }

        /// 이 자리 위로 올라가며 만나는 **빈 줄이 아닌 첫 줄** (139 · 141). 없으면 `nil`.
        ///
        /// **빈 줄을 건너뛴다** (141). 항목 사이에 빈 줄을 두는 사람이 많은데, 바로 위
        /// 줄만 보면 그 빈 줄에 걸려 부모를 못 찾았다 — `10. ` 부모 밑으로 들어가지
        /// 못하고 겹치지 않은 목록이 저장됐다.
        private static func line(_ text: NSString, above location: Int) -> String? {
            var at = location
            while at > 0 {
                let paragraph = text.paragraphRange(for: NSRange(location: at - 1, length: 0))
                let candidate = line(text, paragraph)
                if !candidate.trimmingCharacters(in: .whitespaces).isEmpty { return candidate }
                if paragraph.location == 0 { return nil }
                at = paragraph.location
            }
            return nil
        }

        /// 이 자리 위로 올라가며 만나는 **더 얕은 첫 줄** (139). 내어쓰기가 여기까지 나온다.
        private static func line(_ text: NSString, above location: Int,
                                 shallowerThan width: Int) -> String? {
            var at = location
            while at > 0 {
                let paragraph = text.paragraphRange(for: NSRange(location: at - 1, length: 0))
                let candidate = line(text, paragraph)
                if !candidate.trimmingCharacters(in: .whitespaces).isEmpty,
                   leadingWidth(candidate) < width {
                    return candidate
                }
                if paragraph.location == 0 { return nil }
                at = paragraph.location
            }
            return nil
        }

        /// 줄 앞의 빈칸 너비 (탭은 네 칸) — `ListEditing` 과 같은 셈.
        static func leadingWidth(_ line: String) -> Int {
            line.prefix { $0 == " " || $0 == "\t" }.reduce(0) { $0 + ($1 == "\t" ? 4 : 1) }
        }

        private static func isItemLine(_ text: NSString, _ paragraph: NSRange) -> Bool {
            ListEditing.returnPressed(in: line(text, paragraph)) != nil
                || LineStyler.style(paragraph: line(text, paragraph)).block == .orderedItem
        }

        private static func isBlankLine(_ text: NSString, _ paragraph: NSRange) -> Bool {
            line(text, paragraph).trimmingCharacters(in: .whitespaces).isEmpty
        }

        /// **탭 · 시프트 탭으로 들여쓰기** (빌드 29 · 1번). 규칙은 Core 의 `ListEditing` 이
        /// 정하고 여기서는 고른 줄들을 바꿔 넣기만 한다. `replace(_:withText:)` 를 쓰므로
        /// 되돌리기에 한 번의 편집으로 남는다 (53 과 같은 까닭).
        func shiftIndent(_ deeper: Bool) {
            guard let view else { return }
            commitComposition(view)
            let text = view.textStorage.string as NSString
            let selection = view.selectedRange
            guard text.length > 0 else { return }

            // 글 끝에 선 커서까지 안전하게 (다른 곳과 같은 죔쇠).
            let start = min(selection.location, text.length - 1)
            let clamped = NSRange(location: start, length: min(selection.length, text.length - start))
            var block = text.paragraphRange(for: clamped)
            if block.length > 0, text.character(at: NSMaxRange(block) - 1) == 0x0A { block.length -= 1 }
            // **목록이면 Core 가 한다** (`ListEditing.move` · 362 ~ 366) — 딸린 줄 · 뒤 형제 · 번호까지 한 번에 정해 온다.
            if moveItems(in: view, picked: block, selection: selection, deeper: deeper) { return }
            if firstItemRun(in: text, picked: block) != nil { return }      // 목록인데 갈 데가 없다 — 아무 일도 없다

            let before = text.substring(with: block)
            let parent = Self.line(text, above: block.location)
            let shallower = Self.line(text, above: block.location, shallowerThan: Self.leadingWidth(before))
            guard let shifted = deeper
                    ? ListEditing.indent(before, under: parent)
                    : ListEditing.outdent(before, to: shallower) else {
                // 목록이 아니고 **고른 글이 없을 때만** 줄 맨 앞에 빈칸 둘 (190). 시프트 탭은 아무 일도 없다.
                // 예전에는 여기서 **고른 글을 빈칸 둘로 바꿨다** — 표를 넣으면 `제목 1` 이 골라진 채라
                // 곧바로 들여쓰기를 누르면 그 글이 사라졌다 (185, 빌드 60 · 2번).
                if deeper, selection.length == 0 { indentPlainLine(in: view, caret: selection.location) }
                return
            }
            guard let target = textRange(view, block) else { return }
            view.replace(target, withText: shifted.text)
            if selection.length == 0 {
                let moved = max(block.location, selection.location + shifted.firstLineDelta)
                view.selectedRange = NSRange(location: moved, length: 0)
            } else {
                view.selectedRange = NSRange(location: block.location,
                                             length: (shifted.text as NSString).length)
            }
            // **단계를 바꿨으면 번호를 다시 맞춘다** (129, 사용자 — 들여쓰기 뒤 번호가
            // 어긋났다). 들여쓰거나 내어쓰면 그 줄이 **다른 단계로 옮겨 가므로** 위아래
            // 번호가 다 어긋난다. 치는 중에는 안 건다(106) — 이것은 **손으로 시킨 구조
            // 변경**이라 그 자리에서 맞추는 것이 맞다.
            renumberList(around: view.selectedRange.location, in: view)
            keepCaretVisible(view)
            reportEdit(view.text)
        }

        /// 고른 줄들에서 **첫 항목 줄이 든 목록 덩이**. 항목이 없으면 `nil`.
        private func firstItemRun(in text: NSString, picked: NSRange) -> NSRange? {
            var at = picked.location
            repeat {
                guard at < text.length else { return nil }
                let paragraph = text.paragraphRange(for: NSRange(location: at, length: 0))
                if Self.isItemLine(text, paragraph), let run = listRun(in: text, around: paragraph.location) { return run }
                guard NSMaxRange(paragraph) > at else { return nil }
                at = NSMaxRange(paragraph)
            } while at < NSMaxRange(picked)
            return nil
        }

        /// **고른 항목들을 한 단계 옮긴다** (362 ~ 366). 규칙은 Core 의 `ListEditing.move` 가 정하고, 여기서는 **달라진 줄만**
        /// 한 번에 바꿔 넣고 커서를 옮긴다 — 되돌리기에 한 번의 편집으로 남는다. 옮긴 것이 없으면 `false`.
        private func moveItems(in view: UITextView, picked: NSRange, selection: NSRange, deeper: Bool) -> Bool {
            // `NSString` 다리는 저장소의 살아 있는 글일 수 있다 (285) — 바꾸기 전에 필요한 값을 다 셈해 둔다.
            let text = view.textStorage.string as NSString
            guard text.length > 0, let run = firstItemRun(in: text, picked: picked) else { return false }
            let lines = text.substring(with: run).components(separatedBy: "\n")
            let runLine = Self.line(atUTF16: run.location, in: text)
            let first = max(0, Self.line(atUTF16: picked.location, in: text) - runLine)
            let last = min(lines.count - 1, Self.line(atUTF16: NSMaxRange(picked), in: text) - runLine)
            guard last >= first,
                  let moved = ListEditing.move(lines: lines, first: first, count: last - first + 1, deeper: deeper),
                  moved.count == lines.count,
                  let top = lines.indices.first(where: { lines[$0] != moved[$0] }),
                  let bottom = lines.indices.last(where: { lines[$0] != moved[$0] }) else { return false }

            let from = run.location + ListEditing.offset(ofLine: top, in: lines)
            let to = run.location + ListEditing.offset(ofLine: bottom, in: lines) + lines[bottom].utf16.count
            var after = NSRange(location: 0, length: 0)
            if selection.length == 0 {
                // 줄 끝에서 잰 거리를 지킨다 — 앞 빈칸 · 번호가 달라져도 글 안의 자리는 그대로다.
                let row = min(max(0, Self.line(atUTF16: selection.location, in: text) - runLine), lines.count - 1)
                let tail = run.location + ListEditing.offset(ofLine: row, in: lines) + lines[row].utf16.count - selection.location
                let column = max(0, moved[row].utf16.count - max(0, tail))
                after.location = run.location + ListEditing.offset(ofLine: row, in: moved) + column
            } else {
                after.location = run.location + ListEditing.offset(ofLine: first, in: moved)
                let end = run.location + ListEditing.offset(ofLine: last, in: moved) + moved[last].utf16.count
                after.length = end - after.location
            }
            guard let target = textRange(view, NSRange(location: from, length: to - from)) else { return false }
            view.replace(target, withText: moved[top...bottom].joined(separator: "\n"))
            let length = (view.textStorage.string as NSString).length
            let safe = min(after.location, length)
            view.selectedRange = NSRange(location: safe, length: min(after.length, length - safe))
            lostStart = nil
            keepCaretVisible(view)
            reportEdit(view.text)
            return true
        }

        /// **목록이 아닌 줄의 들여쓰기 — 줄 맨 앞에 빈칸 둘** (190). 목록 들여쓰기와 같은 자리다.
        ///
        /// 91 부터 빌드 65 까지는 **커서 자리에** 빈칸 둘을 넣었다(탭 키처럼). 그러면 한글을 치던 중에는
        /// `가나다` 뒤에 빈칸이 서고, 다음 글자를 치면 `가나다  다가…` 가 됐다 (같은 자리 여섯 번 — 빌드 60~65).
        /// 진단 기록으로 안 것: 한글 키보드는 조합에 마킹을 안 쓰고, **커서 앞 글에서 빈칸을 건너뛴 마지막
        /// 글자**를 아직 조합 중인 글자로 이어 쓴다. 굵게(`**`) · 붙여넣기(낱말) · 표는 커서 앞이 빈칸이 아니라
        /// 멀쩡했고, 빈칸을 넣는 들여쓰기만 걸렸다. 앱이 키보드를 고칠 수는 없으니 **빈칸을 커서 앞에 두지 않는다** —
        /// 줄 맨 앞에 넣으면 커서 앞 글은 그대로라 키보드가 제 글자를 제자리에서 이어 간다.
        /// 넷이면 코드 상자가 되므로(CommonMark) **둘에서 멈춘다** — 두 번 눌러도 더 안 들어간다 (141 ① 의 천장과 같은 뜻).
        private func indentPlainLine(in textView: UITextView, caret: Int) {
            let text = textView.textStorage.string as NSString
            let safe = max(0, min(caret, text.length))
            let line = text.paragraphRange(for: NSRange(location: safe, length: 0))
            let content = text.substring(with: line)
            if content.hasPrefix("\t") { return }
            let leading = content.prefix { $0 == " " }.count
            // **위가 목록 항목이면 그 항목의 글 칸까지** (282, 빌드 132 확인 — 빈칸 둘로는 `1. ` 항목(글 칸 셋) 안에 못 들어가
            // 문단이 목록 밖으로 떨어지고, 그 밑의 `2.` 는 글을 끊지 못해 이어지는 글이 됐다). 빈 줄을 건너 만나는 첫 줄이 항목이면
            // 그 글 칸(`- ` 둘 · `1. ` 셋 · `10. ` 넷 · 겹친 항목은 더), 아니면 예전처럼 빈칸 둘 (넷이면 코드 상자 — 그래서 둘에서 멈춘다).
            var want = ListEditing.step.count
            if let parent = Self.line(text, above: line.location) {
                let style = LineStyler.style(paragraph: parent)
                if style.block == .listItem || style.block == .orderedItem { want = style.contentStart }
            }
            guard leading < want, let target = textRange(textView, NSRange(location: line.location, length: 0)) else { return }
            let pad = String(repeating: " ", count: want - leading)
            textView.replace(target, withText: pad)
            let shift = (pad as NSString).length
            textView.selectedRange = NSRange(location: safe + shift, length: 0)
            reportEdit(textView.text)
        }

        /// **커서를 눈에 보이는 자리로** (131, 사용자 — *엔터를 빠르게 치면 커서가 키보드
        /// 안으로 숨는다*).
        ///
        /// 우리가 **글을 직접 넣는 자리**(목록 이어 주기 · 들여쓰기 · 편집 도구)에서는
        /// `UITextView` 가 스스로 스크롤을 맞춰 주지 않는다. 사람이 친 글자는 맞춰 주지만,
        /// 코드가 넣은 글은 그 대상이 아니다 — 그래서 빠르게 줄바꿈을 이어 가면 커서가
        /// 키보드 뒤로 내려가 버렸다. **한 바퀴 뒤에** 맞춘다: 방금 바꾼 글의 배치가
        /// 끝나야 커서 자리가 참이다.
        private func keepCaretVisible(_ textView: UITextView) {
            keepVisible(textView, at: textView.selectedRange.location)
        }

        /// **고르는 쪽 끝을 따라간다** (132, 사용자 — *복사하려고 범위를 아래로 끌면
        /// 커서가 키보드 안으로 숨는다*).
        ///
        /// 어느 쪽 끝이 움직였는지는 **지난 선택과 견주어** 안다 — 시작이 그대로면 끝을
        /// 늘린 것이고, 아니면 앞쪽을 옮긴 것이다. 움직인 쪽을 보여 준다.
        private func keepSelectionEdgeVisible(_ textView: UITextView) {
            let selection = textView.selectedRange
            defer { lastSelection = selection }
            guard textView.isFirstResponder, !isComposing, textView.markedTextRange == nil else { return }
            let moved: Int
            if let previous = lastSelection, previous.location == selection.location {
                moved = NSMaxRange(selection)
            } else {
                moved = selection.location
            }
            keepVisible(textView, at: moved)
        }

        /// **한 바퀴 뒤에** 맞춘다 — 방금 바꾼 글의 배치가 끝나야 그 자리가 참이다.
        ///
        /// **이미 보이면 가만히 둔다** (135, 사용자 — *조금 더 부드러웠으면*). 움직일 때마다
        /// 끌어오면 손가락을 따라 화면이 잘게 떨린다. 가장자리에서 **한 줄 남짓 남았을 때만**
        /// 움직이고, 그때도 딱 그만큼만 움직인다.
        private func keepVisible(_ textView: UITextView, at location: Int) {
            DispatchQueue.main.async { [weak self, weak textView] in
                guard let textView, textView.isFirstResponder else { return }
                let length = (textView.textStorage.string as NSString).length
                let safe = max(0, min(location, length))
                guard let position = textView.position(from: textView.beginningOfDocument, offset: safe) else { return }
                var caret = textView.caretRect(for: position)
                guard caret.height.isFinite, !caret.isNull, !caret.isInfinite else { return }

                // 지금 눈에 보이는 칸 — 키보드와 아래 띠가 먹은 만큼을 뺀다.
                let insets = textView.adjustedContentInset
                let visible = CGRect(x: textView.contentOffset.x,
                                     y: textView.contentOffset.y + insets.top,
                                     width: textView.bounds.width,
                                     height: textView.bounds.height - insets.top - insets.bottom)
                // **어림 자리를 믿지 않는다** (216). 커서는 몇 글자만 옮겼는데 잰 자리가 한 화면 넘게 뛰었다면, 그 사이 글자 배치가
                // 화면 밖 줄의 높이를 어림으로 잡고 있다는 뜻이다. 그대로 따라가면 화면이 엉뚱한 곳으로 간다 — 배치를 확정하고 다시 잰다.
                if let last = self?.lastCaret, abs(safe - last.location) <= 4,
                   abs(caret.midY - last.y) > visible.height, let layout = textView.textLayoutManager {
                    self?.note("커서 자리가 어림이라 배치를 확정 — \(Int(last.y)) → \(Int(caret.midY))")
                    layout.ensureLayout(for: layout.documentRange)
                    caret = textView.caretRect(for: position)
                    guard caret.height.isFinite, !caret.isNull, !caret.isInfinite else { return }
                }
                self?.lastCaret = (safe, caret.midY)
                // 가장자리에 붙기 전에 조금 미리 움직인다 — 한 줄 반쯤.
                let margin = caret.height * 1.5
                let room = visible.insetBy(dx: 0, dy: margin)
                guard !room.contains(CGPoint(x: caret.midX, y: caret.midY)) else { return }
                self?.lastPath = "커서 맞추기"
                textView.scrollRectToVisible(caret.insetBy(dx: 0, dy: -margin), animated: false)
            }
        }

        private func textRange(_ textView: UITextView, _ range: NSRange) -> UITextRange? {
            guard let start = textView.position(from: textView.beginningOfDocument, offset: range.location),
                  let end = textView.position(from: start, offset: range.length) else { return nil }
            return textView.textRange(from: start, to: end)
        }

        /// **커서가 다른 문단으로 갔다.** 떠난 문단은 마커를 숨기고, 온 문단은 드러낸다 (L2).
        /// 조합 중에는 건드리지 않는다 — 조합이 끊긴다 (S10). 그때는 `MarkerFocus` 가
        /// **갚을 것을 적어 두고** 조합이 끝나는 자리에서 갚는다 (162).
        func textViewDidChangeSelection(_ textView: UITextView) {
            reportTitleLine(textView)
            reportImageLine(textView)
            reportActiveFormats(textView)
            // 355 — **한 박자 뒤에 한 번 더.** 누른 자리로 커서가 옮겨지는 동안 입력기가 글자를 확정하고 있으면 위의 판정이 건너뛰어진다.
            DispatchQueue.main.async { [weak self, weak textView] in
                guard let self, let textView else { return }
                self.reportActiveFormats(textView)
            }
            reportLinkQuery(textView)
            noteCaretLeap(textView)
            // **칠하기는 한 바퀴 뒤** (294) — 커서 맞추기(`keepVisible`)보다 먼저 줄을 선다: 드러난 줄의 높이로 커서 자리를 재게.
            scheduleFocusRefresh(textView)
            keepSelectionEdgeVisible(textView)
        }

        /// **커서가 움직인 그 자리에서 칠하지 않는다** (294, 2026-11-01 사용자 — 아이패드 화면 녹화 *글머리표가 있는 글에서 아래 위
        /// 화살표로 이동하다보면 한번에 처음이나 한번에 끝으로 커서가 점프*).
        ///
        /// ↑↓ 는 UIKit 이 **커서 네모의 위아래 한 줄 자리를 되묻는** 식으로 옮긴다. 그 이동이 끝나기 전에 이 대리자 안에서 옛 문단을
        /// 숨기고 새 문단을 드러내면 — 링크 항목은 주소가 드러나며 **문단 높이가 바뀐다** — TextKit 2 가 그 자리의 배치 조각을
        /// 아직 못 만든(어림) 채로 되돌려 주고, 조각이 없는 자리는 문서 **처음 · 끝**으로 떨어졌다. 100(`textViewDidBeginEditing`
        /// 에서 칠했더니 커서가 글 끝으로) · 216(어림 배치)과 같은 모양이다. 한 바퀴 뒤면 이동이 끝난 배치 위에서 칠한다 —
        /// 120Hz 에서 8ms 라 눈에 안 보인다. 그 사이 또 움직였으면 마지막 자리로 한 번만 칠한다.
        private func scheduleFocusRefresh(_ textView: UITextView) {
            guard !focusRefreshQueued else { return }
            focusRefreshQueued = true
            DispatchQueue.main.async { [weak self, weak textView] in
                guard let self else { return }
                self.focusRefreshQueued = false
                guard let textView else { return }
                self.refreshFocus(textView)
                self.settleLayoutInViewport(textView)
            }
        }

        /// 칠한 뒤 **보이는 범위의 배치를 확정한다** (294 ②) — 다음 화살표가 어림 조각을 밟지 않게. 문서 전체는 아니다 (큰 노트에서
        /// 비싸다 — 216 은 전체였지만 드물게 돈다).
        private func settleLayoutInViewport(_ textView: UITextView) {
            guard let layout = textView.textLayoutManager,
                  let viewport = layout.textViewportLayoutController.viewportRange else { return }
            layout.ensureLayout(for: viewport)
        }

        /// **커서 튐을 적는다** (294 ③ — 어느 칸에서 잡았어야 했나: 시뮬레이터 스크린샷은 키보드 이동을 못 찍는다). 글은 그대로인데
        /// 커서가 문서 **처음 · 끝**으로 문단 10개 넘게 한 번에 갔으면 최근 일에 남긴다 — 다시 나면 진단으로 잡힌다.
        private func noteCaretLeap(_ textView: UITextView) {
            let text = textView.textStorage.string as NSString
            let now = textView.selectedRange.location
            defer { lastLeap = (now, text.length) }
            guard let last = lastLeap, last.length == text.length, textView.isFirstResponder,
                  now != last.location, now == 0 || now == text.length else { return }
            let span = NSRange(location: min(last.location, now), length: abs(now - last.location))
            guard NSMaxRange(span) <= text.length else { return }
            // 354 — 글자 묶음(그래핌) 대신 UTF-16 으로 센다. 진단 기록일 뿐인데 큰 노트에서 ⌘↑↓ 마다 수십 ms 를 썼다.
            var paragraphs = 0
            for at in span.location..<NSMaxRange(span) where text.character(at: at) == 0x0A { paragraphs += 1 }
            guard paragraphs >= 10 else { return }
            note("커서 튐: \(last.location) → \(now) (문단 \(paragraphs)개 · 글은 그대로)")
        }

        // MARK: - 원문을 드러낸 줄 (162)

        /// **커서가 여기 있다 · 지금 칠할 수 있다** 만 말하고 나머지는 `MarkerFocus` 에 맡긴다.
        ///
        /// 커서가 든 문단만 마커를 흐리게(L1) 두고 나머지는 숨긴다(L2).
        /// VoiceOver 후퇴는 두지 않는다 — 사용자 결정 (빌드 14 · 13번, A10).
        ///
        /// 칠하는 길이 이 하나뿐이라야 **화면과 기억이 안 갈린다.** 조합 중이라 못 칠했으면
        /// `MarkerFocus` 가 *갚을 것이 있다* 고 적어 두고, 다음에 여기 들어올 때 갚는다.
        private func refreshFocus(_ textView: UITextView, focused: Bool? = nil) {
            let text = textView.textStorage.string as NSString
            guard text.length > 0 else {
                focus = MarkerFocus.State()
                return
            }
            let hasFocus = focused ?? textView.isFirstResponder
            let canPaint = !isStyling && !isRenumbering && !isComposing
                && textView.markedTextRange == nil && sheet != nil
            let caret = min(max(textView.selectedRange.location, 0), text.length)
            let line = hasFocus ? paragraph(at: caret, in: text) : nil
            let plan = MarkerFocus.plan(from: focus, cursor: line, canPaint: canPaint)
            apply(plan, in: textView, caret: hasFocus ? caret : nil)
        }

        /// 계획대로 칠하고 **칠한 것만** 기억에 남긴다.
        private func apply(_ plan: MarkerFocus.Plan, in textView: UITextView, caret: Int?) {
            defer { focus = plan.state }
            guard !plan.isEmpty, let sheet else { return }
            let text = textView.textStorage.string as NSString
            // 커서가 사라지는 자리라 화면이 움직일 까닭이 없다 — 속성 때문에 딸려
            // 움직이지 않도록 스크롤 자리를 붙들었다 놓는다 (빌드 29 · 2번).
            let offset = textView.contentOffset
            isStyling = true
            lastPath = plan.show == nil ? "원문 기호 숨기기" : "원문 기호 드러내기"
            textView.textStorage.beginEditing()
            if let hide = plan.hide, let range = live(hide, in: text) {
                headerLength = MarkdownStyler.restyle(textView.textStorage, touching: range, with: sheet,
                                                      previousHeader: headerLength,
                                                      cursor: MarkdownStyler.noCursor)
            }
            if let show = plan.show, let range = live(show, in: text) {
                headerLength = MarkdownStyler.restyle(textView.textStorage, touching: range, with: sheet,
                                                      previousHeader: headerLength,
                                                      cursor: caret ?? MarkdownStyler.noCursor)
            }
            textView.textStorage.endEditing()
            isStyling = false
            if plan.show == nil { textView.setContentOffset(offset, animated: false) }
        }

        /// 글 안의 자리를 문단으로.
        private func paragraph(at location: Int, in text: NSString) -> MarkerFocus.Span {
            let safe = min(max(location, 0), max(text.length - 1, 0))
            let range = text.paragraphRange(for: NSRange(location: safe, length: 0))
            return MarkerFocus.Span(start: range.location, length: range.length)
        }

        /// **적어 둔 자리가 아직 글 안에 있나.** 글이 짧아졌으면 없는 자리를 칠하려다 죽는다.
        private func live(_ span: MarkerFocus.Span, in text: NSString) -> NSRange? {
            guard span.length > 0, span.start >= 0, span.start + span.length <= text.length else {
                return nil
            }
            return NSRange(location: span.start, length: span.length)
        }

        /// **편집이 끝났다** — 키보드가 내려갔거나 다른 곳으로 초점이 갔다 (빌드 29 · 2번).
        ///
        /// **커서가 마지막 줄에 있으면 떠날 자리가 없다.** 그 줄은 마커가 드러난 채
        /// 남고(L1), 그 줄이 제목 줄이면 파일명도 안 맞춰졌다. 커서가 사라지는 이
        /// 자리에서 둘 다 갚는다 — 커서가 없는 것처럼 다시 칠하고, 제목을 확정한다.
        func textViewDidEndEditing(_ textView: UITextView) {
            onFocus(false)
            // **초점이 떠났으면 조합도 끝났다.** 한글을 치던 중에 다른 곳을 누르면 여기로
            // 오는데, 예전에는 조합 중이라는 이유로 숨기기를 건너뛰고 **기억까지 지워**
            // 그 줄이 드러난 채 남았다 (162).
            isComposing = false
            refreshFocus(textView, focused: false)
            // 그래도 이 순간에는 `markedTextRange` 가 아직 안 비어 못 칠했을 수 있다.
            // 한 바퀴 뒤면 UIKit 이 정리를 마쳤다 — 남은 줄을 거기서 갚는다.
            if focus.dressed != nil {
                DispatchQueue.main.async { [weak self, weak textView] in
                    guard let self, let textView, !textView.isFirstResponder else { return }
                    self.refreshFocus(textView, focused: false)
                }
            }
            guard wasOnTitleLine else { return }
            wasOnTitleLine = false
            onTitleLine(false)
        }

        /// **다시 커서가 왔다.** 여기서는 아무것도 칠하지 않는다.
        ///
        /// 이 대리자는 **커서 자리가 정해지기 전에** 불린다 (빌드 31 · 2번 — 탭하면 화면이
        /// 맨 아래로 끌려가고 커서가 글 끝으로 갔다). 여기서 속성을 바꾸면 TextKit 이
        /// **아직 옛 선택**을 보고 그 자리로 화면을 옮긴다. 칠하는 일은 커서가 실제로 놓인
        /// 뒤로 미루고, 여기서는 *다음에는 반드시 다시 칠하라* 고만 적어 둔다.
        func textViewDidBeginEditing(_ textView: UITextView) {
            onFocus(true)
            // **기억을 지우지 않는다.** 드러난 줄이 남아 있으면 그것을 지울 근거가 사라진다
            // (162). 대신 *다음에는 같은 자리라도 반드시 다시 칠하라* 고만 적어 둔다.
            focus = MarkerFocus.nudged(focus)
            // **한 바퀴 뒤에 칠한다.** 지금은 커서 자리가 아직 안 정해졌다(100).
            // 한 바퀴 뒤면 커서가 제자리에 있고, **선택이 안 바뀌어 `…DidChangeSelection`
            // 이 아예 안 불리는 경우**(같은 자리를 다시 탭했을 때)도 여기서 갚는다 —
            // 그때 기호가 안 나타나 다른 줄에 갔다 와야 보였다 (빌드 32 · 3번).
            DispatchQueue.main.async { [weak self, weak textView] in
                guard let self, let textView, textView.isFirstResponder else { return }
                self.refreshFocus(textView, focused: true)
                self.reportImageLine(textView)
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            let composing = textView.markedTextRange != nil
            let wasComposing = isComposing
            isComposing = composing
            // 글자가 바뀔 때마다 방아쇠를 다시 본다 (147) — 조합 중에도 목록이 따라오게.
            reportLinkQuery(textView)

            // 조합이 끝났다. 건너뛴 재칠을 여기서 갚는다 — **드러난 채 남은 줄까지** (162).
            if wasComposing, !composing {
                focus = MarkerFocus.nudged(focus)
                refreshFocus(textView)
            }
            // 줄이 없어졌으면 이제 번호를 맞춘다 (104).
            if let location = pendingRenumber {
                pendingRenumber = nil
                if !composing { renumberAfterRemoval(at: location, in: textView) }
            }
            // 첫 항목의 번호를 바꿨으면 아래가 따라온다 (195). 첫 항목의 번호는 `renumber` 가 그대로 둔다.
            if let location = pendingFollow {
                pendingFollow = nil
                if !composing { renumberList(around: location, in: textView) }
            }
            // **여기서 `loadedText` 를 갱신하지 않는다.** 갱신하면 "사용자가
            // 손대지 않았나" 가 늘 참이 되어, 뒤늦게 온 파일 글이 방금 친 것을
            // 덮는다. 파일과 편집기가 같아지는 것은 저장 뒤 `load` 가 판정한다.
            reportEdit(textView.text)
        }
    }
}
