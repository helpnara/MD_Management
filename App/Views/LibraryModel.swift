import Foundation
import NaturalLanguage
import Core

/// **쓰기 안에서 다시 불린 저장인가** (223). `write` 가 목록을 다시 읽는 동안(충돌 사본 뒤) 그 안에서 `save` 가 다시 불린다 —
/// 그 호출만 물러나야 한다. 다른 길(노트 떠나기 · 앱이 뒤로 가기)에서 온 저장은 앞의 쓰기를 기다렸다가 남은 글을 쓴다.
private enum SaveReentry {
    static let fromWrite = TaskLocal<Bool>(wrappedValue: false)
}

/// 지금 `working` 안에서 도는가 (259) — 안에서 또 부르면 띠를 겹쳐 세우지 않는다 (바깥 띠가 이미 떠 있다).
private enum WorkScope {
    static let active = TaskLocal<Bool>(wrappedValue: false)
}

/// 화면이 보는 상태. 파일은 `FolderStore`(actor) 가 만지고, 여기로는
/// **`Sendable` 값만** 건너온다 (설계서 §8).
@MainActor
final class LibraryModel: ObservableObject {

    @Published private(set) var folders: [FolderSummary] = [] {
        // 폴더 화면의 줄은 폴더 목록이 바뀔 때 한 번 (257) — 예전에는 그릴 때마다 F² 로 셌다.
        didSet { sidebarFolders = Self.sidebar(of: folders) }
    }
    /// **최상위 폴더에 바로 든 노트 수** (153).
    ///
    /// 예전에는 폴더 화면의 맨 윗줄이 `notes.count` 를 썼다. 그것은 **지금 고른 폴더**의
    /// 노트라서, 하위 폴더를 열었다 뒤로 나오면 그 폴더의 개수가 맨 윗줄에 떴다
    /// (사용자 · 2026-09-19 — *느린 여백 폴더에 노트 개수가 안 맞을 때가 있어*).
    /// 이제 아래 폴더들과 **같은 셈법**으로 따로 센다.
    @Published private(set) var rootNoteCount = 0
    @Published private(set) var notes: [NoteSummary] = [] {
        // 고정 · 아닌 것으로 가른 목록과 경로 사전을 **여기서 한 번** 만든다 (257). 예전에는 화면이 그릴 때마다 네 번 걸렀다.
        didSet { splitNotes() }
    }
    @Published private(set) var kind: FolderKind = .localDocuments
    /// iCloud 컨테이너를 잡을 수 있었나. `false` 인데 `kind == .localDocuments` 면
    /// **조용히 물러난 것**이다 — 진단 화면이 이것을 크게 보여 준다 (A2).
    @Published private(set) var iCloudAvailable = false
    @Published private(set) var isLoading = false
    @Published private(set) var noteText = "" {
        // 287 — 불러온 · 저장한 글에 마크다운이 줄바꿈 · 빈칸으로 안 보는 글자가 있나. **글자 하나마다가 아니라** 글이 들어오고
        // 저장될 때만 센다(229 — 치는 동안 모델을 흔들지 않는다). ··· 메뉴가 이것을 보고 *줄바꿈 고치기* 를 세운다.
        didSet {
            let found = LineBreaks.count(noteText)
            if found != foreignCharacters { foreignCharacters = found }
        }
    }
    /// 지금 노트에서 고칠 줄바꿈 · 빈칸 글자 수 (287). 둘 다 0 이면 메뉴를 안 세운다.
    @Published private(set) var foreignCharacters = LineBreaks.Count(breaks: 0, spaces: 0)
    /// 편집기가 들고 있는 지금 글. 아직 파일에 안 들어갔을 수 있다.
    /// 편집기의 지금 글. **`@Published` 가 아니다** (229, 2026-10-09 전수 조사) — 이것을 보는 화면이 없는데, 글자 하나마다
    /// 모델 전체가 바뀌었다고 알려 목록 · 폴더 · 띠까지 다시 그렸다. 긴 노트에서 치는 속도를 깎던 자리다.
    private(set) var draft = ""
    /// 저장할 것이 남았나. **저장이 실패해도 내리지 않는다** — 다음 기회에 다시 쓴다.
    @Published private(set) var isDirty = false
    @Published private(set) var lastSaved: Date?
    /// 마지막 저장이 실패했나. 화면 위 표시가 이것만 본다 — 읽기 오류와 섞이면
    /// 사용자가 무엇이 위험한지 못 가린다.
    @Published private(set) var saveFailed = false
    /// 이 노트를 **iCloud 에서 받는 중인가.** 화면이 가만히 있으면 이상하므로 내용 자리에
    /// 도는 표시를 띄운다 (86 · 사용자). 다 오면 지켜보기가 다시 열어 준다.
    @Published private(set) var noteIsDownloading = false
    /// **앱이 받기를 시킨 노트들** (156).
    ///
    /// 목록의 딱지가 `받는 중` 인지 `안 받음` 인지를 가른다. 아이클라우드의 상태만으로는
    /// **안 받았다**는 것밖에 모른다 — *받고 있다* 는 뜻이 아니다. 목록을 그리면서
    /// 내려받기를 시키지는 않으므로, 아무도 받고 있지 않은 파일에 *받는 중* 이라고
    /// 적혀 있었다 (사용자 · 2026-09-21).
    ///
    /// 다 받아지면 `reloadNotes()` 가 여기서 뺀다.
    @Published private(set) var downloading: Set<String> = []

    /// 이 노트를 앱이 받으라고 시켰나 — 목록의 딱지가 이것을 본다.
    func isDownloading(_ relativePath: String) -> Bool { downloading.contains(relativePath) }
    /// 읽기 모드에 넘길 완전한 HTML 문서 (ADR-0004).
    @Published private(set) var pageHTML = ""
    /// **읽기 화면 본문에 도구 줄 제목이 되풀이되는 원문 줄** (347 · `FrontMatterParser.repeatedTitleLine`). 페이지와 함께 바뀐다.
    @Published private(set) var readingTitleLine: Int?
    /// **도구 줄에 노트 제목을 보이나** (347, 2026-12-10 사용자 — *#제목과 파일명이 동일하다보니 제목이 2번 반복되는 느낌*).
    /// 본문의 제목 줄이 화면 위로 밀려났을 때만(또는 본문에 겹치는 제목이 없을 때) 참이다. 쓰기 · 읽기 화면이 스크롤마다 재서
    /// **바뀔 때만** 알린다. 노트를 바꾸면 숨겨 두고 — 노트의 대부분은 첫 줄이 제목이라 숨김이 맞다 — 새 화면이 잰 값을 기다린다.
    @Published private(set) var barTitleShown = false
    /// `fromReading` — 알린 화면이 읽기인가. **지금 보이는 화면의 값만** 받는다 (빌드 167 아이패드 — 쓰기 ↔ 읽기를 바꿀 때 사라지는
    /// 화면이 마지막으로 잰 값을 늦게 보내 새 화면의 값을 덮을 수 있었다. 새 화면은 값이 같으면 다시 알리지 않으므로 그대로 굳는다).
    func titleScrolledAway(_ away: Bool, fromReading: Bool) {
        guard fromReading == isReading, barTitleShown != away else { return }
        barTitleShown = away
    }
    @Published private(set) var attachmentCount = 0
    /// 본문이 참조하는데 폴더에 없는 것 — 뷰어가 회색 상자로 보여 주고,
    /// 공유 전에도 알린다 (설계서 §7.6-4).
    @Published private(set) var missingAttachments: [String] = []
    @Published private(set) var lastError: String?
    /// 읽기 화면에 그린 코드 상자들 (237). **화면을 그린 바로 그 렌더에서** 받는다 — 단추의 번호와 이 배열의 자리가 같다.
    /// 화면이 지켜볼 값이 아니라 `@Published` 가 아니다.
    private(set) var codeBlocks: [CodeBlockText] = []
    /// **알려 줄 뿐인 것** (236, 2026-10-11 사용자 화면). 붙여넣기를 바꿨다 · 공유로 받은 글을 넣었다 — 오류가 아니다.
    /// 예전에는 오류와 같은 붉은 띠(`lastError`)로 떠서 누를 때까지 남았고, 노트를 떠난 뒤에도 *되돌리기로 무를 수 있습니다* 가
    /// 남았다 (다른 노트를 열면 되돌리기 기록은 비워진다 — 226). 이제 옅은 띠로 몇 초 뒤 저절로 걷히고, 노트에 묶인 것은 노트를 떠나면 걷힌다.
    @Published private(set) var notice: String?

    /// 최상위는 빈 문자열.
    @Published var selectedFolder = ""
    @Published var selectedNoteID: String? {
        didSet {
            // 347 — 새 노트의 화면이 제목 자리를 잴 때까지 도구 줄 제목을 숨겨 둔다 (열자마자 두 번 보이지 않게).
            if selectedNoteID != oldValue, barTitleShown { barTitleShown = false }
            // 마지막으로 본 노트 (302) — 다음에 앱을 열 때 돌아갈 자리. 고른 것이 없어질 때(nil)는 안 지운다.
            if let id = selectedNoteID { UserDefaults.standard.set(id, forKey: "last.note") }
            // 346 — 사람이 본 노트만 (아이패드가 저절로 고른 첫 노트는 빼고). 단축어의 *마지막 노트 열기* 가 쓴다.
            if let id = selectedNoteID, !autoPicking { lastPickedPath = id }
            // 공유로 새로 온 노트를 열었다 — *새로 옴* 표시를 뗀다 (311).
            if let id = selectedNoteID, freshShared.contains(id) { freshShared.remove(id) }
            // 목록에서 다른 노트를 고르면 링크 자취를 접는다 (T7). 링크로 가는 길은
            // `openLinked` 가 **먼저** `linkedNote` 를 세우므로 여기서 안 접힌다.
            guard selectedNoteID != linkedNote?.relativePath else { return }
            linkedNote = nil
            linkTrail = []
        }
    }

    /// **고정된 노트** (T10). 목록 맨 위에 따로 선다. 폴더 안 숨김 파일에 적어 두므로
    /// iCloud 로 따라가고 본문은 한 글자도 안 건드린다.
    @Published private(set) var pinned: [String] = [] {
        didSet {
            pinnedSet = Set(pinned)
            splitNotes()
            // 공유 창의 *넣을 곳* 목록도 함께 (241).
            publishShareTargets()
        }
    }
    /// 고정한 경로 — 줄마다 `contains` 를 배열로 돌지 않게 (257).
    private(set) var pinnedSet: Set<String> = []
    func isPinned(_ relativePath: String) -> Bool { pinnedSet.contains(relativePath) }

    /// 고정된 것 · 아닌 것으로 가른 목록. 화면은 이 둘만 그린다. **`notes` · `pinned` 가 바뀔 때 한 번** 계산한다 (257).
    ///
    /// **둘 다 `notes` 의 차례(최근 고친 순)를 그대로 쓴다** (249, 2026-10-16 사용자 — *고정된 노트 목록에서 가장 최근에 수정한
    /// 노트가 위에 나올 수 있도록 · 고정되지 않은 노트는 되거든*). 예전에는 고정 쪽만 `pinned`(고정한 차례 — 새로 고정한 것이 위)를
    /// 따라 돌아, 고친 노트가 위로 오지 않았다. 차례를 정하는 곳은 `notes` 하나다 — 읽을 때(`FolderStore.notes`)와 저장할 때
    /// (`write` 의 한 줄 옮기기) 모두 최근 고친 순 (CLAUDE.md §1 — 같은 것을 재는 곳이 둘이면 갈린다).
    private(set) var pinnedNotes: [NoteSummary] = []
    private(set) var looseNotes: [NoteSummary] = []
    /// 경로 → 줄. `selectedNote` 가 목록을 처음부터 훑지 않게 (257).
    private var notesByPath: [String: NoteSummary] = [:]

    private func splitNotes() {
        var pinnedOnes: [NoteSummary] = []
        var looseOnes: [NoteSummary] = []
        var byPath: [String: NoteSummary] = [:]
        byPath.reserveCapacity(notes.count)
        for note in notes {
            if pinnedSet.contains(note.relativePath) { pinnedOnes.append(note) } else { looseOnes.append(note) }
            byPath[note.relativePath] = note
        }
        // **이름순** (305) — `notes` 는 늘 최근 고친 순이고(읽을 때 · 저장할 때), 보여 줄 차례만 여기서 한 번 바꾼다.
        if sortsByName {
            let byName: (NoteSummary, NoteSummary) -> Bool = { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
            pinnedOnes.sort(by: byName)
            looseOnes.sort(by: byName)
        }
        pinnedNotes = pinnedOnes
        looseNotes = looseOnes
        notesByPath = byPath
    }

    // MARK: - 노트 수 (169)
    //
    // **새로 세지 않는다.** 폴더 화면의 숫자(`rootNoteCount` · `folders[].noteCount`)가
    // 이미 있고, 그것은 목록을 읽을 때마다 `syncCount` 가 맞춘다 (153). 여기서 따로 세면
    // 세는 길이 둘이 되어 언젠가 갈린다 — 153 이 바로 그것이었다 (CLAUDE.md §1).

    /// 폴더 하나의 노트 수 — 폴더 화면 그 줄의 숫자와 **같은 값**.
    func noteCount(of folder: String) -> Int {
        folder.isEmpty ? rootNoteCount
            : (folders.first { $0.relativePath == folder }?.noteCount ?? 0)
    }

    /// 전체 노트 수 — 모든 폴더의 숫자를 **더한 것**이다 (203 부터는 깊은 폴더까지). 폴더 화면에는 두 단계까지
    /// 보이고, 더 깊은 폴더는 열어서 들어가야 보인다.
    var totalNoteCount: Int {
        folders.reduce(rootNoteCount) { $0 + $1.noteCount }
    }

    // MARK: - 폴더 안의 폴더 (203)
    //
    // `folders` 는 **모든 깊이**다. 무엇을 어디에 보일지는 Core 의 `FolderTree` 가 정한다 — 여기서는 요약을 붙여 건넨다.

    /// 폴더 화면의 줄 — 최상위와 그 바로 아래 (두 단계). `folders` 가 바뀔 때 계산한다 (257).
    private(set) var sidebarFolders: [SidebarFolder] = []

    private static func sidebar(of folders: [FolderSummary]) -> [SidebarFolder] {
        let byPath = Dictionary(folders.map { ($0.relativePath, $0) }, uniquingKeysWith: { first, _ in first })
        return FolderTree.sidebar(folders.map(\.relativePath)).compactMap { entry in
            byPath[entry.path].map { SidebarFolder(folder: $0, depth: entry.depth, subfolders: entry.subfolders) }
        }
    }

    /// 폴더 하나의 **바로 아래** 폴더들 — 이름 차례.
    func subfolders(of folder: String) -> [FolderSummary] {
        let set = Set(FolderTree.children(of: folder, in: folders.map(\.relativePath)))
        return folders.filter { set.contains($0.relativePath) }
    }

    /// 폴더와 그 안 모든 폴더의 노트 수 — 폴더를 지울 때 확인창이 말한다.
    func noteCountInside(_ folder: String) -> Int {
        folders.filter { FolderTree.isInside($0.relativePath, folder) }.reduce(0) { $0 + $1.noteCount }
    }

    /// **새 폴더 화면이 처음 골라 둘 만들 곳** (203 · 361) — 최상위면 빈 문자열. 화면에서 바꿀 수 있다.
    @Published var newFolderParent = ""

    /// **새 폴더 화면을 연다** (52 · 361). 처음 골라 둘 곳만 정한다 — 두 단계 원칙으로 가둔다(`FolderTree.creationParent`).
    /// 예전에는 이름만 묻는 창이었고 자리는 입구가 정했다(아이폰 폴더 화면은 늘 맨 위 — 2026-12-20 사용자 *무조건 상위 폴더를 만드는데*).
    func beginCreateFolder(in parent: String = "") {
        newFolderParent = FolderTree.creationParent(for: parent)
        sheet = .newFolder
    }

    /// **새 폴더 화면이 고를 수 있는 만들 곳** (361) — 최상위 폴더들. 맨 위(빈 경로)는 화면이 따로 그린다.
    /// 이 앱이 만드는 폴더는 두 단계에서 멈추므로(`FolderTree.creatableDepth`) 두 번째 단계 폴더는 만들 곳이 아니다.
    var creatableParents: [FolderSummary] {
        sidebarFolders.filter { $0.depth < FolderTree.creatableDepth }.map(\.folder)
    }

    /// **새 폴더를 만든다** (52 · 361 — 새 폴더 화면이 부른다). 자리는 `FolderTree.creationParent` 로 한 번 더 가둔다 — 두 단계 원칙.
    /// `opensIt` 면 만든 폴더로 간다(예전 창과 같다). 옮기기 화면에서 왔으면 그 노트를 옮기는 쪽이 이어 받는다. 만든 경로를 준다 · 실패면 `nil`.
    func createFolder(named raw: String, in parent: String, opensIt: Bool) async -> String? {
        guard let store else { return nil }
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        let place = FolderTree.creationParent(for: parent)
        await save()
        do {
            let path = try await store.createSubfolder(named: name, in: place)
            await reloadFolders()
            if opensIt { selectedFolder = path }
            lastError = nil
            log("새 폴더: \(path)")
            return path
        } catch {
            lastError = String(localized: "폴더를 만들지 못했습니다: \(error.localizedDescription)")
            return nil
        }
    }

    /// **지금 고른 폴더 안에** 새 폴더 (218, 2026-10-07 사용자). 자리는 Core `FolderTree.creationParent` 하나가 정한다 —
    /// 고른 폴더가 이미 두 단계면 그 위 폴더 안(고른 폴더와 같은 줄)에 만들고 창이 그렇게 말한다.
    func beginCreateFolderHere() {
        beginCreateFolder(in: selectedFolder)
    }

    /// **목록에 없는데 상세 칸에 떠 있는 노트** (T7). 링크를 따라온 것 — `assets/` 안의
    /// `.md` 처럼 폴더 목록에 안 보이는 자리에 있을 수 있다.
    @Published private(set) var linkedNote: NoteSummary?

    /// 링크를 따라오기 **전에 어디에 있었나.** 뒤로 갈 때 폴더 · 노트 · 모드를 되살린다.
    struct LinkStep: Equatable, Sendable {
        let folder: String
        let notePath: String?
        let linked: Bool
        let wasReading: Bool
    }
    @Published private(set) var linkTrail: [LinkStep] = []
    /// 커서가 **제목 줄**에 있나 (89). 그 줄에 있는 동안에는 파일명을 바꾸지 않는다 —
    /// 치는 중간마다 바꾸면 `제` · `제주` · `제주 일` 로 파일이 계속 옮겨지고,
    /// iCloud 가 그 하나하나를 퍼뜨려 충돌을 부른다. **떠날 때 한 번** 바꾼다.
    @Published var cursorOnTitleLine = false {
        didSet {
            guard oldValue, !cursorOnTitleLine else { return }
            Task { [weak self] in await self?.save(settlingTitle: true) }
        }
    }

    /// **편집기에 커서가 있나** (98). 아이폰에는 키보드를 내릴 길이 없어 `키보드 내리기`
    /// 단추를 띄운다 — 그 단추가 보일 때를 이것으로 정한다.
    @Published var editorHasFocus = false

    /// 공유할 때 **링크된 노트도 한 단계 넣을까** (설계서 §7.6-5). 켜짐이 기본.
    @Published var sharesLinkedNotes: Bool = UserDefaults.standard.object(forKey: "share.linked") as? Bool ?? true {
        didSet { UserDefaults.standard.set(sharesLinkedNotes, forKey: "share.linked") }
    }
    /// 없는 첨부가 있어 **물어보는 중**인 공유. 확인하면 그대로 보낸다.
    @Published var sharePrompt: SharePrompt?

    struct SharePrompt: Identifiable {
        let id = UUID()
        let package: SharePackage
    }

    /// 공유가 끝나면 지울 임시 폴더.
    private var shareDirectory: URL?

    /// 열 때 첫 줄 제목을 파일명에 맞출까 (62). **켜짐이 기본.** 다른 앱과 같이 쓰는 폴더라면
    /// 끈다 — 여는 것만으로 파일이 고쳐지기 때문이다. `UserDefaults` 에 둔다.
    /// **첫 줄을 파일명으로 따라가게 할까** (T6). 켜짐이 기본.
    /// 예전 이름은 `alignsTitles` 였다 — 그때는 파일명이 본문을 이기는 반대 방향까지
    /// 함께 켰다. 이제 방향은 하나뿐이라 이름도 그렇게 바꿨다.
    @Published var syncsFileName: Bool = UserDefaults.standard.object(forKey: "title.align") as? Bool ?? true {
        didSet { UserDefaults.standard.set(syncsFileName, forKey: "title.align") }
    }
    /// **편집 도구 띠가 편집기에 보내는 한 번짜리 부탁** (127 · T13 1차).
    ///
    /// 값을 고치는 길은 **편집기 하나뿐이다** (CLAUDE.md §1 — 값의 출입구는 하나다).
    /// 그래서 띠는 본문을 건드리지 않고 **무엇을 해 달라**만 남긴다. 사진 넣기(`insertion`)와
    /// 같은 꼴이다 — 편집기가 받아 `UITextView` 에서 한 번의 바꾸기로 끝낸다(되돌리기 한 번).
    struct FormatRequest: Identifiable, Equatable {
        let id = UUID()
        let kind: Kind

        enum Kind: Equatable {
            case wrap(Formatting.Wrap)
            case quote
            /// 코드 단추 (166) — 한 줄이면 역따옴표, 여러 줄이면 울타리. `Formatting.toggleCode`.
            case code
            case table
            /// 들여쓰기 · 내어쓰기는 탭 · 시프트 탭과 **같은 길**을 쓴다 (112).
            case shift(deeper: Bool)
            /// 고른 노트를 링크로 넣는다 (147). 방아쇠 자리는 편집기가 **다시 찾는다**.
            ///
            /// 폴더를 함께 싣는다 — 편집기는 노트가 어디 있는지 모르고, 링크는 **그 자리에서
            /// 보는 상대 경로**라야 한다. 뷰에 값을 하나 더 다는 것보다 이쪽이 안전하다
            /// (값을 다는 차례가 바뀌면 컴파일이 깨진다 · 빌드 40).
            case link(title: String, path: String, noteFolder: String)
            /// 목록 모양 (193) — `nil` 이면 **단추를 누른 것**: 번호 ↔ 글머리표. 길게 눌러 고르면 그 모양.
            case list(ListMarker?)
            /// **줄바꿈 고치기** (287) — 글 전체를 `LineBreaks.repaired` 로. 글 길이가 같아 커서는 그 자리.
            case repairLineBreaks
        }
    }

    @Published var formatRequest: FormatRequest?

    // MARK: - 타이핑으로 노트 연결하기 (147)

    /// 지금 커서 앞에 `>>` · `[[` 가 있나. `nil` 이면 목록을 닫는다.
    @Published var linkQuery: NoteLinking.Query?
    /// 보여 줄 후보 (제목만 본다 · 최대 여덟).
    @Published var linkCandidates: [SearchHit] = []
    private var linkTask: Task<Void, Never>?

    /// 편집기가 방아쇠를 알려 왔다. 찾는 말이 바뀌었을 때만 색인을 두드린다.
    func linkQueryChanged(_ query: NoteLinking.Query?) {
        guard linkQuery?.text != query?.text || (query == nil) != (linkQuery == nil) else {
            linkQuery = query
            return
        }
        linkQuery = query
        linkTask?.cancel()
        guard let query, !query.text.trimmingCharacters(in: .whitespaces).isEmpty else {
            linkCandidates = []
            return
        }
        linkTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled, let self, let index = self.index else { return }
            let hits = await index.titles(matching: query.text,
                                          excluding: self.selectedNote?.relativePath)
            guard !Task.isCancelled, self.linkQuery?.text == query.text else { return }
            self.linkCandidates = hits
        }
    }

    /// 고른 노트를 넣는다. 목록은 편집기가 실제로 넣은 뒤 닫는다.
    func pickLink(_ hit: SearchHit) {
        format(.link(title: hit.title, path: hit.relativePath, noteFolder: noteFolderForLink))
        linkCandidates = []
    }

    // MARK: - 이미 있는 파일 연결하기 (145)

    /// 금고 안의 파일들 — 시트를 열 때 한 번 읽는다.
    @Published var linkableFiles: [LinkableFile] = []
    @Published var isLoadingLinkableFiles = false

    /// 시트를 열고 목록을 읽는다.
    func startLinkingExistingFile() {
        sheet = .linkFile
        linkableFiles = []
        isLoadingLinkableFiles = true
        Task { [weak self] in
            guard let self, let store = self.store else { return }
            let own = self.selectedNote?.relativePath
            let files = await store.linkableFiles().filter { $0.relativePath != own }
            self.linkableFiles = files
            self.isLoadingLinkableFiles = false
        }
    }

    /// 고른 파일을 **지금 노트 기준 상대 경로**로 넣는다. 파일은 제자리에 그대로 둔다.
    func linkExistingFile(_ file: LinkableFile) {
        sheet = nil
        // 노트는 제목을, 첨부는 파일 이름을 보여 준다 — `[9월 회의록](…)` · `[표.pdf](…)`.
        let label = Paths.isMarkdownFile(file.relativePath)
            ? Paths.baseName(file.name) : file.name
        format(.link(title: label, path: file.relativePath, noteFolder: noteFolderForLink))
    }

    // MARK: - 안 열리는 링크 찾기 (146)

    /// 지금 노트에서 안 열리는 링크들. 시트를 열 때 센다.
    @Published var brokenLinks: [BrokenLink] = []

    /// **찾아 주기만 한다 — 고치지 않는다.** 앱이 본문을 고치는 자리는 둘뿐이다
    /// (노트를 옮길 때 · 붙여넣을 때). 여기서 몰래 고치면 셋째 자리가 생긴다.
    func showBrokenLinks() {
        let path = selectedNote?.relativePath ?? ""
        // 354 — 아직 저장 전(2초 안)에 친 링크도 본다. 체크상자 · 줄바꿈 고치기와 같은 글.
        brokenLinks = BrokenLinks.find(in: isDirty ? draft : noteText, notePath: path, files: vaultPaths)
        sheet = .brokenLinks
    }

    // MARK: - 붙여넣은 링크를 이 노트 기준으로 (144)

    /// 금고 안 파일들의 경로 — 붙여넣을 때 쓴다. 노트를 열 때 뒤에서 읽어 둔다.
    ///
    /// **비어 있으면 아무것도 안 고친다.** 아직 못 읽었을 때 안전한 쪽이다.
    @Published private(set) var vaultPaths: [String] = []
    /// 금고를 끝까지 셌나 (258) — 진단에 보인다. 안전띠(`FolderStore.vaultFileLimit`)에 닿으면 거짓.
    @Published private(set) var vaultPathsComplete = true
    /// 읽는 중인가 · 읽는 동안 또 부탁이 왔나. 겹치면 끝난 뒤 **한 번 더** 읽는다.
    private var vaultPathsReading = false
    private var vaultPathsStale = false

    /// **파일이 생기거나 바뀔 때마다 다시 읽는다** (177, 사용자 — *빠르게 테스트하면 동작하지 않아*).
    ///
    /// 예전에는 노트를 열 때 **60초에 한 번만** 읽었다. 방금 만든 노트 · 방금 넣은 사진의 링크를 곧바로
    /// 다른 폴더에 붙이면 목록에 아직 없어 못 고치고(못 찾으면 그대로 둔다), 다른 폴더에서는 깨진 링크가
    /// 됐다 — 일정 시간이 지나야 맞았다. 이제 목록 · 폴더를 다시 읽을 때와 첨부를 넣은 뒤에 부른다.
    /// 금고를 한 번 훑는 일이라 가볍다 (끝까지 센다 — 258). 읽는 중에 또 오면 끝난 뒤 한 번만 더.
    func refreshVaultPaths() {
        guard !vaultPathsReading else {
            vaultPathsStale = true
            return
        }
        vaultPathsReading = true
        Task { [weak self] in
            guard let self, let store = self.store else { return }
            let scanned = await store.vaultFiles()
            self.vaultPaths = scanned.files
            self.vaultPathsComplete = scanned.complete
            if !scanned.complete { self.log("금고 파일이 \(FolderStore.vaultFileLimit)개를 넘어 거기까지만 셌다") }
            self.vaultPathsReading = false
            if self.vaultPathsStale {
                self.vaultPathsStale = false
                self.refreshVaultPaths()
            }
        }
    }

    /// **붙여넣을 것을 이 자리에 맞게 바꾼다** (144 · 157 · 158 · 159 · 206 · 207). 고칠 것이 없으면 `nil`.
    ///
    /// 순서가 뜻을 정한다.
    ///
    /// 1. **주소** (157) — 붙일 것이 주소 하나면 링크로 만든다. 글이 섞여 있으면 아니다 —
    ///    글 속의 주소까지 건드리면 **무엇을 할지 모르는 자리**가 된다.
    /// 2. **서식 있는 글** (206) — HTML 갈래가 있으면 **글 전체**를 마크다운으로 바꾼다 (제목 · 목록 · 표 · 굵게 · 링크 …).
    ///    예전(159)에는 표 하나만 꺼내 붙여 **나머지 글이 사라졌다.** 바꾼 글에 평문의 글자가 차례대로 다 있을 때만 쓴다
    ///    (`HTMLMarkdown.keepsLetters`) — 아니면 평문 그대로 붙인다. 사진은 노트 옆 `assets/` 에 저장하고 링크로 (207).
    /// 3. **번호 겹침** (158) 과 **링크 고치기** (144) — 평문에 건다. 서로 다른 자리를 만지므로 겹치지 않는다.
    ///
    /// **바꿨으면 알린다.** 사람이 모르게 본문이 달라지지 않는다. 되돌리기는 한 번이다.
    func repairPastedLinks(_ pasted: MarkdownTextView.PastedItem) -> String? {
        pastedAttachmentNotes = []
        // 0. 지도 앱이 공유한 장소 글 (252) — 장소마다 `[이름](<주소>) : 주소` 한 줄. 글 전체가 장소들일 때만.
        // 카카오맵은 글과 주소를 클립보드의 다른 항목으로 싣는다 — 항목들을 이어 읽는다 (빌드 110 사용자).
        if let places = MapPlaces.pasted([pasted.plain] + pasted.pieces) {
            recordPaste(pasted, outcome: "지도 장소를 링크로 바꿈")
            notify(String(localized: "지도 장소를 링크로 만들었습니다. 되돌리기로 무를 수 있습니다."), aboutNote: true)
            return places
        }
        // 머리말은 있는데 장소로 못 읽었다 — 진단의 *마지막 붙여넣기* 로 글을 받아 볼 수 있게 남긴다 (빌드 109 카카오맵).
        if MapPlaces.mentioned(in: MapPlaces.joined([pasted.plain] + pasted.pieces)) {
            recordPaste(pasted, outcome: "지도 머리말이 있지만 장소로 못 읽음")
        }
        // 1. 주소 하나
        let address = pasted.url ?? pasted.plain
        if Pasting.isWebAddress(pasted.plain.trimmingCharacters(in: .whitespacesAndNewlines))
            || (pasted.url != nil && pasted.plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty),
           let link = Pasting.webLink(url: address, name: pasted.urlName,
                                      selection: pasted.selection) {
            notify(String(localized: "주소를 링크로 만들었습니다. 되돌리기로 무를 수 있습니다."), aboutNote: true)
            return link
        }
        // 2. 서식 있는 글 — 글 전체를 마크다운으로
        if let html = pasted.html, let converted = HTMLMarkdown.convert(html) {
            if HTMLMarkdown.keepsLetters(plain: pasted.plain, converted: converted) {
                // 287 — 바꾼 글에도 줄 구분 글자가 남을 수 있다. 번호 맞추기보다 먼저 (줄이 서야 번호를 본다).
                var text = LineBreaks.repaired(placeAttachments(converted, slots: HTMLMarkdown.imageSlots(html), pasted: pasted).text)
                if let fixed = Pasting.numbering(pasted: text, onLine: pasted.lineBefore) { text = fixed.text }
                recordPaste(pasted, outcome: "서식을 마크다운으로 바꿈")
                guard text != pasted.plain else { return nil }
                notify(String(localized: "서식을 마크다운으로 바꿨습니다. 되돌리기로 무를 수 있습니다."), aboutNote: true)
                return text
            }
            // 바꾼 글에 평문의 글자가 다 없다 — 바꾸지 않는다. 글을 잃느니 서식을 잃는다.
            log("붙여넣기: 서식 바꾸기를 그만둠 — 바꾼 글에 원래 글자가 다 담기지 않았다")
        }
        // 2-1. 보낸 앱이 실어 준 마크다운 (메모) — 우리 변환을 못 쓸 때만. 글자가 다 있어야 쓴다.
        if let given = pasted.markdown?.trimmingCharacters(in: .whitespacesAndNewlines), !given.isEmpty,
           HTMLMarkdown.keepsLetters(plain: pasted.plain, converted: given) {
            // 표의 빈 머리줄은 첫 줄로 — 우리 변환과 같은 모양 (2026-10-03 사용자).
            var markdown = LineBreaks.repaired(HTMLMarkdown.promoteEmptyHeaders(given))    // 287
            // 첨부 자리(U+FFFC)가 있으면 서식 있는 글의 첨부로 채운다 (243) — 예전에는 빈 자리 글자가 그대로 남았다.
            if Self.hasAttachmentMarks(markdown) {
                markdown = placeAttachments(markdown, slots: Self.blankSlots(markdown), pasted: pasted).text
            }
            recordPaste(pasted, outcome: "보낸 앱의 마크다운을 씀")
            guard markdown != pasted.plain else { return nil }
            notify(String(localized: "서식을 마크다운으로 바꿨습니다. 되돌리기로 무를 수 있습니다."), aboutNote: true)
            return markdown
        }
        // 3. 평문 — 번호 겹침과 링크 고치기
        var text = pasted.plain
        var notes: [String] = []
        // 287 — **줄바꿈 · 빈칸 글자부터** (2026-11-01 사용자 노트 — 웹 · 다른 노트 앱에서 온 글의 줄바꿈 1,056곳이 `U+2028` 이라
        // 제목 · 목록이 하나도 안 섰다). 줄이 서야 아래의 번호 맞추기 · 링크 고치기가 줄을 본다. 글자 수는 그대로다.
        let foreign = LineBreaks.count(text)
        if !foreign.isEmpty {
            text = LineBreaks.repaired(text)
            notes.append(String(localized: "보이지 않는 줄바꿈 · 빈칸 글자 \(foreign.breaks + foreign.spaces)개를 고쳤습니다"))
        }
        if let fixed = Pasting.numbering(pasted: text, onLine: pasted.lineBefore) {
            text = fixed.text
            notes.append(String(localized: "겹친 번호를 지웠습니다"))
        }
        // **어디서 복사했는지 알면 그 셈으로** (177 둘째) — 원래 폴더에서 이 폴더로 정확히 옮긴다.
        // 모를 때만(다른 앱 · 다른 곳) 이름으로 찾는다. 사진 이름은 폴더마다 `날짜-1` 부터라
        // 이름으로는 겹쳐서 못 고치거나 **엉뚱한 사진**을 가리켰다.
        let repair = pasted.sourceNote.map {
            MarkdownLinks.moved(pasted: text, fromNote: $0, toFolder: noteFolderForLink)
        } ?? MarkdownLinks.repaired(pasted: text, noteFolder: noteFolderForLink, files: vaultPaths)
        if repair.fixed > 0 {
            text = repair.text
            notes.append(String(localized: "링크 \(repair.fixed)개를 이 노트에서 열리도록 고쳤습니다"))
        }
        // 3-1. 글 속 첨부 자리 (243) — 메모의 평문에도 사진 · 녹음 자리(U+FFFC)가 남는다. 예전에는 그 글자가 그대로 붙어
        // 사진 · 녹음은 사라지고 보이지 않는 글자만 남았다. **링크 고치기 뒤에** 채운다 — 새로 쓸 파일은 아직 목록에 없어
        // 고치기가 이름으로 엉뚱하게 손댈 수 있다. 짝이 없는 자리는 지운다.
        if Self.hasAttachmentMarks(text) {
            let placed = placeAttachments(text, slots: Self.blankSlots(text), pasted: pasted)
            text = placed.text
            if placed.saved > 0 {
                notes.append(String(localized: "사진 · 파일 \(placed.saved)개를 노트 옆 assets 폴더에 넣었습니다"))
            }
        }
        if pasted.html != nil || pasted.markdown != nil || !pastedAttachmentNotes.isEmpty {
            recordPaste(pasted, outcome: "평문으로 붙임")
        }
        guard text != pasted.plain else { return nil }
        // 보이지 않는 첨부 자리만 지웠으면 알리지 않는다 — 보이는 글은 그대로다.
        if !notes.isEmpty {
            notify(notes.joined(separator: ". ") + String(localized: ". 되돌리기로 무를 수 있습니다."), aboutNote: true)
        }
        return text
    }

    private static func hasAttachmentMarks(_ text: String) -> Bool {
        text.unicodeScalars.contains(HTMLMarkdown.objectMark)
    }

    /// 평문 · 보낸 앱의 마크다운에는 `<img>` 가 없다 — 첨부 자리 수만큼 빈 자리 (서식 있는 글의 첨부를 차례로 쓴다).
    private static func blankSlots(_ text: String) -> [HTMLMarkdown.ImageSlot] {
        let count = text.unicodeScalars.filter { $0 == HTMLMarkdown.objectMark }.count
        return Array(repeating: HTMLMarkdown.ImageSlot(src: "", alt: ""), count: count)
    }

    /// **마지막 붙여넣기** (206) — 클립보드의 갈래와 HTML. 메모리에만 두고, 진단 화면에서 사람이 복사할 때만 밖으로 나간다.
    /// 메모 · 다른 앱이 실제로 무엇을 싣는지 여기서는 볼 수 없어서 (CLAUDE.md §2) 사용자가 보내 줄 길을 둔다.
    struct PasteRecord: Equatable {
        let types: [String]
        let html: String?
        let markdown: String?
        let plain: String
        /// 어떻게 붙였나 — 서식을 바꿨나 · 보낸 앱의 마크다운을 썼나 · 평문으로 붙였나.
        let outcome: String
        /// 첨부를 어떻게 했나 — 한 줄에 하나 (243). `사진 · jpg · 1.2 MB` · `파일 · m4a · 새로운 녹음 3.m4a · 340 KB` · `못 읽음`.
        let attachments: [String]
        /// 클립보드 항목마다의 글 · 주소 (빌드 110) — 항목이 둘 이상이면 복사한 글에 싣는다.
        var pieces: [String] = []

        /// 진단 화면에서 복사할 글 — 갈래마다 머리를 달아 **있는 그대로** 잇는다.
        var report: String {
            var parts = ["갈래: " + types.joined(separator: ", "), "결과: " + outcome]
            parts.append(String(localized: "[평문]\n") + plain)
            // 보이지 않는 글자 (빌드 109) — 복사해 보낸 글에서는 안 보여 붙는 빈칸 · 줄 나눔 글자를 가려낼 수 없었다.
            let hidden = plain.unicodeScalars.filter { scalar in
                guard scalar != " ", scalar != "\n" else { return false }
                switch scalar.properties.generalCategory {
                case .control, .format, .spaceSeparator, .lineSeparator, .paragraphSeparator: return true
                default: return false
                }
            }
            if !hidden.isEmpty {
                var counts: [String: Int] = [:]
                var order: [String] = []
                for scalar in hidden {
                    let code = String(format: "U+%04X", scalar.value)
                    if counts[code] == nil { order.append(code) }
                    counts[code, default: 0] += 1
                }
                parts.append("[보이지 않는 글자]\n" + order.map { "\($0) × \(counts[$0] ?? 0)" }.joined(separator: "\n"))
            }
            if pieces.count > 1 {
                parts.append("[항목 \(pieces.count)개]\n" + pieces.enumerated().map { "\($0.offset + 1). " + $0.element }.joined(separator: "\n"))
            }
            if !attachments.isEmpty { parts.append(String(localized: "[첨부]\n") + attachments.joined(separator: "\n")) }
            if let markdown { parts.append(String(localized: "[마크다운 갈래]\n") + markdown) }
            if let html { parts.append("[HTML]\n" + html) }
            return parts.joined(separator: "\n\n")
        }
    }

    @Published private(set) var lastPaste: PasteRecord?
    /// 이번 붙여넣기에서 첨부를 어떻게 했나 — `placeAttachments` 가 적고 `recordPaste` 가 기록에 싣는다.
    private var pastedAttachmentNotes: [String] = []

    private func recordPaste(_ pasted: MarkdownTextView.PastedItem, outcome: String) {
        lastPaste = PasteRecord(types: pasted.types, html: pasted.html, markdown: pasted.markdown,
                                plain: pasted.plain, outcome: outcome, attachments: pastedAttachmentNotes,
                                pieces: pasted.pieces)
        log("붙여넣기: " + outcome + (pastedAttachmentNotes.isEmpty ? "" : " · 첨부 \(pastedAttachmentNotes.count)개"))
    }

    /// **붙여넣은 글 속 첨부를 파일로** (207 · 243, 2026-10-02 사용자 — *중간에 이미지가 있다면 이미지도 함께 파일로 저장하고
    /// 링크로 변환* · 2026-10-12 사용자 — *메모의 사진 · 아이폰 녹음 · 글을 전체 복사해 붙이면 올바르게 안 된다*).
    /// 첨부 자리(U+FFFC · `<img>`)마다 노트 옆 `assets/` 의 새 이름을 **지금** 정해 링크를 넣고, 파일은 곧이어 쓴다 —
    /// 붙여넣기는 한 번의 바꾸기로 끝나야 되돌리기가 한 번에 걸린다.
    ///
    /// 무엇인지는 `Core.PastedFile` 이 앞 바이트 · 이름으로 가른다. **사진**은 `![](…)` (사진기 사진은 줄여 JPEG),
    /// **녹음 · 동영상 · 문서**는 원래 바이트 그대로 원래 이름으로 두고 `[새로운 녹음 3.m4a](<assets/…>)` — 문서 첨부(78)와 같은 모양.
    /// 예전에는 첨부를 모두 사진으로 여겨, 녹음(m4a — 사진과 같은 `ftyp` 상자로 시작한다)을 사진으로 줄이려다 실패하고
    /// 깨진 사진 링크를 남겼다.
    ///
    /// 첨부는 `data:` 주소에 든 것 · 클립보드의 서식 있는 글(RTFD)에 든 것을 **문서 차례대로** 맞춘다. 웹 주소의 사진은
    /// 받아오지 않고(이 앱은 통신하지 않는다) 주소 그대로 링크로 둔다. 짝을 못 찾은 자리는 지운다 —
    /// 엉뚱한 것을 엉뚱한 자리에 넣지 않는다 (`HTMLMarkdown.fillImages`).
    private func placeAttachments(_ markdown: String, slots: [HTMLMarkdown.ImageSlot],
                                  pasted: MarkdownTextView.PastedItem) -> (text: String, saved: Int) {
        guard !slots.isEmpty else { return (HTMLMarkdown.fillImages(markdown, links: []), 0) }
        // 첨부를 쓰는 자리(웹 · `data:` 주소가 아닌 자리)와 짝 — **이름으로 먼저, 남은 것은 차례로** (243 · `PastedFile.matches`).
        // 메모는 동영상을 `<object>`, 사진을 `<img>` 로 싣는다 — 차례로만 짝지었더니 첫 첨부(동영상)가 사진 자리에 들어갔다.
        let wanted: [String?] = slots.map { slot in
            let lowered = slot.src.lowercased()
            return lowered.hasPrefix("http://") || lowered.hasPrefix("https://") || lowered.hasPrefix("data:") ? nil : slot.src
        }
        let attachments: [MarkdownTextView.Attachment] = wanted.contains { $0 != nil } ? pasted.loadAttachments() : []
        let pairing = PastedFile.matches(slots: wanted, names: attachments.map(\.name))
        let folder = noteFolderForLink
        let assets = folder.isEmpty ? "assets" : folder + "/assets"
        var taken = Set(vaultPaths.map { $0.lowercased() })
        let stem = ImageImport.stem() + "-" + Self.pasteClock.string(from: Date())
        var sequence = 0
        var writes: [PastedWrite] = []
        var links: [String?] = []
        /// 겹치지 않는 경로 — `numbered` 면 언제나 `-1` 부터(날짜 이름), 아니면 이름 그대로 먼저 · 겹치면 `-2` 부터(원래 이름).
        func reserve(_ base: String, _ ext: String, numbered: Bool) -> String {
            var path = numbered ? "" : assets + "/" + base + "." + ext
            var n = numbered ? 0 : 1
            while path.isEmpty || taken.contains(path.lowercased()) {
                n += 1
                if numbered { sequence += 1 }
                path = assets + "/" + base + "-\(numbered ? sequence : n)." + ext
            }
            taken.insert(path.lowercased())
            return path
        }
        func relative(_ path: String) -> String { String(path.dropFirst(folder.isEmpty ? 0 : folder.count + 1)) }
        func size(_ data: Data) -> String { ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file) }
        for (index, slot) in slots.enumerated() {
            let lowered = slot.src.lowercased()
            if lowered.hasPrefix("http://") || lowered.hasPrefix("https://") {
                links.append(ImageImport.markdownImage(path: slot.src))
                pastedAttachmentNotes.append("웹 사진 · 주소 그대로")
                continue
            }
            var data: Data?
            var name: String?
            if lowered.hasPrefix("data:") {
                data = lowered.hasPrefix("data:image/") ? Self.dataURIContents(slot.src) : nil
            } else if let k = pairing[index] {
                data = attachments[k].data
                name = attachments[k].name
            }
            guard let data else {
                links.append(nil)
                pastedAttachmentNotes.append("못 읽음" + (name.map { " · " + $0 } ?? ""))
                continue
            }
            switch ImageImport.pastedKind(of: data, name: name) {
            case .image(let ext):
                let path = reserve(stem, ext, numbered: true)
                writes.append(PastedWrite(path: path, data: data, shrink: ext == "jpg"))
                links.append(ImageImport.markdownImage(path: relative(path)))
                pastedAttachmentNotes.append("사진 · \(ext) · \(size(data))")
            case .file(let ext):
                let label = PastedFile.label(fileName: name, ext: ext, fallback: String(localized: "첨부"))
                let base = Paths.safeFileName(Paths.baseName(label), fallback: stem)
                let path = reserve(base, ext, numbered: false)
                writes.append(PastedWrite(path: path, data: data, shrink: false))
                links.append(ImageImport.markdownLink(label: label, path: relative(path)))
                pastedAttachmentNotes.append("파일 · \(ext) · \(label) · \(size(data))")
            case .unknown:
                links.append(nil)
                pastedAttachmentNotes.append("모르는 첨부 · 넣지 않음" + (name.map { " · " + $0 } ?? "") + " · \(size(data))")
            }
        }
        let using = wanted.compactMap { $0 }.count
        if !attachments.isEmpty, attachments.count != using {
            pastedAttachmentNotes.append("자리 \(using)개 · 첨부 \(attachments.count)개 — 수가 다르다")
        }
        if !writes.isEmpty { writePastedFiles(writes) }
        return (HTMLMarkdown.fillImages(markdown, links: links), writes.count)
    }

    private struct PastedWrite {
        let path: String
        let data: Data
        /// 사진기 사진(JPEG · HEIC)을 사진 넣기와 같이 줄여 JPEG 로.
        let shrink: Bool
    }

    private static let pasteClock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HHmmss"
        return formatter
    }()

    /// `data:image/png;base64,…` 의 사진. base64 가 아니면 읽지 않는다.
    private static func dataURIContents(_ uri: String) -> Data? {
        guard let comma = uri.firstIndex(of: ","), uri[..<comma].lowercased().hasSuffix(";base64") else { return nil }
        return Data(base64Encoded: String(uri[uri.index(after: comma)...]), options: .ignoreUnknownCharacters)
    }

    /// 정해 둔 이름으로 첨부를 쓴다. 사진기 사진은 사진 넣기와 같이 줄여 JPEG 로, PNG · GIF · 녹음 · 문서는 그대로.
    private func writePastedFiles(_ writes: [PastedWrite]) {
        guard let store else { return }
        Task { [weak self] in
            var failed = 0
            for item in writes {
                let data: Data?
                if item.shrink {
                    let original = item.data
                    data = await Task.detached(priority: .userInitiated) { ImageImport.jpeg(from: original) }.value
                } else {
                    data = item.data
                }
                guard let data else {
                    failed += 1
                    continue
                }
                do {
                    try await store.writeData(data, to: item.path)
                } catch {
                    failed += 1
                }
            }
            guard let self else { return }
            self.log("붙여넣기: 첨부 \(writes.count - failed)개 저장" + (failed > 0 ? " · \(failed)개 실패" : ""))
            if failed > 0 { self.report(String(localized: "붙여넣은 첨부 \(failed)개를 저장하지 못했습니다.")) }
            self.refreshVaultPaths()
        }
    }

    /// 지금 노트가 든 폴더 — 링크는 여기서 보는 상대 경로다.
    private var noteFolderForLink: String {
        Paths.directory(of: selectedNote?.relativePath ?? "")
    }

    /// **없는 제목이면 새 노트를 만들어 연결한다** (147, 사용자 — 애플 메모처럼).
    /// 지금 노트와 **같은 폴더**에 만든다.
    func createNoteAndLink(named raw: String) {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let store else { return }
        let folder = selectedFolder
        Task { [weak self] in
            do {
                // **첫 줄이 곧 제목이다** (107 · T6) — 만들 때 그 줄을 넣어 둔다.
                let path = try await store.createNote(named: name, in: folder,
                                                      text: "# " + name + "\n\n")
                guard let self else { return }
                self.format(.link(title: name, path: path, noteFolder: self.noteFolderForLink))
                self.linkCandidates = []
                await self.reloadNotes()
            } catch {
                self?.report(String(localized: "새 노트를 만들지 못했습니다. ") + error.localizedDescription)
            }
        }
    }

    /// **커서 자리에 지금 걸려 있는 표시** (128, 사용자 — *선택이 되었는지 안 보인다*).
    /// 도구 띠가 이것을 보고 눌린 모습으로 그린다.
    @Published var activeFormats = Formatting.Active()

    func format(_ kind: FormatRequest.Kind) {
        formatRequest = FormatRequest(kind: kind)
    }

    /// 하드웨어 키보드의 ⌘B · ⌘I · ⌘K (230). 도구 띠의 굵게 · 기울임 · 링크 단추와 **같은 함수**를 부른다 — 길을 새로 내지 않는다.
    func shortcut(_ key: MarkdownTextView.Shortcut) {
        switch key {
        case .bold: format(.wrap(.bold))
        case .italic: format(.wrap(.italic))
        case .link: startLinkingExistingFile()
        case .stamp: insertDateStamp()
        }
    }

    /// **날짜 · 시각 넣기** (308, 2026-11-06 사용자 — *같은 노트에 계속 업데이트가 많아. 주간이슈 같은 것.*). 커서 자리에 제 줄로
    /// `2026-11-06 (금) 14:20` 한 줄 — 띠의 단추와 ⌘⇧D 가 같은 길. 읽기 화면에서는 아무 일도 없다 (넣을 편집기가 없다).
    func insertDateStamp() {
        guard !isReading, selectedNoteID != nil else { return }
        insertion = Insertion(text: Self.dateStamp())
    }

    /// `2026-11-06 (금) 14:20` — 요일은 기기 언어로 (영어면 `Fri`).
    static func dateStamp(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "yyyy-MM-dd (EEE) HH:mm"
        return formatter.string(from: date)
    }

    /// **외장 자판으로 이전 · 다음 노트** (309) — 목록의 차례(고정 → 나머지) 그대로. 보던 노트가 없으면 첫 노트.
    /// 여는 길은 찾기 · 링크와 같은 `open(relativePath:)` (쓰던 글 저장 · 모드).
    func selectNeighborNote(step: Int) async {
        let ordered = pinnedNotes + looseNotes
        guard !ordered.isEmpty else { return }
        let target: NoteSummary
        if let current = selectedNoteID, let index = ordered.firstIndex(where: { $0.relativePath == current }) {
            let next = index + step
            guard ordered.indices.contains(next) else { return }
            target = ordered[next]
        } else {
            target = step < 0 ? ordered[ordered.count - 1] : ordered[0]
        }
        await open(relativePath: target.relativePath)
    }

    /// **태그로 찾기** (301) — 읽기 화면의 `#태그` 를 누르면. 찾기 칸은 하나(`searchText`)고, 어디서 열지는 화면이 ⌘F 와 같은 길로 정한다.
    @Published var searchJumpRequestedAt: Date?
    func requestSearch(_ text: String) {
        searchText = text
        searchJumpRequestedAt = Date()
    }

    /// **앱을 열면 마지막으로 보던 노트로** (302). **꺼짐이 기본** — 지금까지처럼 폴더 화면으로 연다.
    @Published var opensLastNote: Bool = UserDefaults.standard.bool(forKey: "open.last") {
        didSet { UserDefaults.standard.set(opensLastNote, forKey: "open.last") }
    }
    /// 마지막으로 고른 노트의 경로 — `selectedNoteID` 가 바뀔 때마다 적는다. 폴더를 바꿔도 남는다.
    ///
    /// **앱이 켜질 때 한 번 읽어 둔다** (빌드 149, 2026-11-07 사용자 — *아이패드에서 앱을 열면 마지막 노트로가 동작하지 않아*). 아이패드는
    /// `start` 가 목록을 읽으며 **첫 노트를 저절로 고른다**(`autoSelectsFirstNote` — 상세 칸이 비지 않게). 그 고르기가 `selectedNoteID` 의
    /// `didSet` 으로 `last.note` 를 첫 노트로 **덮어써**, 그 뒤에 읽으면 이미 첫 노트였다 — 열 것이 없었다. 아이폰은 저절로 고르지 않아 안 걸렸다.
    /// 모델이 생길 때(어떤 노트도 고르기 전) 읽은 값을 쓴다.
    let lastNotePath: String? = UserDefaults.standard.string(forKey: "last.note")
    /// **337 — 앱을 열면 마지막 노트가 한 번에** (2026-12-02 사용자 — *폴더 보여주고 노트 선택해서 보여주는 과정으로 인해서 뭔가 사람이
    /// 자동화시켜놓은 듯한 부자연스러운 느낌 … 마치 미리보기가 열리듯이 빠르고 자연스럽게 한번에*). 예전에는 폴더 전체를 훑은 **뒤에** 열어,
    /// 폴더 화면 → 기다림 → 목록 칸 → 노트 칸이 차례로 보였다. 이제 폴더가 서자마자 **그 노트의 폴더 하나만** 읽어 먼저 열고,
    /// 그동안 바깥 화면은 시작 화면과 같은 종이 바탕(`launchCover`)으로 가린다. 폴더 전체 훑기 · 색인은 그 뒤 뒤에서.
    @Published private(set) var launchCover = false
    /// 마지막 노트를 먼저 열었다 — 바깥 화면이 아이폰의 칸을 노트 칸으로 세우고(`preferredCompactColumn`) 가리개를 걷는다.
    @Published private(set) var openedAtLaunch = false
    private var launchOpenPending = false

    /// 가리개를 걷는다 — 바깥 화면이 노트가 선 뒤에, 또는 안전망으로 몇 초 뒤에.
    func liftLaunchCover() {
        if launchCover { launchCover = false }
    }

    /// 폴더가 선 직후(`use`) 한 번 — 노트가 있고 · 기기에 내려와 있을 때만. 아니면 가리개를 바로 걷고 지금까지의 길(`openLastNote`)로.
    private func openLastNoteFirst() async {
        defer { if !openedAtLaunch { launchCover = false } }
        guard opensLastNote, let store, let path = lastNotePath else { return }
        guard await store.existingPaths(among: [path]).contains(path) else { return }
        // 아직 안 내려온 노트(iCloud)는 받기를 기다리며 가리개 뒤에 멈춰 있지 않는다 — 지금까지처럼 연다.
        guard let summary = await store.summary(of: path), summary.isDownloaded else {
            log("마지막 노트가 아직 안 내려와 먼저 열지 않음: \(path)")
            return
        }
        await reloadPins()
        selectedFolder = Paths.directory(of: path)
        await reloadNotes(switchingFolder: true)
        guard let commit = await prepareOpen(relativePath: path) else { return }
        commit()
        openedAtLaunch = true
        log("마지막 노트를 먼저 엶: \(path)")
    }

    /// **마지막으로 보던 노트를 연다** (302) — 앱이 선 직후 바깥 화면(`RootView`)이 한 번 부른다.
    ///
    /// 빌드 148 은 이 일을 **폴더 목록 화면**의 `.task(id:)` 에 걸었다 — 아이폰은 앱이 열릴 때 그 위에 노트 목록이 덮여 있어
    /// 화면이 *사라진* 상태고, 사라진 화면의 `.task` 는 돌지 않는다. 사용자가 뒤로 가기를 눌러 폴더 목록이 다시 나타나야 그제야
    /// 돌았다 (2026-11-07 사용자 화면 녹화 — *좌측 상단의 뒤로 가기를 눌러야 한다는 것이 문제야*). 어느 칸이 보이든 사는 곳은
    /// 모델뿐이다 — `파일` 앱에서 열기(`open(fileURL:)`)와 같은 자리에서 폴더를 바꾸고, 노트는 찾기 결과와 같은 길(`prepareOpen`)로 연다.
    /// 그 폴더의 목록을 **먼저 읽는다** — 목록에 없는 채로 고르면 *링크를 따라온 노트* 줄이 선다.
    func openLastNote(path chosen: String? = nil) async {
        // 346 — 단축어는 설정(*마지막 노트로 열기*)과 상관없이 연다 — 그래서 경로를 건넨다.
        guard chosen != nil || opensLastNote, let store, let path = chosen ?? lastNotePath else { return }
        // 지웠거나 옮긴 노트면 **조용히** 폴더 화면으로 — `prepareOpen` 의 *링크가 가리키는 노트가 없습니다* 띠를 앱이 켜지자마자 띄우지 않는다.
        guard await store.existingPaths(among: [path]).contains(path) else {
            log("마지막 노트가 없어 폴더 화면으로: \(path)")
            return
        }
        let folder = Paths.directory(of: path)
        if folder != selectedFolder {
            selectedFolder = folder
            await reloadNotes(switchingFolder: true)
        }
        guard let commit = await prepareOpen(relativePath: path) else { return }
        commit()
        log("마지막 노트로 엶: \(path)")
    }

    // MARK: - 노트 안에서 찾기 (304 · 314)

    /// 읽기 · 쓰기 화면의 **iOS 찾기 막대**(`UIFindInteraction`)에게 하는 말. 보이는 화면 하나가 받아 처리하고 `nil` 로 되돌린다
    /// (`findHandled`) — 남겨 두면 읽기 ↔ 쓰기를 오갈 때 새로 선 화면이 같은 말을 또 받는다.
    struct FindRequest: Equatable {
        enum Kind: Equatable {
            /// 찾기 막대를 연다. 낱말이 있으면 채우고 첫 자리로 (314).
            case open(String?)
            case next
            case previous
        }
        let id = UUID()
        let kind: Kind
    }
    @Published var findRequest: FindRequest?

    /// ⌘⇧F · ··· 메뉴 (304). 쓰기 화면에서는 막대에서 **바꾸기**도 된다 (2026-11-07 사용자 — *바꾸기도 넣자*).
    func findInNote(_ text: String? = nil) {
        guard selectedNoteID != nil else { return }
        findRequest = FindRequest(kind: .open(text))
    }

    /// ⌘G · ⌘⇧G — 다음 · 이전 찾은 곳.
    func findAgain(forward: Bool) {
        guard selectedNoteID != nil else { return }
        findRequest = FindRequest(kind: forward ? .next : .previous)
    }

    func findHandled() { findRequest = nil }

    /// **찾기로 연 노트에서 미리 찾을 낱말** (314). 모든 노트에서 찾기의 말에서 `tag:` · `path:` 거르개를 빼고 **맨 앞 낱말** 하나 —
    /// 낱말 가르기는 색인이 쓰는 것(`SearchQueryParser`) 하나다 (CLAUDE §1). 찾을 낱말이 없으면 `nil`.
    static func inNoteTerm(_ query: String) -> String? {
        let parsed = SearchQueryParser.parse(query)
        let terms = parsed.ftsTerms + parsed.likeTerms
        let raw = Paths.normalized(query)
        return terms.min { a, b in
            (raw.range(of: a)?.lowerBound ?? raw.endIndex) < (raw.range(of: b)?.lowerBound ?? raw.endIndex)
        }
    }

    /// 찾기 결과로 노트를 연 **뒤에** 부른다 (314) — 결과를 고른 그 말로 노트 안 찾기를 연다.
    func findAfterSearch(_ query: String) {
        // 344 — 자음만 친 말(`ㅎㅇㄹ`)은 노트 안 글자와 안 맞는다. 찾기 막대를 *0개* 로 여는 대신 그냥 연다.
        guard HangulInitials.query(query) == nil, let term = Self.inNoteTerm(query) else { return }
        findInNote(term)
    }

    // MARK: - 노트 지도 (329 · 330)

    /// 지도 한 판 — 시트가 열릴 때 · 숨긴 말이 바뀔 때 다시 만든다. 셈은 Core `NoteMap` (파이썬 쌍둥이 · 정답표).
    struct NoteMapSnapshot: Sendable {
        let model: NoteMap.Model
        /// 오늘 — 1970-01-01 부터 센 날 (기기 달력).
        let today: Int
        /// 본문을 아직 못 받아 셈에서 빠진 노트 수 (245).
        let titleOnly: Int
        /// 노트 줄을 그릴 제목 · 고친 시각.
        let notes: [String: NoteSummary]
    }

    /// **지도에서 고른 노트를 연다** — 시트를 닫고 이 요청을 남기면 폴더 화면이 찾기 결과와 같은 길(`openFromFolders`)로 연다.
    /// 시트는 폴더 화면 밖에서 떠서 그 화면의 칸 선택을 못 만진다.
    struct NoteMapOpen: Equatable {
        let id = UUID()
        let path: String
        let keyword: String
    }

    @Published var noteMapOpen: NoteMapOpen?
    /// 지도 시트가 실제로 화면에 섰나 — 시트 화면이 `onAppear` 에서 켠다. CI(`-noteMap`)가 시트가 버려졌는지 본다.
    var noteMapVisible = false
    /// 지도에서 뺀 말 — `.여백/숨긴말.json`.
    @Published private(set) var hiddenWords: [String] = []

    func showNoteMap() {
        guard sheet == nil else { return }
        sheet = .noteMap
    }

    /// 색인에서 노트마다 낱말 꼴을 읽어 모델을 만든다. 색인 전이면 빈 지도.
    func loadNoteMap() async -> NoteMapSnapshot? {
        guard let index else { return nil }
        let hidden = await store?.readHiddenWords() ?? []
        if hidden != hiddenWords { hiddenWords = hidden }
        let (rows, titleOnly, notes) = await index.noteMapRows()
        let model = await Task.detached(priority: .userInitiated) { NoteMap.Model(rows: rows, hidden: Set(hidden)) }.value
        return NoteMapSnapshot(model: model, today: SearchIndex.localDay(.now), titleOnly: titleOnly, notes: notes)
    }

    func hideWord(_ word: String) async {
        guard let store else { return }
        hiddenWords = await store.writeHiddenWords(hiddenWords + [word], mergingDisk: true)
    }

    func unhideWord(_ word: String) async {
        guard let store else { return }
        hiddenWords = await store.writeHiddenWords(hiddenWords.filter { $0 != word }, mergingDisk: false)
    }

    func openFromNoteMap(path: String, keyword: String) {
        sheet = nil
        noteMapOpen = NoteMapOpen(path: path, keyword: keyword)
    }

    // MARK: - 노트 정보 (315)

    /// ··· 메뉴 · ⌘⇧I. 셈은 Core `NoteStats` (파이썬 쌍둥이 · 정답표) — 지금 글(`draft`)로 센다. 쓰는 중이면 저장 전 글도 들어간다.
    func showNoteInfo() {
        guard selectedNoteID != nil, sheet == nil else { return }
        sheet = .noteInfo
    }

    // MARK: - 머리글로 건너뛰기 (345)

    /// ··· → 살펴보기 · ⌘⇧O.
    func showHeadings() {
        guard selectedNoteID != nil, sheet == nil else { return }
        sheet = .headings
    }

    /// 지금 노트의 머리글 — 쓰는 중인 글까지. 읽기 화면은 이 글로 그려졌다 (자리 잇기 `translate` 와 같은 글).
    var currentHeadings: [NoteHeading] {
        NoteHeadings.headings(markdown: draft.isEmpty ? noteText : draft)
    }

    /// 머리글을 골랐다 — 시트를 닫고 **읽기 ↔ 쓰기 자리 잇기(176)와 같은 길**로 그 자리에 간다. 쓰기 화면은 줄 번호로,
    /// 읽기 화면은 블록 순번으로 (`NoteHeading`). 블록 표가 안 붙은 페이지(`LineMap` 이 물러선 글)는 줄 비율로 어림한다.
    func jump(to heading: NoteHeading) {
        sheet = nil
        let text = draft.isEmpty ? noteText : draft
        let total = max(1, text.components(separatedBy: "\n").count - 1)
        var spot = Spot(ratio: min(1, Double(heading.line) / Double(total)))
        if isReading { spot.block = heading.block } else { spot.line = heading.line }
        let restore = SpotRestore(spot: spot)
        log("머리글로: 줄 \(heading.line) · 블록 \(heading.block) · \(isReading ? "읽기" : "쓰기")")
        // 시트가 내려가는 동안 화면이 다시 그려진다 — 내려간 뒤에 자리를 준다.
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            self?.spotToRestore = restore
        }
    }

    /// 노트 정보 시트가 보는 글 — 쓰는 중인 것까지.
    var currentNoteText: String { draft }

    // MARK: - 새 노트 이름을 오늘 날짜로 (303)

    /// **새 노트 이름을 오늘 날짜로** (303 · 설정 → 노트 · 꺼짐 기본). 일기 · 회의록처럼 날짜로 이름 짓는 노트 — `# 새 노트` 를 지우고
    /// 날짜를 치던 일을 없앤다. 같은 날 둘째 노트는 저장소가 `2026-11-07 2` 로 비켜 간다 (`createNote`).
    @Published var namesNewNotesByDate: Bool = UserDefaults.standard.bool(forKey: "new.dated") {
        didSet { UserDefaults.standard.set(namesNewNotesByDate, forKey: "new.dated") }
    }

    static func todayNoteName(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    // MARK: - 공유로 새로 온 노트 (311)

    /// **공유로 받아 아직 안 연 노트** (311) — 목록에 *새로 옴* 이 선다. 새 노트로 넣었거나 끝에 덧붙인 노트. 열면 뗀다
    /// (`selectedNoteID` 의 `didSet`). 앱 설정에만 둔다 — 파일은 건드리지 않는다 (ADR-0001). 이름을 바꾸거나 옮기면 표시가 없어진다.
    @Published private(set) var freshShared: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "share.fresh") ?? []) {
        didSet { UserDefaults.standard.set(Array(freshShared), forKey: "share.fresh") }
    }

    func isFreshShared(_ path: String) -> Bool { freshShared.contains(path) }

    /// **노트 목록의 차례** (305) — 최근 고친 순(기본) · 이름순. 차례를 정하는 자리는 `splitNotes` 하나다 (CLAUDE §1).
    @Published var sortsByName: Bool = UserDefaults.standard.bool(forKey: "list.byName") {
        didSet {
            UserDefaults.standard.set(sortsByName, forKey: "list.byName")
            splitNotes()
        }
    }

    /// **시험 도구를 보여 줄까** (122 · T11). **꺼짐이 기본.**
    ///
    /// 진단 화면에는 두 종류가 섞여 있었다 — 무엇이 어긋났나(쓰는 사람)와 시험 도구
    /// (만드는 사람). 뒤엣것은 **누르면 자료를 만든다** — 노트 300개는 iCloud 에 20MB 를
    /// 올린다. 그래서 기본으로 감추고 설정에서 켜야 보이게 한다.
    @Published var showsTestTools: Bool = UserDefaults.standard.object(forKey: "tools.visible") as? Bool ?? false {
        didSet { UserDefaults.standard.set(showsTestTools, forKey: "tools.visible") }
    }
    /// **노트를 열 때 읽기 모드로 시작할까** (124, 사용자 — *평소에는 읽기 모드로 보고
    /// 편집은 회의 뒤나 자료를 쓸 때만 쓴다*). **꺼짐이 기본** — 지금까지의 동작 그대로다.
    /// `bool(forKey:)` 로 읽는다 — 실행 인자 `-mode.reading YES` (CI · 264)도 켠 것으로 읽힌다. 없으면 `false` 로 예전과 같다.
    @Published var opensInReadingMode: Bool = UserDefaults.standard.bool(forKey: "mode.reading") {
        didSet { UserDefaults.standard.set(opensInReadingMode, forKey: "mode.reading") }
    }
    /// 이번에 여는 노트의 모드는 **부른 쪽이 이미 정했다** (124). 새 노트는 쓰려고 만든
    /// 것이고 `왔던 노트` 는 떠날 때의 모드를 되살린다 — 위 스위치가 그것을 덮으면 안 된다.
    /// 한 번 쓰이고 저절로 풀린다.
    private var modeAlreadyChosen = false

    /// 위 토글. **쓰기가 기본**이다 (설계서 §14-6).
    @Published var isReading = false {
        didSet {
            // 쓰는 동안 미뤄 둔 읽기 페이지를 그린다 (229). 읽기로 넘기는 단추는 넘기기 **전에** 그려 두므로 여기는 그 밖의 길이다.
            guard isReading, !oldValue, pageIsStale, let path = draftPath else { return }
            let text = isDirty ? draft : noteText
            Task { [weak self] in await self?.renderReading(path: path, text: text) }
        }
    }
    /// 읽기 페이지가 지금 글보다 낡았나 (229) — 쓰는 동안 저장이 페이지를 다시 그리지 않고 이것만 켠다.
    private var pageIsStale = false
    /// 이름을 바꾸는 중인 노트 · 새 이름. 화면의 알림창이 이것을 본다.
    @Published var renaming: NoteSummary?
    /// **어느 노트를 어느 폴더로 옮길까** (T1). 링크를 고칠지 물어보는 창이 이것으로 뜬다.
    struct Move: Identifiable, Equatable {
        let note: NoteSummary
        let folder: String
        let links: Int
        /// 같이 옮길 첨부 수 (291) — 확인창이 먼저 알린다. 옮길 때 다시 센다 (그 사이 바뀌었을 수 있다).
        var attachments: Int = 0
        var id: String { note.relativePath + "→" + folder }
    }
    /// 폴더를 고르는 창 (아이폰 — 줄을 밀어 `이동`).
    @Published var movingNote: NoteSummary?
    /// 고칠 링크가 있어 물어보는 창.
    @Published var moveConfirm: Move?
    @Published var renameText = ""
    /// 지울지 묻는 중인 노트. **모든 삭제에 확인** (CLAUDE.md §1).
    @Published var trashing: NoteSummary?

    /// 이름을 바꾸는 중인 하위 폴더 · 지울지 묻는 중인 하위 폴더 (사용자 요청, 빌드 17).
    @Published var renamingFolder: FolderSummary?
    @Published var folderRenameText = ""
    @Published var trashingFolder: FolderSummary?
    /// 다른 폴더 안으로 옮기는 중인 폴더 (204). 폴더 화면이 고르는 창을 띄운다.
    @Published var movingFolder: FolderSummary?
    /// 영구 삭제를 묻는 중인 대상 · 사용자가 친 확인 문구. **되돌릴 수 없는 유일한
    /// 삭제**라 설계서 §7.1 대로 `지우기` 를 그대로 쳐야만 지운다 (51).
    @Published var purging: Purge?
    @Published var purgeText = ""

    enum Purge: Identifiable {
        case all
        case one(NoteSummary)
        /// 휴지통의 폴더 하나 (292).
        case folder(TrashFolder)

        var id: String {
            switch self {
            case .all: return "*"
            case .one(let note): return note.id
            case .folder(let folder): return "📁" + folder.folder
            }
        }
    }

    /// 영구 삭제 확인 문구. 화면과 검사가 같은 값을 본다.
    static let purgeConfirmation = String(localized: "지우기")

    /// 편집기가 커서 자리에 넣어야 할 글. 사진을 고르면 여기 링크가 실린다.
    /// `Identifiable` 인 이유: 같은 글을 두 번 넣어도 새 요청으로 보이게.
    @Published var insertion: Insertion?

    struct Insertion: Identifiable, Equatable {
        let id = UUID()
        let text: String
    }

    /// 지금 떠 있는 시트. **하나로 모아 둔다** — `.sheet` 를 한 뷰에 여러 개
    /// 걸면 마지막 것만 뜬다 (SwiftUI 의 오랜 함정).
    @Published var sheet: Sheet?

    enum Sheet: Identifiable {
        case settings
        case diagnostics
        /// `파일` 앱이 건넨, 내 폴더 **밖**의 파일. 가져올지 물어야 한다.
        case incoming(IncomingFile)
        /// 첨부 미리보기 (QuickLook). 폴더 안 파일의 절대 URL.
        case preview(URL)
        /// 공유 시트 — 임시 폴더에 만든 `.md` 하나 또는 `.zip` 하나 (설계서 §7.6).
        case share(URL)
        /// **이미 있는 파일 고르기** (145). 고르면 링크만 넣는다 — 사본은 안 만든다.
        case linkFile
        /// **안 열리는 링크 보기** (146). 찾아 주기만 한다 — 고치지 않는다.
        case brokenLinks
        /// **코드 상자 크게 보기** (237). 줄을 접지 않고 가로 · 세로로 민다.
        case code(index: Int, block: CodeBlockText)
        /// **어디서나 찾기** (286). 노트를 연 채 · 폴더 칸을 접은 채 · ⌘F 로 칸이 안 보일 때.
        case search
        /// **노트 정보** (315) — 글자 · 낱말 · 문단 · 할 일 · 읽는 시간 · 파일.
        case noteInfo
        /// **노트 지도** (329 · 330) — 기간별 키워드 · 키워드 하나 중심의 작은 관계도.
        case noteMap
        /// **머리글로 건너뛰기** (345) — 지금 노트의 머리글 목록. 고르면 그 자리로.
        case headings
        /// **새 폴더** (361) — 이름과 만들 곳(맨 위 · 최상위 폴더)을 고르는 화면. 모든 입구가 이 하나.
        case newFolder

        var id: String {
            switch self {
            case .settings: return "settings"
            case .diagnostics: return "diagnostics"
            case .incoming(let file): return "incoming-\(file.id)"
            case .preview(let url): return "preview-\(url.path)"
            case .share(let url): return "share-\(url.path)"
            case .linkFile: return "linkFile"
            case .brokenLinks: return "brokenLinks"
            case .search: return "search"
            case .noteInfo: return "noteInfo"
            case .noteMap: return "noteMap"
            case .headings: return "headings"
            case .newFolder: return "newFolder"
            case .code(let index, _): return "code-\(index)"
            }
        }
    }
    /// 지금 쓰는 폴더의 실제 경로. 진단에만 쓴다.
    @Published private(set) var rootPath = ""

    /// 아이패드(regular 폭)는 상세 칸이 비어 있으면 어색하므로 첫 노트를 미리 고른다.
    /// **아이폰(compact)은 고르지 않는다** — 고르면 앱이 목록이 아니라 노트로 열린다
    /// (빌드 2 스크린샷에서 잡혔다). ADR-0006 의 "같은 자료를 넓은 화면으로".
    var autoSelectsFirstNote = false

    let launch: LaunchOptions
    private var store: FolderStore?
    /// **이 노트를 가리키는 노트** (212). 폴더 전체를 읽어 세므로 **노트가 바뀌거나 읽기로 넘어갈 때만** 다시 센다 —
    /// 2초마다 도는 자동 저장이 읽기 화면을 다시 그릴 때는 센 것을 그대로 쓴다.
    /// `backlinksOwner` — 지금 목록이 누구의 것인가 (그 노트일 때만 그린다). `backlinksCounted` — 어느 노트를 세기 시작했나
    /// (지금 노트가 아니면 다시 센다 · 읽기로 넘어갈 때 비운다).
    private var backlinks: [String] = []
    private var backlinksOwner: String?
    private var backlinksCounted: String?
    private var backlinksTask: Task<Void, Never>?
    /// 검색 색인 — 폴더마다 하나. 캐시다 (ADR-0003).
    private var index: SearchIndex?

    /// **지금 글이 어느 파일의 것인가.** `selectedNote` 를 보지 않는 이유는,
    /// 사용자가 노트를 바꾸면 그 값이 먼저 바뀌어 **이전 글이 새 파일에 덮일** 수
    /// 있기 때문이다. 저장은 언제나 이 경로로 간다.
    private var draftPath: String?
    /// 글을 읽었을 때 · 마지막으로 썼을 때의 파일 도장. 저장 직전에 견준다 (A15).
    private var draftStamp: FileStamp?
    private var autosave: Task<Void, Never>?
    /// 앞에 선 저장. 새 저장은 이것이 끝난 뒤에 쓴다 (빌드 29 · 4번).
    private var saveChain: Task<Void, Never>?
    /// 지금 쓰고 있나. 쓰는 도중에 다시 불린 저장은 제 차례를 기다리지 않는다.
    private var isWriting = false
    /// **편집기의 정체성.** 파일을 실제로 읽어 편집기에 새 글을 넣을 때만 바뀐다.
    /// 경로를 정체성으로 쓰면 제목 따라 이름이 바뀔 때(54) 편집기가 글을 갈아 끼우며
    /// 커서와 키보드를 잃는다. 이름이 바뀌어도 글은 같다 — 정체성도 같다.
    @Published private(set) var editorSession = UUID()

    /// 폴더를 잡기 전에 `파일` 앱이 먼저 건넨 파일. 폴더가 서면 그때 연다.
    private var pendingOpen: URL?

    /// 웹뷰가 `yb://` 로 파일을 읽어 갈 곳.
    var assetProvider: AssetProvider? { store }

    init(launch: LaunchOptions = .fromProcess()) {
        self.launch = launch
        self.isReading = launch.readingMode
        // 337 — 마지막 노트로 열 때만 가리개를 처음부터 세운다 (첫 그림에 폴더 화면이 비치지 않게). CI 가 다른 화면을 찍는 인자면 하지 않는다.
        let wantsLastNote = UserDefaults.standard.bool(forKey: "open.last") && UserDefaults.standard.string(forKey: "last.note") != nil
            && launch.searchTerm == nil && !launch.newNote && !launch.openFirstNote && !launch.noteMap && !launch.searchSheet
            && !launch.folderSearch && !launch.attachmentTest && !launch.showDiagnostics && !launch.showSettings
        self.launchOpenPending = wantsLastNote
        self.launchCover = wantsLastNote
        if launch.showDiagnostics {
            self.sheet = .diagnostics
        } else if launch.showSettings {
            self.sheet = .settings
        }
    }

    var isSample: Bool { kind == .sample }

    var selectedNote: NoteSummary? {
        // 링크를 따라온 노트가 먼저다 — 목록(`notes`)에는 없을 수 있다 (T7).
        if let linked = linkedNote, linked.id == selectedNoteID { return linked }
        return selectedNoteID.flatMap { notesByPath[$0] }
    }

    var folderName: String {
        // 화면 상단 제목은 **폴더 이름**이다 (설계서 §0).
        // (a) iCloud 컨테이너의 실제 폴더명은 `Documents` 라 제목으로 쓸 수 없다.
        //     `Files` 앱에 보이는 이름과 같은 것을 쓴다 — Info.plist 에서 읽으므로
        //     이름이 사는 곳이 늘지 않는다.
        if kind == .iCloudContainer, let name = FolderSource.iCloudFolderName {
            return name
        }
        guard let root = store?.root else { return String(localized: "기록") }
        let name = Paths.normalized(root.lastPathComponent)
        return name.isEmpty ? String(localized: "기록") : name
    }

    func start() async {
        guard store == nil else { return }
        let choice = await FolderSource.current(launch: launch)
        if choice.staleBookmark {
            // **조용히 넘어가지 않는다.** 폴더가 옮겨졌거나 지워졌거나 권한이 끊긴 것이다.
            log("고른 폴더를 더는 열 수 없어 \(choice.kind.label) 폴더로 돌아옴")
            lastError = String(localized: "고른 폴더를 더는 열 수 없어 \(choice.kind.label) 폴더로 돌아왔습니다. 설정 → 폴더에서 다시 고를 수 있습니다.")
        }
        await use(choice)
    }

    // MARK: - (b) 폴더 고르기 (ADR-0002)

    /// 문서 선택 창에서 고른 폴더로 **옮겨 탄다.** 지금 글을 먼저 저장하고, 북마크를 기억한 뒤
    /// 그 폴더를 연다. 옵시디언 볼트처럼 이미 있는 폴더가 여기로 들어온다.
    func chooseFolder(_ picked: URL) async {
        await save()
        do {
            let url = try FolderSource.adopt(picked)
            log("폴더를 고름: \(url.lastPathComponent)")
            await use(FolderChoice(url: url, kind: .userChosen, iCloudAvailable: iCloudAvailable, attempts: 0))
            lastError = nil
            sheet = nil
        } catch {
            lastError = String(localized: "그 폴더를 열지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 고른 폴더를 잊고 (a) iCloud 폴더로 **돌아간다.** 고른 폴더의 파일은 그대로 남는다.
    func returnToDefaultFolder() async {
        await save()
        FolderSource.forget()
        log("고른 폴더를 잊고 기본 폴더로 돌아감")
        await use(await FolderSource.current(launch: launch))
        lastError = nil
    }

    /// 기기 안 폴더로 물러나 있는가. 이 상태에서는 `Files` 앱에 폴더가 안 생기고
    /// 다른 기기와도 안 맞춰진다.
    var isFallenBackFromICloud: Bool {
        kind == .localDocuments && !iCloudAvailable && !launch.localFolderOnly
    }

    /// 앱이 다시 앞으로 나올 때 · 진단 화면의 버튼에서 부른다.
    ///
    /// 설치 직후 첫 실행은 컨테이너가 아직 준비되지 않아 못 잡는 일이 있다.
    /// 그때 잡히면 조용히 옮겨 탄다.
    func retryICloud() async {
        guard isFallenBackFromICloud else { return }
        guard let cloud = await FolderSource.iCloudDocuments(attempts: 2) else { return }
        // **옮겨 타기 전에 쓴다** (227, 2026-10-09 전수 조사). 예전에는 쓰지 않고 바로 저장소를 바꿔, 쓰던 글이
        // 새 저장소(iCloud)의 같은 자리에 써졌다 — 엉뚱한 파일이나 충돌 사본이 생길 수 있었다.
        await save()
        let local = FolderSource.localDocuments()
        let left = await Task.detached { FolderSource.noteCount(in: local) }.value
        await use(FolderChoice(url: cloud, kind: .iCloudContainer,
                               iCloudAvailable: true, attempts: 2))
        // **기기 안에 남은 노트를 알린다** (227). 옮겨 탄 뒤에는 그 폴더가 앱에 안 보인다 — 노트가 사라진 줄 안다.
        // 옮기지는 않는다 (사용자 파일을 앱이 마음대로 옮기지 않는다). 어디서 찾는지만 알린다.
        if left > 0 {
            log("iCloud 로 옮겨 탐 — 기기 안 폴더에 노트 \(left)개가 남음")
            report(String(localized: "iCloud 폴더로 옮겨 탔습니다. 그 전에 이 기기 안에 만든 노트 \(left)개는 그대로 있습니다 — 파일 앱의 나의 iPhone 에서 찾을 수 있습니다."))
        }
    }

    private func use(_ choice: FolderChoice) async {
        // **저장소를 바꾸기 직전에 쓰고 비운다** (350). 부르는 쪽이 먼저 저장해도(`retryICloud`) 그 뒤 기다리는 사이 친 글자가
        // 남을 수 있었고, 그 글이 **새 폴더**에 **옛 노트의 경로**로 써졌다. 여기서 옛 저장소에 쓰고 노트를 닫는다.
        await save()
        // 그래도 못 썼으면 **버리지 않고** 새 폴더 맨 위에 충돌 사본처럼 따로 남긴다 (아래에서 저장소를 바꾼 뒤).
        let unsaved: (name: String, text: String)? = isDirty
            ? draftPath.map { ($0.split(separator: "/").last.map(String.init) ?? $0, draft) } : nil
        // 354 — 옛 폴더의 색인 훑기를 멈추고 **끝날 때까지 기다린다.** 기다리지 않으면 읽던 것이 닫힌 저장소를 다시 열었다.
        indexTask?.cancel()
        await indexTask?.value
        clearNote()
        await store?.close()
        await index?.close()
        store = FolderStore(root: choice.url, kind: choice.kind)
        if let unsaved, let store {
            log("폴더를 바꾸기 전에 쓰지 못한 글을 새 폴더에 따로 남김: \(unsaved.name)")
            _ = try? await store.createNote(named: FolderStore.conflictName(for: unsaved.name), in: "", text: unsaved.text)
        }
        chosenFolderPath = choice.kind == .userChosen ? FolderSource.livePath(of: choice.url) : ""
        lastChosenFolderCheck = Date()
        index = SearchIndex(for: choice.url)
        searchText = ""
        searchResults = []
        searchTruncated = false
        indexStatus = IndexStatus()
        kind = choice.kind
        iCloudAvailable = choice.iCloudAvailable
        rootPath = choice.url.path
        selectedFolder = ""
        selectedNoteID = nil
        // 337 — 켤 때 한 번: 폴더 전체를 훑기 전에 마지막 노트부터.
        if launchOpenPending {
            launchOpenPending = false
            await openLastNoteFirst()
        }
        await working(String(localized: "폴더를 읽는 중")) { _ in
            await reloadPins()
            await reloadFolders()
            await reloadNotes()
        }

        // 폴더가 서기 전에 `파일` 앱이 건넨 것이 있으면 이제 연다.
        if let pending = pendingOpen {
            pendingOpen = nil
            await open(fileURL: pending)
        }
        // 346 — 폴더가 서기 전에 온 단축어.
        if let shortcut = pendingShortcut {
            pendingShortcut = nil
            await runShortcut(shortcut)
        }
    }

    // MARK: - 단축어 (346)

    enum ShortcutRequest: Sendable, Equatable {
        case newNote
        case lastNote
    }
    private var pendingShortcut: ShortcutRequest?
    /// 사람이 마지막으로 본 노트 — 켤 때는 지난번 것(`lastNotePath`), 그 뒤로는 고를 때마다. 아이패드가 저절로 고른 첫 노트는 안 친다.
    private lazy var lastPickedPath: String? = lastNotePath
    private var autoPicking = false

    /// 단축어가 부른 일 — **앱 안의 같은 길**로 (⌘N · 마지막 노트로 열기). 폴더가 아직 안 섰으면 설 때까지 붙든다.
    func runShortcut(_ request: ShortcutRequest) async {
        guard store != nil else {
            pendingShortcut = request
            return
        }
        sheet = nil
        switch request {
        case .newNote:
            log("단축어: 새 노트")
            await createNote()
        case .lastNote:
            guard let path = lastPickedPath else { return }
            log("단축어: 마지막 노트 \(path)")
            if selectedNoteID == path { return }
            await openLastNote(path: path)
        }
    }

    /// 첨부가 제대로 뜨는지 **한 번 눌러 보는** 시험 (가정 A3 · A13).
    ///
    /// 손으로 하려면 사진을 `assets/` 에 넣고 다른 앱으로 `.md` 를 고쳐야 하는데,
    /// 그 과정에서 실수가 나면 원인 찾기가 더 어려워진다. 앱이 직접 만든다.
    ///
    /// 세 가지를 **갈라서** 본다 — 어느 것만 안 보이는지가 곧 원인이다:
    /// 1. 영문 이름 (`test.png`) — 폴더의 파일을 읽는가 (**A3**)
    /// 2. 한글 · 공백 이름 — iCloud 를 거쳐도 이름이 안 깨지는가 (**A13**)
    /// 3. 같은 파일을 퍼센트 인코딩으로 — 옵시디언이 쓰는 꼴
    func makeAttachmentTest() async {
        guard let store else { return }
        guard let png = SampleFolder.testPNG() else {
            lastError = String(localized: "시험 그림을 만들지 못했습니다")
            return
        }
        do {
            try await store.createFolder("assets")
            try await store.writeData(png, to: "assets/test.png")
            try await store.writeData(png, to: "assets/시험 사진.png")
            try await store.writeText(Self.attachmentTestNote, to: "첨부 시험.md")

            await reloadFolders()
            await reloadNotes()
            modeAlreadyChosen = true      // 사진이 다 보이는지 보는 시험이다 (124)
            selectedNoteID = "첨부 시험.md"
            isReading = true
            sheet = nil
            lastError = nil
        } catch {
            lastError = String(localized: "시험 파일을 만들지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// **큰 노트를 만든다** — 300줄 · 20KB (안정화 기준 S11).
    ///
    /// S11 은 큰 파일에서 커서를 옮길 때 지연 · 튐이 없는가를 묻는다. 그 자료를 손으로
    /// 만들려면 다른 앱에서 300줄을 붙여 넣어야 하는데, 아이폰에서는 그것부터 일이다.
    /// 앱이 만든다 — 첨부 시험(A3 · A13)과 같은 뜻이다.
    ///
    /// **한 줄이 다 같은 줄이면 안 된다.** 제목 · 목록 · 인용 · 코드 · 강조가 섞여야
    /// 문단마다 다시 칠하는 길(`MarkdownStyler.restyle`)이 실제로 밟힌다.
    func makeBigNote() async {
        guard let store else { return }
        // 보고 있는 폴더에 만든다 — 최상위에 만들면 하위 폴더를 보던 사람에게는 안 보인다.
        // 이름이 겹치면 `큰 노트 시험 2` 로 비켜 간다 (`createNote`).
        let text = Self.bigNote()
        do {
            let path = try await store.createNote(named: "큰 노트 시험", in: selectedFolder, text: text)
            await reloadNotes()
            modeAlreadyChosen = true      // 커서를 훑어 보는 시험이다 (124)
            selectedNoteID = path
            isReading = false
            sheet = nil
            lastError = nil
            log("큰 노트 시험 만듦 — \(text.components(separatedBy: "\n").count)줄 · "
                + "\(Self.readableBytes(text.utf8.count)) · \(path)")
        } catch {
            lastError = String(localized: "큰 노트를 만들지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 300줄 · 20KB 안팎. 곧은 따옴표를 문구 안에 쓰지 않는다 (CLAUDE.md §5).
    static func bigNote() -> String {
        var lines = ["# 큰 노트 시험", "",
                     "**300줄 · 20KB 안팎입니다.** 커서를 위아래로 훑어 지연이나 튐이 있는지 봅니다 (S11).",
                     "확인이 끝나면 지우셔도 됩니다.", ""]
        // 한 덩이가 12줄. 서른 덩이면 395줄 · 20.2KB 다 (파이썬으로 미리 재 뒀다).
        for block in 1...30 {
            lines.append("## \(block)번째 마디")
            lines.append("")
            lines.append("이 문단은 길이를 채우려고 있습니다. **굵게** 와 *기울임* 과 `코드` 가 한 줄에 섞여 있어, "
                         + "커서가 이 줄에 오고 갈 때마다 마커를 숨기고 드러내는 길이 실제로 밟힙니다.")
            lines.append("")
            lines.append("긴 글에서 커서를 옮길 때 앱이 다시 칠하는 것은 **문단 셋뿐**입니다 — 고친 문단 · "
                         + "커서가 떠난 문단 · 커서가 온 문단. 이 노트가 그것을 실제로 재는 자리입니다.")
            lines.append("")
            lines.append("- 첫째 항목 \(block)")
            lines.append("  - 겹친 항목 \(block)")
            lines.append("1. 번호 항목 \(block)")
            lines.append("> 인용 줄 \(block) — 세로선이 붙는 자리입니다.")
            lines.append("")
            lines.append("[제 자신으로 가는 링크](<큰 노트 시험.md>) 와 ~취소선~ 도 한 줄에 둡니다.")
            lines.append("")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - 규모 시험 (S1 · A5 · A5b · A5c)

    /// 규모 시험 자료가 들어가는 폴더. 한 곳에 모아 두면 지울 때도 한 번이다.
    static let scaleFolder = "규모 시험"
    /// 만들 노트 수 · 노트 하나의 목표 크기. 300개 · 20MB 가 가정 표의 값이다. 더 큰 규모(1,000 · 3,000)도 고를 수 있다 (전수 조사) —
    /// 그때는 노트를 작게 만든다 (20MB 를 넘기지 않게 — iCloud 가 그만큼 올린다).
    static let scaleCount = 300
    static let scaleCounts = [300, 1000, 3000]

    /// 만드는 중인가 · 몇 개까지 갔나. 화면이 멈춘 것처럼 보이면 안 된다.
    @Published private(set) var scaleProgress: Int?
    @Published private(set) var scaleTarget = LibraryModel.scaleCount

    /// **300개 · 20MB 를 만든다** (S1 · A5 · A5b · A5c).
    ///
    /// 이 넷은 자료가 없어 못 재던 칸이다. 손으로 300개를 만들 수는 없으니 앱이 만든다.
    /// 만드는 동안 **iCloud 가 20MB 를 올린다** — 그것까지가 이 시험의 값이다.
    /// 끝나면 `규모 시험 지우기` 한 번으로 휴지통에 간다.
    func makeScaleTest(count: Int = LibraryModel.scaleCount) async {
        guard let store else { return }
        guard scaleProgress == nil else { return }
        scaleProgress = 0
        scaleTarget = count
        let started = Date()
        var bytes = 0
        do {
            let folder = try await store.createSubfolder(named: Self.scaleFolder)
            // 이미 있는 노트 뒤에 이어 붙인다 — 300개 뒤에 1,000개를 만들면 1,300개.
            let existing = await store.noteCount(in: folder)
            try await working(String(localized: "규모 시험 노트를 만드는 중"), total: count) { meter in
                for number in (existing + 1)...(existing + count) {
                    let text = Self.scaleNote(number, compact: count > Self.scaleCount)
                    bytes += text.utf8.count
                    _ = try await store.createNote(named: "시험 \(number)", in: folder, text: text)
                    // 열 개마다 화면에 알린다 — 300번 다 알리면 그리는 데 더 든다.
                    if number % 10 == 0 { scaleProgress = number - existing }
                    meter.tick(number - existing, of: count)
                }
            }
            let seconds = Date().timeIntervalSince(started)
            log("규모 시험 \(count)개 만듦 — \(Self.readableBytes(bytes)) · "
                + "\(String(format: "%.1f", seconds))초")
            scaleProgress = nil
            selectedFolder = folder
            await reloadFolders()
            await reloadNotes()
            sheet = nil
            lastError = nil
        } catch {
            scaleProgress = nil
            lastError = String(localized: "규모 시험 자료를 만들지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 규모 시험 폴더를 **휴지통으로.** 영구 삭제는 설정 → 휴지통에서 (CLAUDE.md §1).
    func removeScaleTest() async {
        guard let store else { return }
        await working(String(localized: "규모 시험 폴더를 휴지통으로 옮기는 중")) { meter in
        do {
            let moved = try await store.trashFolder(Self.scaleFolder, meter: meter)
            log("규모 시험 폴더를 휴지통으로 — 노트 \(moved)개")
            if selectedFolder == Self.scaleFolder { selectedFolder = "" }
            await reloadFolders()
            await reloadNotes()
            await reloadTrash()
            lastError = String(localized: "규모 시험 폴더를 휴지통으로 옮겼습니다. 설정 → 휴지통에서 영구히 지울 수 있습니다.")
        } catch {
            lastError = String(localized: "규모 시험 폴더를 지우지 못했습니다: \(error.localizedDescription)")
        }
        }
    }

    /// 노트 하나 — 평균 **68KB** 라야 300개가 20MB 가 된다. 번호에 따라 크기를 달리해
    /// 작은 노트와 큰 노트가 섞이게 한다 (실제 폴더가 그렇다).
    ///
    /// **검색이 실제로 걸릴 말을 심는다** — `회의`(두 글자, LIKE 폴백) · `노후자금`(세 글자,
    /// trigram) · `노후 자금`(구절). S6 가 재는 세 길이 그대로 여기 있다.
    static func scaleNote(_ number: Int, compact: Bool = false) -> String {
        var lines = ["# 시험 \(number)", "",
                     "규모 시험용 노트입니다. **지워도 됩니다.**", ""]
        if number % 7 == 0 { lines.append("오늘 회의에서 정한 것을 적어 둡니다.") }
        if number % 11 == 0 { lines.append("노후자금 계획을 다시 봅니다.") }
        if number % 13 == 0 { lines.append("노후 자금 과 생활비를 갈라 적습니다.") }
        lines.append("")
        // 번호에 따라 두께를 달리한다 — 140 ~ 400 마디. 300개 합이 19.7MB · 평균 67KB 다
        // (파이썬으로 미리 재 뒀다). 작은 노트와 큰 노트가 섞여야 실제 폴더를 닮는다.
        // 큰 규모(1,000 · 3,000)는 노트를 작게 — 3,000개 × 6KB ≈ 20MB. 노트 **수**가 비용인 자리를 재는 것이다.
        let blocks = compact ? 8 + (number % 13) : 140 + (number % 261)
        for block in 1...blocks {
            lines.append("## \(number)-\(block)")
            lines.append("")
            lines.append("이 문단은 크기를 채우려고 있습니다. **굵게** 와 *기울임* 과 `코드` 가 "
                         + "섞여 있어 색인과 그리기가 실제 노트와 비슷하게 돕니다. "
                         + "여백은 느리게 쓰는 사람을 위한 것입니다.")
            lines.append("")
            lines.append("- 항목 \(block)")
            lines.append("> 인용 \(block)")
            lines.append("")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// 곧은 따옴표를 문구 안에 쓰지 않는다 (CLAUDE.md §5).
    private static let attachmentTestNote = """
    # 첨부 시험

    **셋 다 그림이 보이면** 통과입니다. 점선 상자에 경로가 뜬 것이 어긋난 자리입니다.
    확인이 끝나면 이 노트와 `assets` 의 사진을 지우셔도 됩니다.

    ## 1. 영문 이름

    ![](assets/test.png)

    ## 2. 한글 · 공백 이름

    ![](<assets/시험 사진.png>)

    ## 3. 같은 사진을 퍼센트 인코딩으로

    ![](assets/%EC%8B%9C%ED%97%98%20%EC%82%AC%EC%A7%84.png)
    """

    // MARK: - `파일` 앱에서 건너온 파일

    /// 내 폴더 밖의 파일. 가져오기 전까지는 **읽기만** 한다.
    struct IncomingFile: Identifiable {
        let id = UUID()
        let url: URL
        let name: String
        let text: String
    }

    /// `파일` 앱에서 `.md` 를 눌렀을 때 (`CFBundleDocumentTypes`).
    ///
    /// 두 갈래다. **내 폴더 안의 파일이면 그냥 그 노트를 연다** — 가장 흔한 길이고,
    /// 사용자의 노트는 대개 이 폴더에 있다. 밖의 파일이면 가져올지 묻는다.
    ///
    /// **밖의 파일을 그 자리에서 고치게 하지 않는다.** 보안 범위 접근이 언제 끊길지
    /// 모르는 파일에 자동 저장을 걸면 저장이 조용히 실패한다 — 이 앱에서 가장
    /// 피하고 싶은 일이다 (ADR-0001).
    func open(fileURL url: URL) async {
        // **파일이 아닌 주소는 앱만 연다** (248) — `slowmargin://event` (인앱 이벤트의 바로 가기). 예전에는 받은 주소를 모두
        // 파일로 보고 가져오려 해, 이 주소가 오면 *가져오지 못했다* 띠가 떴을 것이다. 아무것도 쓰지 · 고르지 않는다.
        guard url.isFileURL else {
            log("앱 주소로 열림: \(url.absoluteString)")
            return
        }
        guard let store else {
            // 폴더가 아직 안 섰다. `use(_:)` 끝에서 이어 받는다.
            pendingOpen = url
            return
        }

        // 보안 범위 — 내 폴더 밖의 파일은 이 문을 열어야 읽힌다.
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        // **내 폴더 안인지는 저장소의 셈 하나로** (228, 2026-10-09 전수 조사). 예전에는 여기서 따로 경로를 견주었는데
        // 심볼릭 링크를 풀지 않아(`/private/var` · `/var`) 내 폴더의 파일을 밖의 것으로 보고 `이름 2.md` 사본을 만들 수 있었다.
        // 같은 것을 재는 곳이 둘이면 갈린다 (CLAUDE.md §1) — `FolderStore.relativePath(of:)` 를 부른다.
        if let relative = await store.relativePath(of: url) {
            guard !Paths.isHidden(relative) else { return }
            await save()
            selectedFolder = Paths.directory(of: relative)
            selectedNoteID = relative
            isReading = false
            lastError = nil
            return
        }

        do {
            // 파일 읽기는 주 액터 밖에서. 화면이 멈추지 않게 (설계서 §8).
            let text = try await Task.detached {
                try String(contentsOf: url, encoding: .utf8)
            }.value
            sheet = .incoming(IncomingFile(url: url,
                                           name: Paths.normalized(url.lastPathComponent),
                                           text: text))
        } catch {
            lastError = String(localized: "파일을 읽지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 밖의 파일을 내 폴더로 **복사**해 열어 준다. 원본은 건드리지 않는다.
    /// 같은 이름이 있으면 저장소가 `이름 2.md` 로 비켜 간다 — 남의 노트를 덮지 않는다.
    func importIncoming(_ file: IncomingFile) async {
        guard let store else { return }
        await save()
        do {
            let path = try await store.createNote(named: file.name, in: selectedFolder, text: file.text)
            sheet = nil
            await reloadNotes()
            selectedNoteID = path
            isReading = false
            lastError = nil
        } catch {
            lastError = String(localized: "가져오지 못했습니다: \(error.localizedDescription)")
        }
    }

    // MARK: - 새 노트 · 이름 바꾸기 · 지우기

    /// 지금 폴더에 새 노트를 만들고 연다.
    func createNote() async {
        guard let store else { return }
        await save()
        do {
            // 파일 이름이 되는 말도 기기 언어를 따른다 (219 · ADR-0009) — 한 번 만들면 파일이 원본이고 다시 바꾸지 않는다.
            let name = namesNewNotesByDate ? Self.todayNoteName() : String(localized: "새 노트")
            let path = try await store.createNote(named: name, in: selectedFolder, text: "# \(name)\n\n")
            await reloadNotes()
            modeAlreadyChosen = true      // 쓰려고 만든 노트다 (124)
            selectedNoteID = path
            isReading = false
            lastError = nil
        } catch {
            lastError = String(localized: "노트를 만들지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 폴더 확인창이 알릴 것 — **폴더 밖 노트가 이 폴더 안을 가리키는 링크 수** (168).
    /// 이름을 바꾸거나 지우면 그 링크가 깨진다. 창을 띄우기 **전에** 센다 — 창이 뜬 뒤에
    /// 숫자가 바뀌면 사용자가 이미 읽은 뒤일 수 있다.
    @Published private(set) var folderLinkNotice = 0

    /// **폴더를 가리키는 링크 수를 센다** (168 · 268). 색인의 `links` 로 후보를 가려 그 노트만 읽는다 — 예전에는 금고의 모든 노트 본문을 읽어
    /// 노트가 많으면 확인창이 말없이 몇십 초 늦게 떴다 (2026-10-24 규모 점검). 오래 걸리면 아래 띠가 뜬다 (259).
    private func incomingLinks(to folder: FolderSummary) async -> Int {
        guard let store else { return 0 }
        let hint = await index?.censusHint(linkingInto: folder.relativePath)
        return await working(String(localized: "폴더를 가리키는 링크를 세는 중")) { _ in
            await store.incomingLinkCount(toFolder: folder.relativePath, hint: hint)
        }
    }

    func beginRenameFolder(_ folder: FolderSummary) async {
        folderLinkNotice = await incomingLinks(to: folder)
        folderRenameText = folder.name
        renamingFolder = folder
    }

    func beginMoveFolder(_ folder: FolderSummary) async {
        folderLinkNotice = await incomingLinks(to: folder)
        movingFolder = folder
    }

    /// 폴더를 옮겨 넣을 수 있는 자리 (204) — 맨 위(빈 문자열)와 최상위 폴더들. 셈은 `FolderTree.moveTargets` 하나.
    func moveTargets(for folder: FolderSummary) -> [String] {
        FolderTree.moveTargets(for: folder.relativePath, in: folders.map(\.relativePath))
    }

    func beginTrashFolder(_ folder: FolderSummary) async {
        folderLinkNotice = await incomingLinks(to: folder)
        trashingFolder = folder
    }

    /// 하위 폴더 이름 바꾸기. 그 폴더를 보고 있었으면 새 이름으로 따라간다.
    func finishRenameFolder(_ folder: FolderSummary) async {
        guard let store else { return }
        renamingFolder = nil
        let name = folderRenameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != folder.name else { return }
        await save()
        do {
            // **이 폴더를 가리키던 링크도 같이 고친다** (179). 확인창이 몇 개인지 먼저 알렸다(168).
            // 268 — 이 폴더를 가리키는 노트 · 폴더 안 노트만 읽는다. 폴더 이름이 본문에 든 노트도 읽는다 — 링크를 고치는 셈(`retargeted`)은
            // 코드 상자 안의 `](…)` 까지 보는데 색인의 링크 목록은 그것을 안 적는다. 이름이 든 노트를 넣으면 고치는 셈이 보는 것을 다 덮는다.
            let hint = await index?.censusHint(names: [folder.name], linkingInto: folder.relativePath, readingInside: true)
            let renamed = try await working(String(localized: "폴더 이름을 바꾸고 링크를 고치는 중")) { meter in
                try await store.renameFolderFixingLinks(folder.relativePath, to: name, meter: meter, hint: hint)
            }
            await followFolder(from: folder.relativePath, renamed, what: "폴더 이름", fixedSaying: String(localized: "새 이름에 맞게"))
        } catch {
            lastError = String(localized: "폴더 이름을 바꾸지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 폴더를 다른 폴더 안으로 (204). 고르는 창이 링크 수를 먼저 알렸다. 이름 바꾸기와 같은 뒷일을 한다.
    func finishMoveFolder(_ folder: FolderSummary, into parent: String) async {
        guard let store else { return }
        movingFolder = nil
        guard FolderTree.parent(of: folder.relativePath) != parent else { return }
        await save()
        do {
            let hint = await index?.censusHint(names: [folder.name], linkingInto: folder.relativePath, readingInside: true)
            let moved = try await working(String(localized: "폴더를 옮기고 링크를 고치는 중")) { meter in
                try await store.moveFolderFixingLinks(folder.relativePath, into: parent, meter: meter, hint: hint)
            }
            await followFolder(from: folder.relativePath, moved, what: "폴더 옮김", fixedSaying: String(localized: "새 자리에 맞게"))
        } catch {
            lastError = String(localized: "폴더를 옮기지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 폴더가 새 자리로 갔다 — 이름 바꾸기 · 옮기기의 **같은 뒷일**. 고정 · 보던 폴더가 따라가고, 고친 링크를 알린다.
    private func followFolder(from old: String, _ renamed: FolderRename, what: String, fixedSaying: String) async {
        guard let store else { return }
        let moved = renamed.path
        guard moved != old else { return }
        pinned = await store.followPins(from: old, to: moved)
        // 열려 있던 노트가 그 안에 있었다 — 옛 경로로 저장하면 옛 폴더가 다시 생긴다. 위에서 `save()` 로 비웠다.
        if let draftPath, FolderTree.isInside(draftPath, old) {
            clearNote()
            selectedNoteID = nil
        }
        // 보고 있던 폴더가 이 폴더거나 **그 안**이어도 따라간다 (203).
        let following = FolderTree.rebased(selectedFolder, from: old, to: moved)
        if following != nil { selectedNoteID = nil }
        await reloadFolders()
        if let following { selectedFolder = following }
        // 고친 노트가 지금 열려 있을 수 있다 — 목록과 글을 다시 읽는다.
        // 노트의 경로가 바뀌었다 — 검색 색인도 새 경로로. **줄을 옮기기만 한다** (276) — 파일의 시각 · 크기는 그대로라
        // 새로 고침이 폴더 안 노트를 다시 읽지 않는다 (예전에는 모두 새 노트로 보고 다시 읽었다). 링크를 고친 노트만 다시 읽힌다.
        await index?.renameFolder(from: old, to: moved)
        if renamed.notes > 0 || following != nil { await reloadNotes() }
        scheduleIndexRefresh()
        log("\(what): \(old) → \(moved) · 링크 \(renamed.fixed)개(노트 \(renamed.notes)) · 못 고침 \(renamed.failed) · 못 봄 \(renamed.unread)")
        var said: [String] = []
        if renamed.fixed > 0 { said.append(String(localized: "링크 \(renamed.fixed)개를 \(fixedSaying) 고쳤습니다")) }
        if renamed.failed > 0 { said.append(String(localized: "노트 \(renamed.failed)개는 그 사이 바뀌어 고치지 못했습니다")) }
        if renamed.unread > 0, renamed.fixed + renamed.failed > 0 || folderLinkNotice > 0 {
            said.append(String(localized: "아직 받지 않은 노트 \(renamed.unread)개는 확인하지 못했습니다"))
        }
        if said.isEmpty { lastError = nil } else { report(said.joined(separator: ". ") + ".") }
    }

    /// 하위 폴더를 통째로 휴지통으로. 확인은 화면이 받았다. 보고 있던 폴더면 최상위로 돌아간다.
    func finishTrashFolder(_ folder: FolderSummary) async {
        guard let store else { return }
        trashingFolder = nil
        await save()
        do {
            // 보고 있던 폴더가 이 폴더거나 그 안이면 최상위로 (203).
            let wasViewing = FolderTree.isInside(selectedFolder, folder.relativePath)
            if wasViewing { selectedNoteID = nil }
            _ = try await working(String(localized: "폴더를 휴지통으로 옮기는 중")) { meter in
                try await store.trashFolder(folder.relativePath, meter: meter)
            }
            pinned = await store.unpin(folder.relativePath)
            let left = await store.trashLeftovers   // 349
            await reloadFolders()
            if wasViewing { selectedFolder = "" }
            // **색인에서도 뺀다** (271, 2026-10-24 규모 점검) — 보고 있지 않던 폴더를 지우면 목록을 다시 읽지 않아 색인이 돌지 않았다.
            // 휴지통에 간 노트가 찾기 · 최근 고친 노트에 남고 누르면 *없음* 오류가 났다.
            scheduleIndexRefresh()
            if left > 0 {
                log("폴더 지우기 — 휴지통에 같은 이름이 있어 숨김 파일 \(left)개를 남기고 폴더를 둠: \(folder.relativePath)")
                lastError = String(localized: "숨김 파일 \(left)개는 휴지통에 같은 이름이 있어 옮기지 못했습니다. 폴더는 지우지 않고 두었습니다.")
            } else {
                lastError = nil
            }
        } catch {
            lastError = String(localized: "폴더를 지우지 못했습니다: \(error.localizedDescription)")
        }
    }

    // MARK: - 커서 줄의 사진 (ADR-0005 L3 후퇴판)

    /// **커서가 사진 줄에 있을 때 그 사진** (L3 후퇴판). 편집기 안에 그리는 대신
    /// 아래 띠에 작게 띄우고, 누르면 전체화면으로 본다. ADR-0005 에 적어 둔 물러설 길이다 —
    /// TextKit 2 프래그먼트(L3 본판)는 여기서 컴파일해 볼 수 없는 자리라 이쪽을 먼저 놓는다.
    @Published private(set) var cursorImage: CursorImage?

    struct CursorImage: Equatable, Identifiable {
        let path: String
        let image: Data
        var id: String { path }
    }

    private var imageLineTask: Task<Void, Never>?

    /// 편집기가 커서 줄의 그림 주소를 알려 준다. 폴더 안의 것만 띄운다 —
    /// 바깥 주소는 우리가 읽을 수 없고, 없는 파일은 읽기 모드가 이미 알린다.
    func cursorImageLineChanged(_ destination: String?) {
        imageLineTask?.cancel()
        guard let destination, let store, let note = draftPath else {
            cursorImage = nil
            return
        }
        guard case .relative(let path) = Paths.resolve(link: destination, fromNoteAt: note) else {
            cursorImage = nil
            return
        }
        if cursorImage?.path == path { return }
        imageLineTask = Task { [weak self] in
            // 띠의 그림은 작다 — **작게 읽는다** (181). 통째로 읽어 풀면 큰 사진 하나로 앱이 꺼진다.
            let data = await store.thumbnail(forRelativePath: path, maxPixel: 300)
            guard !Task.isCancelled, let self else { return }
            self.cursorImage = data.map { CursorImage(path: path, image: $0) }
        }
    }

    /// 고정하거나 푼다 (T10). 고정한 차례가 곧 위에서 아래 차례다.
    func togglePin(_ note: NoteSummary) async {
        guard let store else { return }
        let path = note.relativePath
        if pinned.contains(path) {
            pinned = await store.writePins(pinned.filter { $0 != path }, mergingDisk: false)
            log("고정 품: \(path)")
        } else {
            // 새로 고정한 것을 **맨 앞**에 — 방금 고정한 것이 먼저 보인다.
            pinned = await store.writePins([path] + pinned, mergingDisk: false)
            log("고정함: \(path)")
        }
    }

    /// 폴더를 열 때 · 다른 기기의 변경을 따라갈 때 다시 읽는다.
    func reloadPins() async {
        guard let store else { return }
        // **같으면 넣지 않는다** (270) — 15초 훑기가 부르는 길이다. 같은 값을 넣어도 `didSet` 이 목록을 다시 가르고 화면 전체를 다시 그렸다.
        let read = await store.readPins()
        if read != pinned { pinned = read }
    }

    /// **노트를 폴더로 옮긴다** (T1, 사용자 요청 — 아이패드는 끌어다 놓기, 아이폰은 줄 밀기).
    ///
    /// 폴더 안을 가리키는 링크가 있으면 **먼저 물어본다.** 링크를 고치는 것은 앱이 본문에
    /// 손대는 일이라, 사용자가 그러라고 한 순간에만 한다 (107 에서 62 를 지운 까닭과 같다).
    func beginMove(_ note: NoteSummary, to folder: String) async {
        guard let store, Paths.directory(of: note.relativePath) != folder else { return }
        let links = await store.folderLinkCount(of: note.relativePath)
        if links == 0 {
            await finishMove(Move(note: note, folder: folder, links: 0), rebasesLinks: false)
        } else {
            // 291 — 이 노트만 쓰는 첨부는 같이 간다. 몇 개인지 먼저 센다 (지울 때와 같은 셈 · 색인 힌트로 읽을 노트를 줄인다).
            let hint = await attachmentHint(for: note.relativePath)
            let carried = await working(String(localized: "같이 옮길 첨부를 세는 중")) { _ in
                await store.movingAttachments(of: note.relativePath, to: folder, hint: hint).count
            }
            moveConfirm = Move(note: note, folder: folder, links: links, attachments: carried)
        }
    }

    /// 물어본 뒤 실제로 옮긴다. `rebasesLinks` 가 거짓이면 본문을 그대로 둔다 —
    /// 그러면 사진과 첨부가 안 보이게 되지만, 그것도 사용자의 선택이다.
    func finishMove(_ move: Move, rebasesLinks: Bool) async {
        guard let store else { return }
        moveConfirm = nil
        movingNote = nil
        await save()
        do {
            let hint: CensusHint?
            if rebasesLinks { hint = await attachmentHint(for: move.note.relativePath) } else { hint = nil }
            let result = try await working(String(localized: "노트를 옮기는 중")) { _ in
                try await store.moveNote(move.note.relativePath, to: move.folder,
                                         rebasesLinks: rebasesLinks, hint: hint)
            }
            let moved = result.path
            pinned = await store.followPins(from: move.note.relativePath, to: moved)
            log("옮김: \(move.note.relativePath) → \(moved)"
                + (rebasesLinks && move.links > 0 ? " (링크 \(move.links)개 고침 · 첨부 \(result.attachments)개 같이)" : ""))
            if result.attachments > 0 {
                notify(String(localized: "첨부 \(result.attachments)개를 노트와 함께 옮겼습니다."))
            }
            if draftPath == move.note.relativePath { clearNote() }
            if selectedNoteID == move.note.relativePath { selectedNoteID = nil }
            await reloadFolders()
            await reloadNotes()   // 안에서 색인도 다시 돈다 (254 — 예전에는 여기서 한 번 더 불렀다)
            lastError = nil
        } catch {
            lastError = String(localized: "옮기지 못했습니다: \(error.localizedDescription)")
        }
    }

    func beginRename(_ note: NoteSummary) {
        renameText = Paths.baseName(note.fileName)
        renaming = note
    }

    /// **대상을 인자로 받는다.** 확인 창의 버튼을 누르면 SwiftUI 가 창을 닫으며
    /// `renaming` 을 먼저 `nil` 로 지우고, 이 일은 그 뒤에 돈다. 빌드 8 에서 그래서
    /// 이름 바꾸기 · 지우기가 조용히 아무것도 안 했다 (4 · 6번).
    func finishRename(_ note: NoteSummary) async {
        guard let store else { return }
        renaming = nil
        let name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        await save()
        do {
            let moved = try await store.rename(note.relativePath, to: name)
            pinned = await store.followPins(from: note.relativePath, to: moved)
            // **파일명을 바꾸면 첫 줄 제목이 따라간다** (54 의 반대 방향, 빌드 16 · 2번).
            // 열려 있던 노트는 `save()` 로 먼저 비웠으므로 파일이 최신이다. 파일을 고치고
            // 다시 읽는다 — 편집기는 새 글을 받는다 (이름 바꾸기 창에서 왔으니 커서는 잃어도 된다).
            let newName = moved.split(separator: "/").last.map(String.init) ?? moved
            _ = try await store.retitle(moved, to: Paths.baseName(newName))
            let wasSelected = selectedNoteID == note.id
            if wasSelected { selectedNoteID = moved }
            await reloadNotes()
            lastError = nil
        } catch {
            lastError = String(localized: "이름을 바꾸지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// `.trash/` 로 옮긴다. 확인은 화면이 받았다.
    func finishTrash(_ note: NoteSummary) async {
        guard let store else { return }
        trashing = nil
        await save()
        do {
            // 사진이 든 노트는 *이 노트만 쓰는 사진* 을 가려야 한다 (172). 예전에는 폴더 전체를 읽었다 — 이제 색인으로 그 사진 이름이
            // 든 노트만 가려 읽는다 (269). 사진이 없는 노트는 셈 자체를 하지 않는다 (253).
            let hint = await attachmentHint(for: note.relativePath)
            _ = try await working(String(localized: "휴지통으로 옮기는 중")) { _ in
                try await store.trash(note.relativePath, hint: hint)
            }
            pinned = await store.unpin(note.relativePath)
            if selectedNoteID == note.id { selectedNoteID = nil }
            await reloadNotes()
            lastError = nil
        } catch {
            lastError = String(localized: "지우지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// **이 노트의 첨부를 쓰는 노트만 가리는 힌트** (269). 첨부가 없으면 `nil` — 그때는 셈 자체를 하지 않는다 (253).
    private func attachmentHint(for notePath: String) async -> CensusHint? {
        guard let store, let index else { return nil }
        let references = await store.attachmentReferences(of: notePath)
        guard !references.isEmpty else { return nil }
        let names = references.map { $0.split(separator: "/").last.map(String.init) ?? $0 }
        // 휴지통 노트의 링크는 원래 자리를 가리킬 수 있다 — 원래 경로로도 찾는다.
        let paths = references + references.map(AttachmentLedger.originalPath(of:))
        return await index.censusHint(names: names, paths: paths)
    }

    // MARK: - 사진 넣기

    /// 사진첩에서 고른 사진을 노트 옆 `assets/` 에 JPEG 로 넣고, 커서 자리에 넣을
    /// `![](assets/….jpg)` 를 편집기에 건넨다 (설계서 §2-4).
    func insertPhoto(_ original: Data) async {
        await insertPhotos([original])
    }

    /// 사진 여러 장을 **한 번에** — 각각 `assets/` 에 넣고 링크를 한 줄씩 모아 한 번의 넣기로 (77).
    /// 하나라도 실패하면 나머지는 넣고 실패한 수를 알린다.
    func insertPhotos(_ originals: [Data]) async {
        guard let store, let note = selectedNote, !originals.isEmpty else { return }
        let folder = Paths.directory(of: note.relativePath)
        var lines: [String] = []
        var failed = 0
        await working(String(localized: "사진을 넣는 중"), total: originals.count) { meter in
        for (index, original) in originals.enumerated() {
            meter.tick(index, of: originals.count, every: 1)
            // 디코딩 · 크기 줄이기 · 인코딩은 주 액터 밖에서.
            // (`guard` 조건 안에는 트레일링 클로저를 못 쓴다 — 빌드 11 첫 컴파일이 잡았다.)
            let converted = await Task.detached(priority: .userInitiated) {
                ImageImport.jpeg(from: original)
            }.value
            guard let jpeg = converted else { failed += 1; continue }
            do {
                let relative = try await store.writeAsset(jpeg, stem: ImageImport.stem(), ext: "jpg",
                                                          besideNoteIn: folder)
                lines.append(ImageImport.markdownImage(path: relative))
            } catch {
                failed += 1
            }
        }
        }
        // **그 사이 다른 노트로 넘어갔으면 넣지 않는다** (228, 2026-10-09 전수 조사). 사진을 줄이는 동안(여러 장이면 몇 초)
        // 노트를 바꾸면, 링크가 **지금 열린 노트**에 들어갔다 — 그것도 앞 노트 폴더 기준이라 깨진 링크로.
        guard draftPath == note.relativePath else {
            if !lines.isEmpty {
                log("사진을 넣는 사이 노트가 바뀌어 본문에 넣지 않음: \(note.relativePath) · \(lines.count)장")
                report(String(localized: "사진을 저장하는 사이 다른 노트로 넘어가 본문에는 넣지 않았습니다. 사진은 \(note.title) 옆 assets 폴더에 있습니다."))
            }
            return
        }
        if !lines.isEmpty {
            insertion = Insertion(text: lines.joined(separator: "\n"))
            refreshVaultPaths()   // 방금 넣은 사진 줄을 곧바로 다른 폴더에 붙여도 고쳐지게 (177)
        }
        // **실패했을 때만 띄운다** (235). 예전에는 다 성공하면 `nil` 을 넣어 그 전에 떠 있던 남의 알림(저장 실패 · 충돌 사본)까지 지웠다.
        if failed > 0 { report(String(localized: "사진 \(failed)장을 넣지 못했습니다")) }
    }

    /// 문서 첨부 — 사진과 같은 길로 (78). 고른 파일을 `assets/` 에 **복사**하고 커서 자리에
    /// `[이름.pdf](<assets/이름-1.pdf>)` 를 넣는다. 원본은 건드리지 않는다. 여러 개면 한 줄씩.
    ///
    /// **`.md` 는 다르다** (111, 사용자 — 빌드 33 · 10번). 노트는 첨부가 아니라 폴더의
    /// 시민이다. `assets/` 에 복사하면 **원본과 딴 살림을 차린 사본**이 생기고, 그 사본을
    /// 고치게 된다. 그래서:
    /// - **폴더 안에 이미 있는 노트**면 복사하지 않고 **그 자리로 링크한다** (`../` 까지 붙여).
    /// - **밖에서 온 노트**면 `assets/` 가 아니라 **그 노트 옆**에 들여온다.
    func attachDocuments(_ urls: [URL]) async {
        guard let store, let note = selectedNote, !urls.isEmpty else { return }
        let folder = Paths.directory(of: note.relativePath)
        var lines: [String] = []
        var failed: [String] = []
        var folders: [String] = []
        await working(String(localized: "파일을 넣는 중"), total: urls.count) { meter in
        for (index, url) in urls.enumerated() {
            meter.tick(index, of: urls.count, every: 1)
            let name = Paths.normalized(url.lastPathComponent)
            // **폴더는 첨부가 아니다** (296). 고르기 창은 이제 파일만 주지만, 다른 길로 폴더가 오면 예전에는 `copyAsset` 이
            // 폴더째 `assets/이름-1.bin` 으로 복사하고 링크까지 넣었다. 고르기 창의 폴더 주소는 끝에 `/` 가 붙는다 — 보안 범위를
            // 열지 않고도 안다. 못 믿을 때는 속성으로 한 번 더.
            if url.hasDirectoryPath || (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
                folders.append(name)
                continue
            }
            // **노트는 노트로** (111). 폴더 안의 것이면 그 자리로 링크하고, 밖의 것이면
            // 그 노트 옆에 들여온다. 어느 쪽이든 `assets/` 에는 안 들어간다.
            if Paths.isNoteFile(name) {
                do {
                    let inFolder = await store.relativePath(of: url)
                    let target: String
                    if let inFolder {
                        target = inFolder
                    } else {
                        // 밖에서 온 노트만 글로 읽는다 — 주 액터 밖에서, 보안 범위는 그 안에서 연다.
                        let loaded = await Task.detached(priority: .userInitiated) { () -> Data? in
                            let scoped = url.startAccessingSecurityScopedResource()
                            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                            try? FileManager.default.startDownloadingUbiquitousItem(at: url)
                            var data: Data?
                            var error: NSError?
                            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { readURL in
                                data = try? Data(contentsOf: readURL)
                            }
                            return data
                        }.value
                        guard let data = loaded else { failed.append(name); continue }
                        target = try await store.importNote(data, named: name, in: folder)
                    }
                    guard target != note.relativePath else { continue }   // 제 자신으로 가는 링크는 넣지 않는다
                    let link = Paths.relativeLink(from: folder, to: target)
                    lines.append(ImageImport.markdownLink(label: Paths.baseName(name), path: link))
                } catch {
                    failed.append(name)
                }
                continue
            }
            // 그 밖의 파일은 **메모리에 올리지 않고 복사한다** (181) — 수 GB 영상도 넣을 수 있게.
            let ext = Paths.fileExtension(name).lowercased()
            let stem = Paths.safeFileName(Paths.baseName(name), fallback: String(localized: "문서"))
            do {
                let relative = try await store.copyAsset(from: url, stem: stem, ext: ext.isEmpty ? "bin" : ext,
                                                         besideNoteIn: folder)
                lines.append(ImageImport.markdownLink(label: name, path: relative))
            } catch {
                failed.append(name)
            }
        }
        }
        // 그 사이 다른 노트로 넘어갔으면 넣지 않는다 (228 — 사진과 같다).
        guard draftPath == note.relativePath else {
            if !lines.isEmpty {
                log("첨부하는 사이 노트가 바뀌어 본문에 넣지 않음: \(note.relativePath) · \(lines.count)개")
                report(String(localized: "첨부를 복사하는 사이 다른 노트로 넘어가 본문에는 넣지 않았습니다. 파일은 \(note.title) 옆 assets 폴더에 있습니다."))
                await reloadNotes()
            }
            return
        }
        if !lines.isEmpty {
            insertion = Insertion(text: lines.joined(separator: "\n"))
            await reloadNotes()   // 밖에서 들여온 노트가 목록에 서야 한다 (111)
            log("문서 첨부 \(lines.count)개: \(note.relativePath)")
        }
        // 사진과 같다 (235) — 다 성공했다고 남의 알림을 지우지 않는다.
        // 328 — 다른 앱도 못 읽게 저장된 파일이 있다 (내려받은 PDF · 2026-11-22 사용자). 앱이 고칠 수 없어 사본을 만드는 길을 알린다.
        if !failed.isEmpty {
            report(String(localized: "첨부하지 못했습니다: \(failed.joined(separator: ", "))\n파일 앱에서 그 파일을 길게 눌러 복제한 뒤 사본을 넣어 보세요."))
        }
        if !folders.isEmpty { report(String(localized: "폴더는 첨부할 수 없습니다: \(folders.joined(separator: ", "))")) }
    }

    // MARK: - 메모에서 내보낸 폴더 가져오기 (289)

    /// **메모의 *마크다운으로 보내기* 를 앱의 꼴로 들여온다** (289, 2026-11-01 사용자 — *이런 파일이 많다고 생각할때*).
    ///
    /// 고른 폴더(메모가 내보낸 것 · 압축을 푼 것)를 **맨 위에 같은 이름의 새 폴더**로 들여온다. 노트는 그 폴더에 나란히,
    /// 첨부는 그 폴더의 `assets/` 로, 링크는 새 자리에 맞춰 — 무엇을 어디로는 `NotesExport` 가 정한다.
    /// **원본은 건드리지 않는다**(복사만). 줄바꿈 · 빈칸 글자도 들여오며 고친다(287) — 메모가 내보낸 글에 `U+2028` · 붙는 빈칸이 있다.
    func importNotesExport(from picked: URL) async {
        guard let store else { return }
        await save()
        // 앱이 쓰는 폴더 자신이나 그것을 품은 폴더를 고르면 금고를 금고 안에 한 벌 더 베낀다 — 막는다.
        let vault = store.root.standardizedFileURL.resolvingSymlinksInPath().path
        let chosen = picked.standardizedFileURL.resolvingSymlinksInPath().path
        if Paths.normalized(vault) == Paths.normalized(chosen) || Paths.relative(of: vault, under: chosen) != nil {
            report(String(localized: "앱이 쓰는 폴더는 가져올 수 없습니다. 내보낸 폴더를 골라 주세요."))
            return
        }
        let scoped = picked.startAccessingSecurityScopedResource()
        defer { if scoped { picked.stopAccessingSecurityScopedResource() } }
        let entries = await Task.detached(priority: .userInitiated) { Self.exportEntries(in: picked) }.value
        let byPath = Dictionary(entries.map { ($0.path, $0.url) }, uniquingKeysWith: { first, _ in first })
        let wanted = NotesExport.plan(files: Array(byPath.keys), into: "")
        guard !wanted.notes.isEmpty else {
            report(String(localized: "고른 폴더에 노트(.md · .txt)가 없습니다. 압축 파일이면 파일 앱에서 먼저 눌러 풀어 주세요."))
            return
        }
        let name = Paths.normalized(picked.lastPathComponent)
        var imported = 0
        var copied = 0
        var failed: [String] = []
        var folder = ""
        do {
            folder = try await store.createSubfolder(named: name)
            let plan = NotesExport.plan(files: Array(byPath.keys), into: folder)
            let moves = plan.moves
            let total = plan.notes.count + plan.files.count
            await working(String(localized: "노트를 가져오는 중"), total: total) { meter in
                var done = 0
                for move in plan.files {
                    done += 1
                    meter.tick(done, of: total, every: 5)
                    guard let url = byPath[move.source], await Self.waitDownloaded(url) else {
                        failed.append(move.source)
                        continue
                    }
                    do {
                        try await store.copyFile(from: url, to: move.destination)
                        copied += 1
                    } catch {
                        failed.append(move.source)
                    }
                }
                for move in plan.notes {
                    done += 1
                    meter.tick(done, of: total, every: 5)
                    guard let url = byPath[move.source], await Self.waitDownloaded(url),
                          let text = await Task.detached(priority: .userInitiated, operation: { Self.readExternalText(url) }).value
                    else {
                        failed.append(move.source)
                        continue
                    }
                    let converted = NotesExport.converted(text, source: move.source, destination: move.destination,
                                                          moves: moves)
                    do {
                        try await store.writeText(converted, to: move.destination)
                        imported += 1
                    } catch {
                        failed.append(move.source)
                    }
                }
            }
        } catch {
            report(String(localized: "가져오지 못했습니다: \(error.localizedDescription)"))
            return
        }
        log("메모 가져오기: \(name) → \(folder) · 노트 \(imported)개 · 첨부 \(copied)개 · 건너뜀 \(wanted.skipped.count)개 · 실패 \(failed.count)개")
        sheet = nil
        selectedFolder = folder
        await reloadFolders()
        await reloadNotes()
        if failed.isEmpty {
            notify(String(localized: "노트 \(imported)개 · 첨부 \(copied)개를 \(folder) 폴더로 가져왔습니다. 고른 폴더는 그대로 있습니다."))
        } else {
            report(String(localized: "노트 \(imported)개 · 첨부 \(copied)개를 가져왔고, 가져오지 못한 것이 있습니다: \(failed.joined(separator: ", "))"))
        }
    }

    /// 고른 폴더 안 파일 하나 — 고른 폴더 기준 경로(NFC)와 읽을 주소.
    private struct ExportEntry: Sendable {
        let path: String
        let url: URL
    }

    /// 고른 폴더를 훑는다 — 파일만, 깊이 상관없이. 옛 iCloud 자리표시자(`.이름.icloud`)는 진짜 이름으로 돌려 적는다(내려받기는 읽기 전에).
    /// 맥 압축 꼬리 · 숨김 파일도 그대로 넘긴다 — 거르는 것은 `NotesExport.isJunk` 한 곳이다.
    nonisolated private static func exportEntries(in folder: URL) -> [ExportEntry] {
        let base = folder.standardizedFileURL.resolvingSymlinksInPath().path
        guard let walker = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isDirectoryKey],
                                                          options: []) else { return [] }
        var out: [ExportEntry] = []
        for case let url as URL in walker {
            if (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true { continue }
            guard var path = Paths.relative(of: url.standardizedFileURL.resolvingSymlinksInPath().path, under: base)
            else { continue }
            var file = url
            let name = Paths.normalized(url.lastPathComponent)
            if name.hasPrefix("."), name.hasSuffix(".icloud"), name.count > ".icloud".count + 1 {
                let real = String(name.dropFirst().dropLast(".icloud".count))
                file = url.deletingLastPathComponent().appendingPathComponent(real)
                let parent = Paths.directory(of: path)
                path = parent.isEmpty ? real : parent + "/" + real
            }
            out.append(ExportEntry(path: path, url: file))
        }
        return out
    }

    /// iCloud 에서 아직 안 내려온 파일이면 내려받기를 시키고 기다린다 — **다 안 내려온 파일을 읽으면 잘린 글이 온다**(`FolderStore.readText`).
    /// 내려왔나는 `FolderStore.isCurrentNow` 로 본다(재는 자리 하나). 자리표시자만 있던 파일은 진짜 파일이 생길 때까지.
    nonisolated private static func waitDownloaded(_ url: URL) async -> Bool {
        func ready() -> Bool { FileManager.default.fileExists(atPath: url.path) && FolderStore.isCurrentNow(url) }
        if ready() { return true }
        try? FileManager.default.startDownloadingUbiquitousItem(at: url)
        for _ in 0..<240 {   // 0.5초씩 2분
            try? await Task.sleep(for: .milliseconds(500))
            if ready() { return true }
        }
        return false
    }

    /// 밖의 노트 하나를 글로 — 조정된 읽기 · 글자 인코딩은 금고 노트와 같은 셈(`FolderStore.decode`).
    nonisolated private static func readExternalText(_ url: URL) -> String? {
        var data: Data?
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { readURL in
            data = try? Data(contentsOf: readURL)
        }
        return data.flatMap { FolderStore.decode($0)?.text }
    }

    // MARK: - 공유 (설계서 §7.6)

    /// 노트 하나를 공유한다. 첨부가 없으면 `.md` 하나, 있으면 `.zip` 하나.
    /// **없는 첨부가 있으면 먼저 알린다** — 조용히 빠뜨리지 않는다.
    func share(_ note: NoteSummary) async {
        guard let store else { return }
        await save()
        do {
            let package = try await working(String(localized: "공유할 파일을 묶는 중")) { _ in
                try await store.prepareShare(of: note.relativePath, followLinkedNotes: sharesLinkedNotes)
            }
            if package.missing.isEmpty {
                present(package)
            } else {
                sharePrompt = SharePrompt(package: package)
            }
        } catch ReadError.notDownloaded {
            lastError = String(localized: "iCloud 에서 받는 중입니다. 다 받은 뒤에 공유할 수 있습니다.")
        } catch {
            lastError = String(localized: "공유할 파일을 만들지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// 없는 첨부를 알린 뒤 그래도 보낸다.
    func shareAnyway(_ package: SharePackage) {
        sharePrompt = nil
        present(package)
    }

    /// 물어본 공유를 접는다 — 임시 폴더도 지운다.
    func cancelShare(_ package: SharePackage) {
        sharePrompt = nil
        FolderStore.cleanUpShare(package.directory)
        logShareScratch()
    }

    /// **치운 뒤에 무엇이 남았나** (97, 사용자 제안). 저장 공간이 쌓이는지는 눈으로 보기
    /// 어렵다 — 공유가 끝날 때마다 남은 임시 꾸러미 수와 크기를 최근 일에 적는다.
    /// 늘 `0개 · 0B` 이면 안 쌓이는 것이다.
    private func logShareScratch() {
        let left = FolderStore.shareScratch()
        log("공유 임시 폴더 치움 — 남은 것 \(left.count)개 · \(Self.readableBytes(left.bytes))")
    }

    /// 사람이 읽을 크기. `1.2MB` 처럼.
    static func readableBytes(_ bytes: Int) -> String {
        if bytes < 1024 { return "\(bytes)B" }
        if bytes < 1024 * 1024 { return String(format: "%.1fKB", Double(bytes) / 1024) }
        return String(format: "%.1fMB", Double(bytes) / (1024 * 1024))
    }

    private func present(_ package: SharePackage) {
        shareDirectory = package.directory
        log("공유 꾸러미 \(package.url.lastPathComponent) — \(Self.readableBytes(package.bytes))\(package.isZip ? " · zip" : "")")
        sheet = .share(package.url)
    }

    /// 공유 시트가 닫혔다 — 임시 폴더를 지운다.
    func shareSheetClosed() {
        if let directory = shareDirectory { FolderStore.cleanUpShare(directory) }
        shareDirectory = nil
        logShareScratch()
    }

    /// 읽기 모드에서 첨부를 눌렀다 — QuickLook 으로 연다 (78). 파일이 없으면 말한다.
    func previewAttachment(_ relativePath: String) async {
        guard let store else { return }
        guard await store.existingPaths(among: [relativePath]).contains(relativePath) else {
            lastError = String(localized: "첨부가 폴더에 없습니다: \(relativePath)")
            return
        }
        sheet = .preview(store.root.appendingPathComponent(relativePath))
    }

    // MARK: - 휴지통

    /// `.trash/` 안의 노트. 설정 → 휴지통이 보여 준다.
    @Published private(set) var trashed: [NoteSummary] = []

    /// `.trash/` 안의 첨부(노트가 아닌 파일) — 휴지통 화면이 개수 · 용량과 함께 보여 준다 (173).
    @Published private(set) var trashedFiles: [TrashedFile] = []

    /// **휴지통의 지운 폴더** (292) — 원래 폴더가 지금 없는 것끼리 묶은 줄. 묶는 셈은 Core `TrashGroups` 하나.
    /// `trashed` · `trashedFiles` 는 그대로 **전부**다 (개수 · 비우기가 본다). 화면은 폴더 줄에 든 것을 낱개 목록에서 뺀다.
    @Published private(set) var trashFolders: [TrashFolder] = []

    struct TrashFolder: Identifiable {
        /// 원래 폴더 (`.trash/` 없이).
        let folder: String
        let notes: [NoteSummary]
        let files: [TrashedFile]
        var paths: [String] { notes.map(\.relativePath) + files.map(\.relativePath) }
        var id: String { folder }
    }

    /// 폴더 줄에 든 휴지통 경로 — 낱개 목록에서 뺀다.
    var groupedTrashPaths: Set<String> {
        Set(trashFolders.flatMap(\.paths))
    }

    func reloadTrash() async {
        guard let store else { return }
        await working(String(localized: "휴지통을 읽는 중")) { _ in
            let notes = await store.trashedNotes()
            let files = await store.trashedAttachments()
            let paths = notes.map(\.relativePath) + files.map(\.relativePath)
            let existing = await store.existingPaths(among: TrashGroups.candidates(paths))
            let grouping = TrashGroups.group(paths, existing: existing)
            let noteByPath = Dictionary(notes.map { ($0.relativePath, $0) }, uniquingKeysWith: { first, _ in first })
            let fileByPath = Dictionary(files.map { ($0.relativePath, $0) }, uniquingKeysWith: { first, _ in first })
            trashed = notes
            trashedFiles = files
            trashFolders = grouping.folders.map { group in
                TrashFolder(folder: group.folder,
                            notes: group.paths.compactMap { noteByPath[$0] },
                            files: group.paths.compactMap { fileByPath[$0] })
            }
        }
    }

    /// 휴지통의 폴더를 **통째로** 원래 자리로 (292).
    func restoreTrashFolder(_ folder: TrashFolder) async {
        guard let store else { return }
        let total = folder.paths.count
        let restored = await working(String(localized: "폴더를 되돌리는 중"), total: total) { meter in
            await store.restoreTrashedFolder(folder.folder, paths: folder.paths, meter: meter)
        }
        log("폴더 되돌림: \(folder.folder) · \(restored)/\(total)")
        await reloadTrash()
        await reloadFolders()
        await reloadNotes()
        if restored == total {
            notify(String(localized: "\(folder.folder) 폴더를 되돌렸습니다 — 노트 \(folder.notes.count)개 · 첨부 \(folder.files.count)개."))
        } else {
            report(String(localized: "\(folder.folder) 폴더에서 \(total - restored)개를 되돌리지 못했습니다. 휴지통에 남아 있습니다."))
        }
    }

    /// 휴지통의 첨부 하나를 원래 자리로 (173).
    func restoreAttachment(_ file: TrashedFile) async {
        guard let store else { return }
        do {
            let restored = try await store.restoreAttachment(file.relativePath)
            log("첨부 되돌림: \(restored)")
            await reloadTrash()
            lastError = nil
        } catch {
            lastError = String(localized: "첨부를 되돌리지 못했습니다: \(error.localizedDescription)")
        }
    }

    // MARK: - 읽기 ↔ 쓰기 자리 (176)

    /// 지금 화면이 말한 **보던 자리.** 편집기는 줄(`line`)을, 웹뷰는 맨 위 블록의 순번(`block`)과 그 안의
    /// 비율(`fraction`)을 말한다. 둘 다 못 재면 전체 길이 대비 비율(`ratio`)만.
    struct Spot: Equatable {
        var line: Int?
        var block: Int?
        var fraction: Double = 0
        var ratio: Double = 0
    }

    /// 새 화면이 가야 할 자리. 한 번 쓰면 화면이 `spotRestored()` 로 지운다.
    struct SpotRestore: Equatable, Identifiable {
        let id = UUID()
        let spot: Spot
    }

    /// **지금 화면에 자리를 묻는 중.** 화면이 `reportSpot` 으로 답하면 모드를 바꾼다.
    @Published private(set) var spotRequest: UUID?
    @Published private(set) var spotToRestore: SpotRestore?
    /// 이미 답을 받은 물음. 저장하는 동안 `spotRequest` 를 쥐고 있으므로, 늦게 온 답이나
    /// 기다림 끝의 물러서기가 **두 번 바꾸지 않게** 따로 적는다.
    private var spotAnswered: UUID?

    /// 위 도구 줄의 **읽기 · 쓰기** 단추 (⌘E). 바꾸기 전에 보던 자리를 묻는다 (176).
    /// 화면이 답을 못 하면(아직 안 떴다 등) 0.4초 뒤에 그냥 바꾼다 — 예전처럼 맨 위로.
    func toggleReading() {
        guard spotRequest == nil else { return }
        let id = UUID()
        spotRequest = id
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard let self, self.spotRequest == id, self.spotAnswered != id else { return }
            self.spotAnswered = id
            self.log("자리 잇기: 화면이 답하지 않아 그냥 바꿈")
            self.finishToggle(nil)
        }
    }

    /// 지금 화면이 보던 자리를 알려 왔다.
    func reportSpot(_ spot: Spot?) {
        guard let id = spotRequest, spotAnswered != id else { return }
        spotAnswered = id
        finishToggle(spot)
    }

    func spotRestored() {
        spotToRestore = nil
    }

    private func finishToggle(_ spot: Spot?) {
        let toReading = !isReading
        let restore = spot.map { SpotRestore(spot: translate($0, toReading: toReading)) }
        guard toReading else {
            spotToRestore = restore
            isReading = false
            spotRequest = nil
            return
        }
        // 다른 노트를 고치고 왔을 수 있다 — 읽기로 넘어갈 때 이 노트를 가리키는 노트를 다시 센다 (212).
        backlinksCounted = nil
        // **읽기로 넘기기 전에 쓰고, 다 쓴 뒤에 넘긴다.** 읽기 화면은 쓴 글로 다시 렌더한다 —
        // 먼저 넘기면 옛 페이지가 떠서 자리를 잡은 뒤 새 페이지가 다시 떠 맨 위로 간다.
        // 그동안 `spotRequest` 를 쥐고 있어 단추를 또 눌러도 겹치지 않는다.
        Task {
            await save()
            // 쓰는 동안 미뤄 둔 페이지를 **넘기기 전에** 그린다 (229) — 넘긴 뒤 그리면 옛 페이지가 먼저 뜬다.
            if pageIsStale, let path = draftPath { await renderReading(path: path, text: isDirty ? draft : noteText) }
            // 쓸 글이 없었으면 저장이 다시 그리지 않는다 — 그래도 세기는 다시 한다.
            if let path = draftPath, backlinksCounted != path { refreshBacklinks(for: path) }
            spotToRestore = restore
            isReading = true
            spotRequest = nil
        }
    }

    /// 한쪽 화면의 자리를 다른 쪽 화면의 말로 옮긴다. **줄 번호 하나로 잇는다** — 블록 표는
    /// 편집기의 글에서 새로 만든다(읽기 HTML 에 붙은 것과 같은 셈 · `LineMap`).
    private func translate(_ spot: Spot, toReading: Bool) -> Spot {
        let text = draft.isEmpty ? noteText : draft
        let blocks = LineMap.blocks(markdown: text)
        var out = Spot(ratio: spot.ratio)
        if toReading {
            if let line = spot.line, let anchor = LineMap.anchor(forLine: line, in: blocks) {
                out.block = anchor.index
                out.fraction = anchor.fraction
            }
        } else if let block = spot.block {
            out.line = LineMap.line(forBlock: block, fraction: spot.fraction, in: blocks)
        }
        let way = toReading ? String(localized: "쓰기 → 읽기") : String(localized: "읽기 → 쓰기")
        let line = (toReading ? spot.line : out.line).map(String.init) ?? "없음"
        let block = (toReading ? out.block : spot.block).map(String.init) ?? "없음"
        let percent = spot.ratio.isFinite ? Int((spot.ratio * 100).rounded()) : 0   // NaN 이면 Int 가 끈다 (184)
        log("자리 잇기: \(way) · 줄 \(line) · 블록 \(block) · 전체의 \(percent)%")
        return out
    }

    // MARK: - 안 쓰는 첨부 (174)

    enum UnusedAttachments: Equatable {
        case counting
        /// 아직 안 내려온 노트가 있어 셀 수 없다 — 그 노트가 쓸 수도 있다.
        case cannotJudge
        case ready([TrashedFile])
    }

    @Published private(set) var unusedAttachments: UnusedAttachments = .counting
    /// 마지막으로 센 때 (310). 설정 줄의 수는 **앱이 켜진 뒤 한 번 · 1분 지난 뒤** 다시 센다 — 폴더 전체를 읽는 셈이라 설정을 열 때마다 세지 않는다.
    /// 치우기 · 화면 열기는 언제나 다시 센다.
    private var unusedCountedAt: Date?

    /// 설정이 열릴 때 (310). 센 지 1분이 안 됐으면 그대로 둔다.
    func countUnusedAttachmentsIfStale() async {
        if let at = unusedCountedAt, Date().timeIntervalSince(at) < 60 { return }
        await countUnusedAttachments()
    }

    /// 설정 줄에 쓸 수 — 셀 수 있을 때만. 세는 중이거나 아직 안 내려온 노트가 있으면 `nil` (*0개* 로 보이면 거짓말이다).
    var unusedAttachmentCount: Int? {
        if case .ready(let files) = unusedAttachments { return files.count }
        return nil
    }

    /// 폴더 전체를 읽어 **어느 노트도 쓰지 않는 첨부**를 센다. 셈은 노트 지우기(172)와 같은 것 —
    /// `AttachmentLedger` 하나다.
    func countUnusedAttachments() async {
        guard let store else { return }
        unusedCountedAt = Date()
        unusedAttachments = .counting
        let census = await store.attachmentCensus()
        guard let paths = AttachmentLedger.unused(notes: census.notes, trashed: census.trashed,
                                                  files: census.files) else {
            unusedAttachments = .cannotJudge
            return
        }
        unusedAttachments = .ready(paths.map { TrashedFile(relativePath: $0, size: census.sizes[$0] ?? 0) })
    }

    /// 안 쓰는 첨부를 **휴지통으로.** 확인은 화면이 받았다. 휴지통 화면에서 되돌릴 수 있다.
    func trashUnusedAttachments(_ files: [TrashedFile]) async {
        guard let store else { return }
        let moved = await working(String(localized: "안 쓰는 첨부를 휴지통으로 옮기는 중"), total: files.count) { meter in
            await store.trashAttachments(files.map(\.relativePath), meter: meter)
        }
        log("안 쓰는 첨부 휴지통으로: \(moved)/\(files.count)")
        if moved < files.count {
            lastError = String(localized: "첨부 \(files.count - moved)개를 옮기지 못했습니다.")
        }
        await reloadTrash()
        await countUnusedAttachments()
    }

    /// 폴더 안 파일의 주소 — 미리보기(QuickLook)에 넘긴다.
    func fileURL(_ relativePath: String) -> URL? {
        store?.root.appendingPathComponent(relativePath)
    }

    /// 원래 폴더로 되돌린다. 폴더 수와 목록을 함께 새로 읽는다 — 보고 있는 폴더가
    /// 아니면 목록에는 안 보이는 것이 맞다. 행이 폴더 이름을 보여 준다 (빌드 15 · 9번).
    func restore(_ note: NoteSummary) async {
        guard let store else { return }
        do {
            let restored = try await working(String(localized: "되돌리는 중")) { _ in
                try await store.restore(note.relativePath)
            }
            log("되돌림: \(restored)")
            await reloadTrash()
            await reloadFolders()
            await reloadNotes()
            lastError = nil
        } catch {
            lastError = String(localized: "되돌리지 못했습니다: \(error.localizedDescription)")
        }
    }

    /// **되돌릴 수 없는 유일한 삭제.** 확인 문구가 다르면 아무것도 안 하고 그 사실을 띄운다.
    /// 대상을 인자로 받는 이유는 `finishRename` 과 같다 — 창이 닫히며 `purging` 이 먼저 비워진다.
    func finishPurge(_ target: Purge) async {
        guard let store else { return }
        purging = nil
        let typed = purgeText.trimmingCharacters(in: .whitespacesAndNewlines)
        purgeText = ""
        guard typed == Self.purgeConfirmation else {
            lastError = String(localized: "확인 문구가 다릅니다. \(Self.purgeConfirmation) 라고 그대로 입력해야 지웁니다.")
            return
        }
        do {
            // 휴지통 비우기는 iCloud 가 파일마다 지우는 것을 기다린다 — 수천 개면 몇십 초 (259). 몇 개인지는 셀 수 없어 도는 표시만.
            switch target {
            case .all:
                try await working(String(localized: "휴지통을 비우는 중")) { _ in try await store.emptyTrash() }
            case .one(let note):
                let hint = await attachmentHint(for: note.relativePath)
                try await working(String(localized: "영구 삭제하는 중")) { _ in try await store.deleteTrashed(note.relativePath, hint: hint) }
            case .folder(let folder):
                let result = try await working(String(localized: "영구 삭제하는 중")) { meter in
                    try await store.purgeTrashedFolder(folder.folder, meter: meter)
                }
                log("휴지통 폴더 영구 삭제: \(folder.folder) · \(result.deleted)개 · 남김 \(result.kept)개")
                if result.kept > 0 {
                    await reloadTrash()
                    notify(String(localized: "다른 노트가 쓰는 첨부 \(result.kept)개는 남겼습니다. 되돌리면 그 노트에서 다시 보입니다."))
                    return
                }
            }
            await reloadTrash()
            lastError = nil
        } catch {
            lastError = String(localized: "영구 삭제하지 못했습니다: \(error.localizedDescription)")
        }
    }

    // MARK: - 검색 (ADR-0003 · 설계서 §7.5)

    /// **⌘F 를 누른 때** (230). 검색 칸은 노트 목록에 붙어 있어, 목록이 화면에 없으면 바깥(`RootView`)이 목록을 꺼내고
    /// 이것을 남긴다 — 목록이 서면 칸을 연다. 2초가 지난 부탁은 버린다 (폴더 화면에서 눌렀다가 한참 뒤 폴더를 열 때 칸이 불쑥 뜨지 않게).
    @Published var searchRequestedAt: Date?

    /// 검색 칸의 글. 150ms 디바운스로 `searchResults` 가 따라온다.
    @Published var searchText = "" {
        didSet { scheduleSearch() }
    }
    @Published private(set) var searchResults: [SearchHit] = []
    /// 찾기 결과가 한도(200)를 넘어 잘렸나 (272) — 화면이 *여기까지만* 이라고 알린다.
    @Published private(set) var searchTruncated = false
    @Published private(set) var isSearching = false
    @Published private(set) var indexStatus = IndexStatus()
    /// **색인이 도는 중인가** (T8). 표시가 없으면 사용자가 또 누르고, 누를 때마다
    /// 앞 작업을 접고 처음부터 다시 만든다. 도는 동안 단추를 막는다.
    @Published private(set) var isIndexing = false
    /// 마지막으로 목록을 읽는 데 걸린 시간 (S1) · 검색에 걸린 시간 (A5c). 진단에 보인다.
    // MARK: - 오래 걸리는 일 (259)

    /// **화면 아래 띠에 보이는 일** (259, 2026-10-20 사용자 — *지우거나 로딩하거나 등등 작업 시간이 오래 걸리는 경우 화면이 멈춰있는
    /// 것처럼 보인다 · 진행률을 표시해 사용자가 진행 중임을 인지할 수 있게*). `total` 이 nil 이면 몇 개인지 모른다 — 도는 표시만.
    struct Work: Equatable {
        let title: String
        var done: Int
        var total: Int?
    }
    @Published private(set) var work: Work?
    private struct WorkEntry {
        let token: UUID
        var work: Work
        var shown: Bool
    }
    private var works: [WorkEntry] = []
    /// 이보다 빨리 끝나면 띠를 띄우지 않는다 — 잠깐 번쩍이는 띠가 더 거슬린다.
    private static let workDelay = Duration.milliseconds(400)

    /// **오래 걸릴 수 있는 일을 띠에 보이며 한다.** 0.4초 안에 끝나면 아무것도 안 보인다. 일은 `meter` 로 몇 개 했는지 알린다.
    /// 둘이 겹치면 나중에 시작한 것을 보인다. 안에서 또 부르면(폴더 지우기 → 목록 다시 읽기) 바깥 띠 하나로 간다.
    func working<T>(_ title: String, total: Int? = nil,
                    _ body: (WorkMeter) async throws -> T) async rethrows -> T {
        if WorkScope.active.get() { return try await body(.none) }
        let token = UUID()
        works.append(WorkEntry(token: token, work: Work(title: title, done: 0, total: total), shown: false))
        let reveal = Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.workDelay)
            guard !Task.isCancelled else { return }
            self?.revealWork(token)
        }
        defer {
            reveal.cancel()
            works.removeAll { $0.token == token }
            showWork()
        }
        let meter = WorkMeter { done, total in
            Task { @MainActor in self.advanceWork(token, done: done, total: total) }
        }
        return try await WorkScope.active.withValue(true) { try await body(meter) }
    }

    private func revealWork(_ token: UUID) {
        guard let at = works.firstIndex(where: { $0.token == token }) else { return }
        works[at].shown = true
        showWork()
    }

    private func advanceWork(_ token: UUID, done: Int, total: Int?) {
        guard let at = works.firstIndex(where: { $0.token == token }) else { return }
        works[at].work.done = done
        if let total { works[at].work.total = total }
        if works[at].shown { showWork() }
    }

    private func showWork() {
        let next = works.last(where: \.shown)?.work
        if next != work { work = next }
    }

    @Published private(set) var listSeconds: Double = 0
    @Published private(set) var searchSeconds: Double = 0
    /// **노트 하나를 여는 데 걸린 시간** (253 · 전수 조사) — 파일 읽기 · 읽기 화면 그리기 · 역링크 세기. 진단에 보인다.
    /// `read` 에는 앞에 줄 선 파일 담당의 일을 기다린 시간이 섞인다 — 그래서 큰 폴더에서 이것이 늘면 어디가 막는지 알 수 있다.
    struct OpenTiming: Equatable {
        var path = ""
        var read: Double = 0
        var render: Double = 0
        var backlinks: Double = 0
        var total: Double = 0
        var renderedNow = false
    }
    @Published private(set) var openTiming = OpenTiming()
    /// 목록의 첫 줄 미리보기 — **색인에서만** (설계서 §7.5). 색인 전이면 빈칸.
    private var previews: [String: String] = [:]
    private var searchTask: Task<Void, Never>?
    private var indexTask: Task<Void, Never>?

    /// 목록이 같은가 — 경로 · 시각 · 크기로 본다. 같은 값이면 화면을 안 건드린다.
    /// **줄 자체를 견딘다** (156). 값을 골라 이어 붙인 지문을 쓰지 않는다 —
    /// 고르는 순간 빠뜨릴 수 있고, 실제로 `isDownloaded` 를 빠뜨려
    /// **`받는 중` 딱지가 안 사라졌다.** 규칙은 `NoteSummary.forComparing` 에 있다.
    private static func fingerprint(_ notes: [NoteSummary]) -> [NoteSummary] {
        notes.map(\.forComparing).sorted { $0.relativePath < $1.relativePath }
    }

    private static func withPreviews(_ notes: [NoteSummary], from previews: [String: String]) -> [NoteSummary] {
        notes.map { note in
            let line = previews[note.relativePath] ?? ""
            guard line != note.preview else { return note }
            return NoteSummary(relativePath: note.relativePath, title: note.title, preview: line,
                               modifiedAt: note.modifiedAt, size: note.size, isDownloaded: note.isDownloaded)
        }
    }

    private func scheduleSearch() {
        searchTask?.cancel()
        let text = searchText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { searchResults = []; searchTruncated = false; isSearching = false; return }
        isSearching = true
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled, let self, let index = self.index else { return }
            // **검색에 걸린 시간도 앱이 잰다** (A5c · S6 — 0.5초 안).
            let started = Date()
            let found = await index.search(text)
            let hits = found.hits
            guard !Task.isCancelled else { return }
            self.searchSeconds = Date().timeIntervalSince(started)
            if self.searchSeconds > 0.2 || self.indexStatus.noteCount >= 100 {
                self.log("검색 \(text) — \(String(format: "%.2f", self.searchSeconds))초 · \(hits.count)건")
            }
            self.searchResults = hits
            if self.searchTruncated != found.truncated { self.searchTruncated = found.truncated }
            self.isSearching = false
        }
    }

    /// 목록이 바뀔 때마다 **바뀐 파일만** 다시 색인한다. 겹치면 앞 것을 접는다.
    /// 첫 색인은 뒤에서 돈다 — 목록은 기다리지 않는다 (S1).
    private func scheduleIndexRefresh() {
        indexTask?.cancel()
        isIndexing = true
        indexTask = Task { [weak self] in
            guard let self else { return }
            // 접힌 것이면 끄지 않는다 — 뒤이어 선 작업이 그 깃발의 임자다.
            defer { if !Task.isCancelled { self.isIndexing = false } }
            // **잠깐 기다렸다 돈다** (254) — 목록 다시 읽기가 잇달아 오면(폴더 바꾸기 · 옮기기 · 지켜보기) 앞 것을 접고 한 번만.
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let index = self.index, let store = self.store else { return }
            // 색인은 폴더 **전체**를 안다 — 하위 폴더까지. 목록은 보고 있는 폴더뿐이다.
            let (all, complete) = await store.allNotesChecked()
            guard !Task.isCancelled else { return }
            if !complete { self.log("폴더 목록을 다 읽지 못함 — 이번 색인은 지우기를 건너뜀") }
            self.noteRecentTargets(all)
            // **제 띠로** (259) — 처음 색인 · 다른 기기에서 많이 바뀌었을 때 몇 개 중 몇 개인지. 이 일은 부른 일(폴더 지우기 등)보다
            // 오래 갈 수 있어 그 띠 안에 묻지 않는다 (`WorkScope` 를 끄고 따로 세운다). 빨리 끝나면(대개) 띠가 안 뜬다.
            let first = self.selectedFolder
            let changed = await WorkScope.active.withValue(false) {
                await self.working(String(localized: "검색 색인을 만드는 중")) { meter in
                    // 275 — 보는 폴더 · 최근 고친 노트부터.
                    await index.refresh(all, first: first, complete: complete, meter: meter) { path in try await store.readText(at: path) }
                }
            }
            guard !Task.isCancelled else { return }
            self.indexStatus = await index.status
            if changed > 0 || self.previews.isEmpty {
                self.previews = await index.firstLines()
                let refreshed = Self.withPreviews(self.notes, from: self.previews)
                if refreshed != self.notes { self.notes = refreshed }   // 같으면 목록을 다시 그리지 않는다 (257)
                if changed > 0 { self.log("색인 갱신: \(changed)개 (\(self.indexStatus.noteCount)개 · \(String(format: "%.2f", self.indexStatus.lastRefreshSeconds))초)") }
            }
            // 다른 노트가 바뀌었으면 이 노트를 가리키는 노트도 달라졌을 수 있다 (253) — 색인에서 다시 센다 (가볍다).
            if changed > 0, let path = self.draftPath, self.backlinksOwner == path { self.refreshBacklinks(for: path) }
            if !self.searchText.isEmpty { self.scheduleSearch() }
        }
    }

    /// **방금 저장한 노트 하나만 색인한다** (254). 예전에는 저장마다 폴더 전체를 훑고(`allNotes`) 색인 표 전체를 두 번 읽어
    /// 목록을 통째로 다시 넣었다 — 치다 멈출 때마다. 이제 그 줄만: 색인 한 줄 · 미리보기 한 줄 · 공유 창의 최근 노트 한 자리.
    private func indexSaved(_ path: String, text: String, stamp: FileStamp?) async {
        guard let index else { return }
        let name = path.split(separator: "/").last.map(String.init) ?? path
        let summary = NoteSummary(relativePath: path, title: Paths.baseName(name), preview: "",
                                  modifiedAt: stamp?.modifiedAt ?? Date(), size: stamp?.size ?? text.utf8.count,
                                  isDownloaded: true)
        let line = await index.update(summary, text: text)
        previews[path] = line
        // 353 — 같은 값이면 넣지 않는다. `@Published` 는 같은 값을 넣어도 화면 전체에 알려, 자동 저장마다 여러 번 다시 그렸다.
        let status = await index.status
        if status != indexStatus { indexStatus = status }
        if let at = notes.firstIndex(where: { $0.relativePath == path }), notes[at].preview != line {
            let old = notes[at]
            notes[at] = NoteSummary(relativePath: old.relativePath, title: old.title, preview: line,
                                    modifiedAt: old.modifiedAt, size: old.size, isDownloaded: old.isDownloaded)
        }
        // 방금 고친 노트가 가장 최근이다 — 공유 창 · 폴더 화면의 *최근 고친 노트* 도 그 줄만 앞으로 (244 · 249 · 261).
        if Paths.isNoteFile(path) {
            let title = recentNotes.first { $0.relativePath == path }?.title ?? summary.title
            // 353 — 고친 뒤 **한 번에** 넣는다. 지우기 · 넣기를 따로 하면 화면에 두 번 알린다.
            var recent = recentNotes
            recent.removeAll { $0.relativePath == path }
            recent.insert(NoteSummary(relativePath: path, title: title, preview: "", modifiedAt: summary.modifiedAt,
                                      size: summary.size, isDownloaded: true), at: 0)
            recentNotes = recent
            if pinnedSet.contains(path) {
                recentOrder.removeAll { $0 == path }
                recentOrder.insert(path, at: 0)
            }
            publishShareTargets()
        }
        if !searchText.isEmpty { scheduleSearch() }
    }

    /// 설정 · 진단의 **색인 다시 만들기** — 통째로 지우고 처음부터 (ADR-0003).
    func rebuildIndex() async {
        guard let index else { return }
        await index.reset()
        previews = [:]
        log("색인을 지우고 다시 만듦")
        scheduleIndexRefresh()
    }

    // MARK: - 최근 일 (진단)

    /// 무슨 일이 있었는지 — 충돌 · 저장 실패 · 다른 기기 변경. 진단 화면이 보여 준다.
    /// 빨간 띠가 떴는데 원인을 모를 때 이것을 본다 (빌드 18 · 10번). 글은 담지 않는다.
    @Published private(set) var events: [String] = []

    private static let eventClock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    /// 최근 일을 비운다 (T9). 새 시험을 시작할 때 묵은 줄을 치우면 방금 한 일만 남는다.
    func clearEvents() { events.removeAll() }

    func log(_ message: String) {
        events.insert("\(Self.eventClock.string(from: Date())) \(message)", at: 0)
        // 80줄 (216) — 40줄은 목록 다시 읽기 몇 번에 밀려 정작 볼 줄이 1분 만에 사라졌다.
        if events.count > 80 { events.removeLast(events.count - 80) }
    }

    // MARK: - 다른 기기의 변경 지켜보기

    private var watcher: Task<Void, Never>?
    private var folderStamp: FileStamp?
    /// 마지막으로 충돌 판본을 훑은 때. 너무 자주 훑지 않는다.
    private var lastConflictSweep = Date.distantPast
    /// 고른 폴더(b)의 **지금 실제 경로** — 열 때 적어 두고 6초마다 북마크를 다시 풀어 견준다.
    private var chosenFolderPath = ""
    private var lastChosenFolderCheck = Date.distantPast
    /// **최상위 폴더의 도장은 따로 본다.** 보고 있는 폴더만 보면, 다른 기기가 최상위에
    /// 만든 폴더를 놓친다 — 폴더 화면이 안 바뀌던 까닭이다 (빌드 21 · 사용자).
    private var rootStamp: FileStamp?
    /// 마지막으로 폴더 목록을 통째로 다시 읽은 때. 하위 폴더 **안에** 노트가 생기면
    /// 최상위 시각은 안 바뀌므로, 노트 수를 맞추려면 이따금 통째로 읽어야 한다.
    private var lastFolderSweep = Date.distantPast

    /// 앱이 앞에 있는 동안 **몇 초마다 파일 도장을 본다.** iCloud 가 다른 기기의 변경을
    /// 내려놓으면 열린 노트는 (내가 치는 중이 아닐 때) 그 자리에서 새 글로 바뀌고, 폴더에
    /// 무엇이 생기거나 없어지면 목록이 새로 읽힌다 (빌드 18 · 10번 — 당겨야만 보였다).
    /// 내가 치는 중이면 손대지 않는다 — 그때는 저장이 충돌을 가린다 (A15).
    /// iCloud 가 스스로 만든 충돌 판본도 여기서 끌어낸다.
    func startWatching() {
        watcher?.cancel()
        watcher = Task { [weak self] in
            while !Task.isCancelled {
                await self?.checkForExternalChanges()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    func stopWatching() {
        watcher?.cancel()
        watcher = nil
    }

    func checkForExternalChanges() async {
        guard let store else { return }
        // 받는 중이던 노트는 다 왔는지 다시 본다 (86). 3초마다라 곧 열린다.
        if noteIsDownloading, selectedNoteID != nil {
            await loadSelectedText()
            if noteIsDownloading { return }
        }
        // 고른 폴더(b)가 **옮겨졌거나 휴지통에 갔거나 사라졌나.** 앱이 든 URL 은 처음 열 때의
        // 것이라 그것만 봐서는 모른다 (빌드 25 · 7 · 8번 — 다시 켜야만 알아챘다). 6초마다 북마크를
        // **다시 풀어 지금 실제 경로**를 본다: 휴지통 · 없음이면 기본 폴더로 돌아오며 알리고,
        // 경로가 달라졌으면 옮겨진 것이니 따라가며 최근 일에 적는다.
        if kind == .userChosen, Date().timeIntervalSince(lastChosenFolderCheck) > 6 {
            lastChosenFolderCheck = Date()
            let known = chosenFolderPath
            switch FolderSource.bookmarkedFolder() {
            case .stale, .none:
                log("고른 폴더가 휴지통에 가거나 사라져 기본 폴더로 돌아옴")
                lastError = String(localized: "고른 폴더가 휴지통에 가거나 사라져 기본 iCloud 폴더로 돌아왔습니다. 설정 → 폴더에서 다시 고를 수 있습니다.")
                await save()
                FolderSource.forget()
                await use(await FolderSource.current(launch: launch))
                return
            case .folder(let resolved):
                let now = FolderSource.livePath(of: resolved)
                if now != known {
                    log("고른 폴더가 옮겨져 따라감: \(resolved.lastPathComponent)")
                    await save()
                    await use(FolderChoice(url: resolved, kind: .userChosen, iCloudAvailable: iCloudAvailable, attempts: 0))
                    return
                }
            }
        }
        // 열린 노트
        // 치는 중(`isDirty`)이면 손대지 않는다 — 저장이 견주고 필요하면 충돌 사본을 만든다.
        let shownBefore = noteText
        if !isDirty, let path = draftPath, let known = draftStamp,
           let now = await store.stamp(of: path), now != known,
           let text = try? await store.readText(at: path),
           // **기다리는 사이에 치기 시작했거나 저장이 돌았으면 물러난다** (216) — 남의 글로 지금 친 글을 덮지 않는다. 다음 바퀴에 다시 본다.
           !isDirty, !isWriting, noteText == shownBefore, path == draftPath {
            draftStamp = now
            if text != noteText {
                noteText = text
                draft = text
                log("다른 기기의 변경을 불러옴: \(path)")
                if isReading { await renderReading(path: path, text: text) } else { pageIsStale = true }
            }
        }
        // **충돌 판본 훑기는 자주 하지 않는다.** 아직 안 내려온 판본을 읽으려면 iCloud 를
        // 기다려야 해서 파일 담당이 그동안 묶인다. 파일이 바뀌었을 때와 30초마다만 본다.
        if let path = draftPath, Date().timeIntervalSince(lastConflictSweep) > 30 {
            lastConflictSweep = Date()
            if let sweep = try? await store.surfaceConflictVersions(of: path) {
                if !sweep.made.isEmpty {
                    log("iCloud 충돌 판본 \(sweep.made.count)개를 사본으로 꺼냄: \(path)")
                    lastError = String(localized: "iCloud 가 다른 기기의 글을 따로 두었습니다. \(sweep.made.count)개를 (충돌 …) 사본으로 꺼냈습니다.")
                    await reloadNotes()
                }
                if sweep.pending > 0 {
                    // 아직 안 내려온 판본이다. **버리지 않았다** — 곧 다시 본다.
                    log("아직 안 내려온 충돌 판본 \(sweep.pending)개 — 그대로 두고 다시 봅니다: \(path)")
                    lastConflictSweep = Date().addingTimeInterval(-25)
                }
            }
        }
        // 보고 있는 폴더 — 노트가 생기거나 없어졌나
        let folderNow = await store.stamp(of: selectedFolder)
        // **치는 중 · 쓰는 중에는 미룬다** (216) — 다시 읽기는 열린 노트까지 다시 읽는 길이다. 시각은 그대로 두었다가 손을 멈추면 본다.
        if let known = folderStamp, let folderNow, folderNow != known, !isDirty, !isWriting {
            folderStamp = folderNow
            // **목록이 정말 달라졌을 때만 다시 읽는다** (216, 빌드 83 사용자 진단). 내 저장 몇 초 뒤 iCloud 가 폴더를 한 번 더
            // 만진다 — 올리기를 마치며 폴더 시각이 또 움직인다. 시각만 보고 다시 읽으면 저장할 때마다 목록 · 열린 노트 · 색인을
            // 다시 돌았다. 목록을 먼저 견주고 같으면 시각만 받아 둔다. 안쪽 폴더가 새로 생긴 것은 15초 훑기가 잡는다.
            let fresh = await store.notes(in: selectedFolder)
            if Self.fingerprint(fresh) != Self.fingerprint(notes) {
                // **무엇이 왔고 갔는지 적는다.** iCloud 는 같은 이름이 만나면 판본 대신 `A 2` 로
                // 이름을 바꾸기도 한다 — 그때 최근 일에 이 줄이 없으면 무슨 일인지 알 길이 없다 (빌드 20 · 1번).
                let before = Set(notes.map(\.relativePath))
                await reloadFolders()
                await reloadNotes()
                let after = Set(notes.map(\.relativePath))
                for path in after.subtracting(before).sorted() { log("다른 기기에서 온 새 노트: \(path)") }
                for path in before.subtracting(after).sorted() { log("다른 기기에서 사라진 노트: \(path)") }
                if after == before { log("폴더가 바뀌어 목록을 다시 읽음: \(selectedFolder.isEmpty ? "최상위" : selectedFolder)") }
            }
        } else if folderStamp == nil {
            folderStamp = folderNow
        }

        // 최상위 — 폴더가 생기거나 없어졌나. 보고 있는 폴더가 하위여도 이것은 본다.
        if !selectedFolder.isEmpty {
            let rootNow = await store.stamp(of: "")
            if let known = rootStamp, let rootNow, rootNow != known {
                rootStamp = rootNow
                // 폴더가 정말 생기거나 없어졌을 때만 적는다 (216) — iCloud 가 최상위를 만지는 일은 잦다.
                let before = folders
                await reloadFolders()
                if folders != before { log("최상위가 바뀌어 폴더 목록을 다시 읽음") }
            } else if rootStamp == nil {
                rootStamp = rootNow
            }
        }

        // 하위 폴더 **안**의 변화는 최상위 시각에 안 잡힌다 — 노트 수를 맞추려고
        // 15초마다 폴더 목록을 통째로 읽는다. 값이 같으면 화면은 안 흔들린다.
        //
        // **목록도 같이 견준다.** 폴더 시각에만 기대면, 그 시각이 어떤 이유로든 안 바뀔 때
        // 다른 기기의 삭제 · 추가를 놓친다 (빌드 25 · 사용자 — 아이패드를 켜 둔 채 두면
        // 아이폰에서 지운 것이 안 사라졌다). 목록을 실제로 읽어 다르면 그때만 반영한다.
        if Date().timeIntervalSince(lastFolderSweep) > 15 {
            lastFolderSweep = Date()
            // 다른 기기에서 고정한 것도 여기서 따라온다 (T10).
            await reloadPins()
            await reloadFolders()
            // **쓰는 중에는 하지 않는다** (228, 2026-10-09 전수 조사) — 폴더 시각 쪽(216)은 이미 막았는데 여기가 빠져 있었다.
            // 제목을 따라 이름을 바꾸는(`followTitle`) 틈에 목록을 읽으면 옛 이름이 목록에 없어 열린 노트가 닫혔다.
            if !isDirty, !isWriting {
                let fresh = await store.notes(in: selectedFolder)
                if Self.fingerprint(fresh) != Self.fingerprint(notes) {
                    log("목록이 달라져 다시 읽음: \(selectedFolder.isEmpty ? "최상위" : selectedFolder)")
                    folderStamp = await store.stamp(of: selectedFolder)
                    await reloadNotes()
                }
            }
        }
    }

    /// 사용자가 복사해 붙일 수 있는 것. **글과 사진은 담지 않는다.**
    var diagnosticsText: String {
        """
        느린 여백 진단
        판: \(Bundle.appVersion) (\(Bundle.appBuild))
        번들: \(Bundle.main.bundleIdentifier ?? "-")
        폴더 종류: \(kind.rawValue) (\(kind.label))
        iCloud 잡음: \(iCloudAvailable ? String(localized: "예") : String(localized: "아니오"))
        물러남: \(isFallenBackFromICloud ? String(localized: "예") : String(localized: "아니오"))
        경로: \(rootPath)
        노트: \(notes.count)개 · 하위 폴더: \(folders.count)개
        색인: \(indexStatus.noteCount)개 · trigram \(indexStatus.trigramAvailable ? String(localized: "있음") : String(localized: "없음(LIKE 만)")) · \(indexStatus.fileBytes / 1024)KB · 마지막 갱신 \(String(format: "%.2f", indexStatus.lastRefreshSeconds))초
        저장 안 된 글: \(isDirty ? String(localized: "있음") : String(localized: "없음"))
        마지막 저장: \(lastSaved.map { $0.formatted(date: .omitted, time: .standard) } ?? "없음")
        마지막 오류: \(lastError ?? "없음")
        최근 일:
        \(events.prefix(20).joined(separator: "\n"))
        """
    }

    // MARK: - 편집 · 자동 저장

    /// **이번에 열고 나서 고쳤나** (224, 2026-10-09 전수 조사). 제목 따라 이름 바꾸기(`followTitle`)는 **고친 노트에만** 한다 —
    /// 예전에는 보기만 해도 제어 센터 · 앱 전환(뒤로 가는 저장)에서 다른 앱이 만든 노트의 이름이 첫 줄로 바뀌었다.
    /// 노트를 새로 열 때 내린다 (`loadSelectedText` · `clearNote`).
    private var editedThisVisit = false

    /// 멈춘 뒤 얼마 만에 쓰나 (설계서 §7.3).
    private static let autosaveDelay = Duration.seconds(2)

    /// 편집기가 한 글자 바뀔 때마다 부른다.
    func noteEdited(_ text: String) {
        guard draftPath != nil, text != draft else { return }
        draft = text
        // 이미 더러우면 다시 넣지 않는다 — `@Published` 는 같은 값을 넣어도 화면에 알린다 (229).
        if !isDirty { isDirty = true }
        editedThisVisit = true
        scheduleAutosave()
    }

    /// **읽기 화면에서 체크상자를 눌렀다** (211). 그 줄의 `[ ]` · `[x]` 한 글자만 뒤집어
    /// 편집기와 **같은 문**(`noteEdited`)으로 넣고 바로 쓴다 — 본문을 고치는 길은 하나다 (CLAUDE.md §1).
    /// 저장이 읽기 화면을 다시 그린다 (`write` → `renderReading`). 체크상자 줄이 아니면 아무것도 안 한다.
    /// **줄바꿈 고치기** (287) — ··· 메뉴. 고를 때만 파일을 고친다 (ADR-0001 — 몰래 고치지 않는다).
    /// 쓰기 화면이면 **편집기가** 한 번의 바꾸기로 (되돌리기 한 번), 읽기 화면이면 체크상자와 **같은 문**(`noteEdited` → 저장)으로.
    /// 본문을 고치는 길은 이 둘뿐이다 (CLAUDE.md §1).
    func repairLineBreaks() async {
        guard draftPath != nil else { return }
        let text = isDirty ? draft : noteText
        let found = LineBreaks.count(text)
        guard !found.isEmpty else { return }
        let message = String(localized: "보이지 않는 줄바꿈 · 빈칸 글자 \(found.breaks + found.spaces)개를 고쳤습니다")
        if isReading {
            noteEdited(LineBreaks.repaired(text))
            await save()
            notify(message + ".", aboutNote: true)
        } else {
            format(.repairLineBreaks)
            notify(message + String(localized: ". 되돌리기로 무를 수 있습니다."), aboutNote: true)
        }
    }

    func toggleTask(line: Int) async {
        guard draftPath != nil else { return }
        let text = isDirty ? draft : noteText
        guard let toggled = TaskToggle.toggled(text, line: line) else {
            log("체크상자 줄이 아님: \(line)")
            return
        }
        noteEdited(toggled)
        await save()
    }

    private func scheduleAutosave() {
        autosave?.cancel()
        autosave = Task { [weak self] in
            try? await Task.sleep(for: Self.autosaveDelay)
            guard !Task.isCancelled else { return }
            await self?.save()
        }
    }

    /// 지금 쓴다. 노트를 바꾸기 전 · 앱이 뒤로 갈 때 · 읽기로 넘길 때 부른다.
    ///
    /// **저장은 한 번에 하나만 돈다** (빌드 29 · 4번). 부르는 곳이 여럿이다 — 2초 자동
    /// 저장 · 제목 줄 이탈(89) · 노트 바꾸기 · 앱이 뒤로 가기 · 지켜보기. 이것들이
    /// 겹쳐 돌면 앞엣것이 옛 글을 디스크에 넣는 사이 뒤엣것이 새 글을 넣어, 다음 저장이
    /// **제 손으로 쓴 글을 남의 글로 보고** 충돌 사본을 만들었다. 뒤엣것은 앞엣것이
    /// 끝나기를 기다린다.
    func save(settlingTitle: Bool = false) async {
        autosave?.cancel()
        autosave = nil
        // **쓰기 안에서 다시 불렸다.** 충돌 사본을 만든 뒤 목록을 다시 읽는 길이 여기로
        // 돌아온다 (`reloadNotes` → `loadSelectedText` → `save`). 앞엣것을 기다리면
        // 그것이 곧 나 자신이라 영영 안 끝난다. 이미 쓰는 중이니 할 일도 없다.
        //
        // **그 길만 물러난다** (223, 2026-10-09 전수 조사). 예전에는 `isWriting` 이면 **누가 불렀든** 물러났다 —
        // 자동 저장이 쓰는 사이에 친 글자가 있는데 노트를 떠나면, 떠나는 쪽의 `save` 가 그냥 돌아오고 `clearNote` 가
        // 그 글자를 지웠다 (쓰는 중이던 글은 그 글자 **앞**까지였다). 이제 다른 길에서 온 저장은 앞의 쓰기를 기다렸다가
        // 남은 글을 한 번 더 쓴다. 다시 불린 길은 쓰기가 그 호출을 감싸 표시한다 (`SaveReentry`).
        guard !SaveReentry.fromWrite.get() else { return }
        let queued = saveChain
        let task = Task { @MainActor [weak self] in
            await queued?.value
            await self?.write(settlingTitle: settlingTitle)
        }
        saveChain = task
        await task.value
    }

    /// 실제로 쓰는 자리. `save` 만 부른다 — 줄 세우기는 그쪽이 한다.
    ///
    /// **자료 유실이 가장 비싼 자리다.** 실패하면 오류를 올리고 `isDirty` 를
    /// 그대로 둔다 — 다음 기회(2초 뒤 · 화면 전환 · 앱 종료 직전)에 다시 쓴다.
    /// `settlingTitle` 은 **제목 줄을 떠났다**는 뜻 — 그때만 파일명을 맞춘다 (89).
    private func write(settlingTitle: Bool) async {
        guard let store, var path = draftPath else { return }
        isWriting = true
        defer { isWriting = false }
        guard isDirty else {
            // 쓸 글은 없지만 **제목 줄을 떠났다** — 이름은 맞춰야 한다 (빌드 29 · 2번).
            // 제목을 치고 2초가 지나면 자동 저장이 글을 먼저 넣어 버린다. 그때는 더는
            // 더럽지 않으니 여기서 물러나면 **이름이 영영 안 맞는다.**
            if settlingTitle { await followTitle(of: draft, at: path) }
            return
        }
        // **쓸 글과 견줄 글을 여기서 한 번 붙든다** (빌드 29 · 4번). 아래의 `await` 가
        // 도는 동안 사용자는 계속 친다. 그때 `draft` 를 다시 읽으면 **디스크에 간 글**과
        // **기억해 둔 글**이 어긋나고, 다음 저장이 그 어긋남을 다른 기기의 글로 읽어
        // 헛충돌 사본을 만든다. 지금 쓰는 것은 이 글 하나다.
        let written = draft
        let expecting = noteText
        let original = path
        let session = editorSession
        var conflictPath: String?
        do {
            // **덮어쓰기 전에 파일이 그대로인지 본다** (설계서 §7.2 · A15). 검사는 저장소가
            // 조정 **안**에서 한다 — 검사와 쓰기 사이에 다른 기기의 글이 들어와도 덮지 않는다.
            // 정말 다른 글이면 **덮어쓰지 않고** `이름 (충돌 …).md` 로 나란히 쓰고 그쪽을 연다.
            do {
                try await store.writeText(written, to: path, expecting: expecting)
                // **저장 실패 알림만 거둔다** (225, 2026-10-09 전수 조사). 예전에는 성공한 저장이 **어떤 알림이든** 지웠다 —
                // 2초 자동 저장이 *다른 기기에서 고친 노트라 나란히 저장했다* · *사진 n장을 넣지 못했다* 를 읽기도 전에 걷었다.
                // 그 알림들은 사람이 띠를 눌러 닫거나, 사람이 다음 일을 할 때(만들기 · 옮기기 …) 걷힌다.
                if saveFailed { lastError = nil }
                reviewLedger.noteSaved()   // 평가 부탁 — 저장한 날 수 (`ReviewPrompt`)
            } catch WriteConflict.changedOnDisk {
                let name = path.split(separator: "/").last.map(String.init) ?? path
                let conflict = try await store.createNote(
                    named: FolderStore.conflictName(for: name),
                    in: Paths.directory(of: path), text: written)
                // `draftPath` 는 아래에서 **노트가 그대로인지 본 뒤에** 넣는다 (350) — 쓰는 사이 다른 노트가 열렸으면
                // 그 노트의 다음 저장이 이 충돌 사본으로 갈 뻔했다.
                path = conflict
                conflictPath = conflict
                let shown = conflict.split(separator: "/").last.map(String.init) ?? conflict
                lastError = String(localized: "다른 기기에서 고친 노트입니다. 내 글은 \(shown) 로 나란히 저장했습니다.")
                log("충돌: \(name) 이 디스크에서 바뀌어 내 글을 \(shown) 로 저장")
            }
            // **쓰는 사이에 다른 노트로 넘어갔다면** 지금 상태(글 · 도장 · 읽기 화면)는 그 노트의 것이다 — 손대지 않는다 (223).
            // 저장이 앞의 쓰기를 기다리게 된 뒤로는 노트를 떠나는 길이 먼저 남은 글을 쓰고 넘어가므로 드물다. 남는 길을 막아 둔다.
            guard editorSession == session else {
                log("저장하는 사이 노트가 바뀌어 화면 상태는 그대로 둠: \(path)")
                return
            }
            if let conflictPath { draftPath = conflictPath }
            draftStamp = await store.stamp(of: path)
            // **내 저장도 폴더 시각을 바꾼다** (216, 2026-10-06 사용자 진단 — 최근 일에 *폴더가 바뀌어 목록을 다시 읽음* 이 3~4초마다).
            // 파일을 원자적으로 갈아 끼우면 폴더 안의 항목이 바뀌어 폴더 시각이 움직인다. 적어 두지 않으면 3초 지켜보기가 그것을
            // 다른 기기의 변화로 읽고, 치는 동안 저장할 때마다 목록 · 열린 노트를 다시 읽었다. 그 사이에 진짜 남의 변화가 섞였다면
            // 15초 목록 견주기가 잡는다.
            if Paths.directory(of: path) == selectedFolder {
                folderStamp = await store.stamp(of: selectedFolder)
            }
            noteText = written
            // 쓰는 동안 더 쳤으면 **아직 더럽다.** 무턱대고 내리면 그 글자들이 다음
            // 편집 때까지 파일에 안 들어간다 (빌드 29 · 4번).
            isDirty = draft != written
            if saveFailed { saveFailed = false }   // 353 — 같은 값을 다시 넣지 않는다
            lastSaved = Date()
            if let conflictPath {
                // 더러움을 내린 **뒤에** 목록을 읽는다 — 안 그러면 다시 읽기가 저장을 또 부른다.
                if selectedNoteID == original { selectedNoteID = conflictPath }
                // 이 안에서 `save` 가 다시 불린다 — 표시해 두어 그쪽이 나(쓰는 중)를 기다리지 않게 한다 (223).
                await SaveReentry.fromWrite.withValue(true) { [self] in await self.reloadNotes() }
            }
            // 목록은 최근 수정순인데 저장한다고 다시 읽지는 않는다 — 그러면 고친 노트가
            // 위로 안 올라온다 (48). 그 한 줄만 새 시각으로 바꿔 다시 정렬한다.
            if let at = notes.firstIndex(where: { $0.relativePath == path }) {
                let old = notes[at]
                // **시각과 크기는 방금 잰 파일 도장으로** (216) — 목록을 읽는 쪽(`FolderStore.notes`)과 같은 값이라야 한다.
                // 예전에는 지금 시각 · 글자 수(UTF-16)를 넣어, 한글 노트는 바이트 수와 늘 달랐다 — 15초 목록 견주기가 저장할 때마다
                // *목록이 달라져 다시 읽음* 으로 읽었다 (2026-10-06 사용자 진단). 같은 것을 재는 곳이 둘이면 갈린다 (CLAUDE.md §1).
                let fresh = NoteSummary(relativePath: old.relativePath, title: old.title,
                                        preview: old.preview, modifiedAt: draftStamp?.modifiedAt ?? Date(),
                                        size: draftStamp?.size ?? old.size, isDownloaded: old.isDownloaded)
                // **그 줄만 맨 앞으로** (254) — 목록은 최근 고친 순이고 방금 고친 것이 가장 최근이다. 전체를 다시 정렬하지 않는다.
                var updated = notes
                updated.remove(at: at)
                updated.insert(fresh, at: 0)
                notes = updated
            }
            // **읽기 화면이 보일 때만 다시 그린다** (229). 쓰는 동안에는 2초 자동 저장마다 노트 전체를 HTML 로 바꾸고
            // 있었다 — 보이지도 않는 페이지를. 이제 낡았다고 표시만 하고, 읽기로 넘어갈 때 그린다 (`finishToggle` · `isReading`).
            if isReading { await renderReading(path: path, text: written) } else { pageIsStale = true }
            // **제목 줄에 커서가 있는 동안에는 이름을 안 바꾼다** (89).
            if settlingTitle || !cursorOnTitleLine {
                await followTitle(of: written, at: path)
            }
            // 저장한 노트 하나만 색인한다 (254). 이름이 바뀌었으면 `followTitle` 이 색인의 경로를 옮겼다 — 지금 경로로 쓴다.
            if let now = draftPath, editorSession == session { await indexSaved(now, text: written, stamp: draftStamp) }
            if isDirty { scheduleAutosave() }
        } catch ReadError.notDownloaded {
            // 디스크를 확인할 수 없어 **덮지 않았다.** `isDirty` 를 그대로 둬 다음 기회에 다시 쓴다 (86).
            saveFailed = true
            lastError = String(localized: "iCloud 에서 받는 중이라 아직 저장하지 않았습니다. 잠시 뒤 다시 저장합니다.")
            log("내려받는 중이라 저장을 미룸: \(path)")
        } catch {
            saveFailed = true
            lastError = String(localized: "저장하지 못했습니다: \(error.localizedDescription)")
            log("저장 실패: \(path) — \(error.localizedDescription)")
        }
    }

    /// **첫 줄 `# 제목` 을 파일명이 따라간다** (54, 사용자 요청). 저장이 성공한 뒤에만.
    /// 제목이 없거나 이미 같으면 아무것도 안 한다. 이름이 겹치면 `제목 2.md` 가 되고,
    /// 그 뒤로는 `제목 2` 자리를 지킨다 (`FolderStore.rename` 의 `keeping`).
    /// 편집기는 건드리지 않는다 — `editorSession` 이 그대로라 커서도 키보드도 그대로다.
    private func followTitle(of text: String, at path: String) async {
        // **고친 노트만** (224) — 보기만 한 노트(다른 앱이 만든 것일 수 있다)의 이름은 손대지 않는다.
        // 잣대는 *도구 줄 제목이 겹치나*(347)와 하나 — `titleFileName`.
        guard syncsFileName, editedThisVisit, let store, let wanted = FrontMatterParser.titleFileName(of: text) else { return }
        let fileName = path.split(separator: "/").last.map(String.init) ?? path
        guard wanted != Paths.baseName(fileName) else { return }
        do {
            let moved = try await store.rename(path, to: wanted)
            guard moved != path else { return }
            // 이름이 바뀌면 고정도 따라간다 (T10) — 안 그러면 제목을 고쳤을 때 고정이 풀린다.
            pinned = await store.followPins(from: path, to: moved)
            // 색인의 줄도 따라간다 (254) — 저장마다 전체를 훑지 않으므로 옛 경로가 남지 않게.
            await index?.rename(from: path, to: moved)
            if let line = previews.removeValue(forKey: path) { previews[moved] = line }
            if draftPath == path {
                draftPath = moved
                draftStamp = await store.stamp(of: moved)
            }
            if let index = notes.firstIndex(where: { $0.relativePath == path }) {
                let old = notes[index]
                let newName = moved.split(separator: "/").last.map(String.init) ?? moved
                notes[index] = NoteSummary(relativePath: moved, title: Paths.baseName(newName),
                                           preview: old.preview, modifiedAt: old.modifiedAt,
                                           size: old.size, isDownloaded: old.isDownloaded)
            }
            if selectedNoteID == path { selectedNoteID = moved }
        } catch {
            lastError = String(localized: "제목대로 이름을 바꾸지 못했습니다: \(error.localizedDescription)")
        }
    }

    func clearError() {
        lastError = nil
        errorIsAboutNote = false
    }

    /// 지금 띠에 뜬 오류가 **이 노트를 읽다가 난 것인가** (138, 사용자 — 노트를 열면 띠가
    /// 사라져 확인할 수 없었다). 노트를 성공적으로 읽으면 *그 노트에 대한* 오류만 치운다 —
    /// **저장 실패 · 지우기 실패 같은 남의 오류는 그대로 둔다.** 그것까지 지우면
    /// **진짜 실패도 노트만 열면 사라진다.**
    private var errorIsAboutNote = false

    /// 읽기 화면의 코드 상자 글 (237). 번호가 지금 화면에 없으면 `nil` — 그새 화면이 다시 그려졌을 수 있다.
    func codeText(at index: Int) -> String? {
        codeBlocks.indices.contains(index) ? codeBlocks[index].text : nil
    }

    /// 코드 상자를 크게 본다 (237).
    func showCode(at index: Int) {
        guard codeBlocks.indices.contains(index) else { return }
        sheet = .code(index: index, block: codeBlocks[index])
    }

    /// **알려 줄 뿐인 것을 띄운다** (236). `aboutNote` 면 지금 노트에 묶인 말이라 노트를 떠나면 걷는다
    /// (*되돌리기로 무를 수 있습니다* 는 그 노트 안에서만 맞다). 몇 초 뒤에는 어느 쪽이든 저절로 걷힌다.
    func notify(_ message: String, aboutNote: Bool = false) {
        notice = message
        noticeIsAboutNote = aboutNote
        log("알림: \(message)")
        noticeTask?.cancel()
        noticeTask = Task { [weak self] in
            try? await Task.sleep(for: Self.noticeDuration)
            guard !Task.isCancelled, let self, self.notice == message else { return }
            self.notice = nil
        }
    }

    func clearNotice() {
        noticeTask?.cancel()
        notice = nil
        noticeIsAboutNote = false
    }

    /// 노트에 묶인 알림만 걷는다 — 노트를 떠날 때 · 다른 노트를 열 때.
    private func clearNoteNotice() {
        if noticeIsAboutNote { clearNotice() }
    }

    private var noticeTask: Task<Void, Never>?
    private var noticeIsAboutNote = false
    /// 읽기에 넉넉하고 오래 남지 않게 — 한 줄 반짜리 글을 두 번 읽을 시간.
    static let noticeDuration: Duration = .seconds(5)

    /// 화면이 오류를 올리는 문. `lastError` 의 setter 는 모델 안에만 있다.
    func report(_ message: String) {
        lastError = message
        errorIsAboutNote = false
        log("오류: \(message)")
    }

    /// **방금 읽은 목록으로 그 폴더의 숫자를 맞춘다** (153).
    ///
    /// 목록과 숫자가 **한 번 읽은 것**에서 같이 나오므로 둘이 갈라질 수 없다. 노트를
    /// 만들거나 지우는 길은 하나같이 `reloadNotes()` 를 부르므로, 길마다
    /// `reloadFolders()` 를 손으로 덧붙이는 것보다 **여기 한 자리**가 낫다 — 덧붙이는
    /// 쪽은 다음에 길이 하나 늘면 또 잊는다.
    ///
    /// `notes(in:)` 과 `noteCount(in:)` 이 **같은 거름망**(`Paths.countsAsNote`)을 쓰므로
    /// 여기서 넣는 값과 폴더를 다시 읽어 센 값이 어긋나지 않는다.
    private func syncCount(of folder: String, to count: Int) {
        if folder.isEmpty {
            if rootNoteCount != count { rootNoteCount = count }
            return
        }
        guard let at = folders.firstIndex(where: { $0.relativePath == folder }),
              folders[at].noteCount != count else { return }
        folders[at] = FolderSummary(relativePath: folders[at].relativePath,
                                    name: folders[at].name, noteCount: count)
    }

    /// **값이 같으면 갈아 끼우지 않는다.** 지켜보기가 이따금 부르는 길이라,
    /// 같은 목록을 다시 넣으면 화면이 까닭 없이 다시 그려진다.
    func reloadFolders() async {
        guard let store else { return }
        // 폴더와 노트 수를 **한 번 훑으며** 센다 (256) — 맨 윗줄도 아래 폴더들과 같은 셈법이다 (153).
        let scanned = await store.folders()
        let changed = scanned.folders != folders
        if changed { folders = scanned.folders }
        if scanned.rootNoteCount != rootNoteCount { rootNoteCount = scanned.rootNoteCount }
        rootStamp = await store.stamp(of: "")
        lastFolderSweep = Date()
        // 폴더가 생기고 · 바뀌고 · 지워졌을 때만 금고 목록을 다시 읽는다 (177 · 256). 15초마다 이 길로 오는데 그때마다 금고 전체를
        // 열거하고 있었다 — 파일이 생기는 다른 길(목록 다시 읽기 · 첨부 넣기)은 제각기 부른다.
        if changed { refreshVaultPaths() }
    }

    // MARK: - 공유로 받은 글 (213)

    /// **다른 앱의 공유 메뉴로 보낸 것을 `받은 글` 폴더의 새 노트로** (213). 공유 확장은 받은 것을 앱 그룹 상자에
    /// 두기만 한다(`ShareInbox`) — 사용자 폴더는 앱만 연다. 앱이 앞으로 나올 때마다 상자를 비운다.
    ///
    /// 사진은 사진 넣기와 같은 길(`ImageImport` 로 다시 읽고 줄여 `받은 글/assets/` 에)로 쓰고, 노트 글은 Core 가 짠다
    /// (`IncomingShare.note`). **노트를 만든 뒤에만** 상자의 칸을 지운다 — 중간에 실패하면 다음에 다시 한다(자료 유실 없음).
    /// 둘러보기 자료(가짜 폴더)에는 넣지 않는다 — 진짜 폴더를 고를 때까지 상자에 둔다.
    func importShared() async {
        guard let store, !isSample, !importingShared else { return }
        importingShared = true
        defer { importingShared = false }
        let inbox = ShareInbox()
        let entries = await inbox.pending()
        guard !entries.isEmpty else { return }
        var made = 0
        var failed = 0
        var appended: [String] = []
        var lost = 0
        // **받은 글 폴더는 이미 있는 이름을 쓴다** (219 · ADR-0009) — 한국어 아이폰과 영어 아이패드가 한 iCloud 를 쓸 때
        // `받은 글` 과 `Inbox` 로 갈리지 않게. 셈은 폴더 화면의 숫자(`noteCount(of:)`)를 그대로 쓴다 — 따로 세지 않는다.
        let existing = Dictionary(uniqueKeysWithValues: folders
            .filter { FolderTree.depth(of: $0.relativePath) == 1 }
            .map { ($0.relativePath, noteCount(of: $0.relativePath)) })
        let folder = IncomingShare.inboxFolder(existing: existing, preferred: String(localized: "받은 글"))
        await working(String(localized: "공유로 받은 것을 넣는 중"), total: entries.count) { meter in
        for (index, entry) in entries.enumerated() {
            meter.tick(index, of: entries.count, every: 1)
            do {
                // **고른 노트에 덧붙인다** (241). 그 노트가 없으면(지웠거나 옮겼다) 아래로 내려가 새 노트로 넣는다 — 버리지 않는다.
                if let target = entry.item.target {
                    if try await appendShared(entry, to: target, inbox: inbox) {
                        await inbox.remove(entry)
                        log("공유로 받은 것을 노트 끝에 덧붙임: \(target)")
                        appended.append(target)
                        freshShared.insert(target)
                        continue
                    }
                    log("덧붙일 노트가 없어 새 노트로: \(target)")
                    lost += 1
                }
                let images = try await importSharedImages(entry, besideNoteIn: folder, inbox: inbox)
                let note = IncomingShare.note(text: entry.item.text, url: entry.item.url,
                                              pageTitle: entry.item.pageTitle, images: images,
                                              fallback: String(localized: "받은 글 \(Self.shareClock.string(from: entry.item.created))"))
                let path = try await store.createNote(named: note.title, in: folder, text: note.markdown)
                freshShared.insert(path)
                await inbox.remove(entry)
                log("공유로 받은 글을 노트로: \(path) · 사진 \(images.count)장")
                made += 1
            } catch {
                log("공유로 받은 글을 넣지 못함: \(error.localizedDescription)")
                failed += 1
            }
        }
        }
        await reloadFolders()
        await reloadNotes()
        if failed > 0 {
            report(String(localized: "공유로 받은 글 \(failed)개를 넣지 못했습니다. 다음에 앱을 열 때 다시 넣습니다."))
        } else if lost > 0 {
            report(String(localized: "덧붙일 노트를 찾지 못해 공유로 받은 글 \(lost)개를 \(folder) 폴더에 새 노트로 넣었습니다."))
        } else if !appended.isEmpty, made == 0 {
            let names = Set(appended)
            if names.count == 1, let only = names.first {
                notify(String(localized: "공유로 받은 것 \(appended.count)개를 \(Paths.baseName(only)) 노트 끝에 덧붙였습니다."))
            } else {
                notify(String(localized: "공유로 받은 것 \(appended.count)개를 고른 노트 끝에 덧붙였습니다."))
            }
        } else if !appended.isEmpty {
            notify(String(localized: "공유로 받은 것 \(made)개는 새 노트로, \(appended.count)개는 고른 노트 끝에 넣었습니다."))
        } else if made > 0 {
            notify(String(localized: "공유로 받은 글 \(made)개를 \(folder) 폴더에 새 노트로 넣었습니다."))
        }
    }

    /// 받은 칸의 사진을 사진 넣기와 같은 길(`ImageImport` 로 다시 읽고 줄여)로 `folder` 의 노트 옆 `assets/` 에 쓴다.
    /// 노트 기준 경로를 받은 순서로 준다.
    private func importSharedImages(_ entry: ShareInbox.Entry, besideNoteIn folder: String,
                                    inbox: ShareInbox) async throws -> [String] {
        guard let store else { return [] }
        var images: [String] = []
        for name in entry.item.images {
            guard let raw = await inbox.imageData(name, in: entry),
                  let ext = ImageImport.pastedExtension(of: raw) else { continue }
            let data: Data?
            if ext == "jpg" {
                data = await Task.detached(priority: .userInitiated) { ImageImport.jpeg(from: raw) }.value
            } else {
                data = raw
            }
            guard let data else { continue }
            images.append(try await store.writeAsset(data, stem: ImageImport.stem(), ext: ext, besideNoteIn: folder))
        }
        return images
    }

    /// **받은 것을 이미 있는 노트 끝에 한 줄로** (241, 2026-10-11 사용자 — *같은 주제의 내용은 하나의 노트에 계속 제목과 링크만 누적*).
    /// 줄 모양 · 잇는 규칙은 Core (`IncomingShare.entry` · `appending` — 정답표). 그 노트가 없으면 false — 부른 쪽이 새 노트로 넣는다.
    ///
    /// **열린 노트면** 먼저 쓰던 글을 저장하고, **파일에서 다시 읽어** 덧붙인 뒤 편집기를 그 글로 다시 연다 (`editorSession`).
    /// 편집기의 글과 파일이 갈리면 다음 자동 저장이 덧붙인 줄을 지운다 — 그래서 편집기 밖에서 고친 글은 언제나 다시 연다.
    /// 쓰기는 읽은 글을 `expecting` 으로 건다 — 그 사이 다른 기기가 고쳤으면 덮지 않고 실패한다 (상자에 남아 다음에 다시).
    /// 덧붙이는 사이 사용자가 쳤으면 편집기를 다시 열지 않는다 — 다음 저장이 파일이 바뀐 것을 보고 충돌 사본을 만든다 (유실 없음).
    private func appendShared(_ entry: ShareInbox.Entry, to target: String, inbox: ShareInbox) async throws -> Bool {
        guard let store, Paths.isNoteFile(target), await store.stamp(of: target) != nil else { return false }
        if target == draftPath { await save() }
        let before = try await store.readText(at: target)
        let images = try await importSharedImages(entry, besideNoteIn: Paths.directory(of: target), inbox: inbox)
        guard let line = IncomingShare.entry(text: entry.item.text, url: entry.item.url,
                                             pageTitle: entry.item.pageTitle, images: images) else { return true }
        let after = IncomingShare.appending(line, to: before)
        try await store.writeText(after, to: target, expecting: before)
        if target == draftPath, !isDirty, !isWriting {
            noteText = after
            draft = after
            draftStamp = await store.stamp(of: target)
            editorSession = UUID()
            await renderReading(path: target, text: after)
        }
        return true
    }

    /// 241 — **공유 창이 고를 수 있게 고정한 노트를 적어 둔다** (앱 그룹 · 경로와 이름뿐). 고정이 바뀔 때마다.
    /// 둘러보기 자료(가짜 폴더)의 것은 적지 않는다 — 그 노트에 덧붙일 수 없다.
    ///
    /// **244 — 고정한 노트 아래 최근 고친 노트** (2026-10-13 사용자 — 241 의 ⓐ 최근 덧붙인 · ⓑ 최근 연 노트 *모두*).
    /// 덧붙이면 파일이 고쳐지므로 ⓐ 는 *최근 고친* 에 다 들어 있고 ⓑ 도 대부분 들어 있다. 고친 시각은 **색인이 받는 폴더 전체 목록**에서
    /// 읽는다(`scheduleIndexRefresh` → `noteRecentTargets`) — 따로 적어 두는 기록이 없어 이름 바꾸기 · 옮기기 · 휴지통을 저절로 따라간다
    /// (*연* 기록을 따로 두면 고정이 지나는 다섯 자리를 모두 따라가야 한다 — CLAUDE §1). 고정과 겹치는 것은 한 번만.
    private func publishShareTargets() {
        // 고정한 노트도 목록과 같은 차례(최근 고친 순)로 (249). 고친 시각을 모르는 것(폴더 전체 목록에 아직 없음)은 뒤에 고정한 차례로.
        let order = Dictionary(recentOrder.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        let pinnedNotes = pinned.filter { Paths.isNoteFile($0) }.enumerated()
            .sorted { (order[$0.element] ?? Int.max, $0.offset) < (order[$1.element] ?? Int.max, $1.offset) }
            .map(\.element)
        let recents = recentNotes.map(\.relativePath).filter { !pinnedNotes.contains($0) }.prefix(Self.recentTargetCount)
        var targets: [ShareInbox.Target] = []
        if !isSample {
            targets = pinnedNotes.map { ShareInbox.Target(path: $0, name: Paths.baseName($0)) }
            targets += recents.map { ShareInbox.Target(path: $0, name: Paths.baseName($0), recent: true) }
        }
        // 색인이 돌 때마다 부르므로 같으면 안 쓴다.
        guard targets != publishedShareTargets else { return }
        publishedShareTargets = targets
        Task { await ShareInbox().writeTargets(targets) }
    }

    /// 244 — 공유 창에 보일 최근 고친 노트 수.
    static let recentTargetCount = 5
    /// 261 — 폴더 화면의 빈 찾기 칸 아래에 보일 최근 고친 노트 수 (2026-10-22 사용자 — *고친 순 10개*).
    static let recentListCount = 10
    /// **고친 시각 순 노트** (앞 몇 개만) — 공유 창(244)과 폴더 화면의 찾기 칸(261)이 **같은 이것**을 쓴다 (CLAUDE §1).
    /// 공유 창이 고정과 겹치는 것을 빼고도 다섯이 남게, 폴더 화면이 열 개를 보이게 넉넉히 둔다.
    @Published private(set) var recentNotes: [NoteSummary] = []
    /// 폴더 전체의 고정한 노트를 최근 고친 순으로 (249) — 공유 창의 고정한 노트 묶음도 목록과 같은 차례로.
    private var recentOrder: [String] = []
    private var publishedShareTargets: [ShareInbox.Target]?

    /// 폴더 전체 목록(고친 시각 순 — `FolderStore.allNotes`)에서 최근 고친 노트를 받아 둔다 (244).
    private func noteRecentTargets(_ all: [NoteSummary]) {
        let sorted = all.sorted { $0.modifiedAt > $1.modifiedAt }
            .filter { Paths.isNoteFile($0.relativePath) }
        let recents = Array(sorted.prefix(max(Self.recentListCount, Self.recentTargetCount + pinned.count)))
            .map(\.forComparing)
        let pinnedSet = Set(pinned)
        let pinnedOrder = sorted.map(\.relativePath).filter { pinnedSet.contains($0) }
        guard recents != recentNotes || pinnedOrder != recentOrder else { return }
        if recents != recentNotes { recentNotes = recents }
        recentOrder = pinnedOrder
        publishShareTargets()
    }

    private var importingShared = false

    // MARK: - 평가 부탁 (2026-10-11 사용자 — 무료 앱 상위 · 브레인스토밍 1번)

    /// 바뀌면 화면이 애플의 평가 창을 부른다 (`RootView`). 띄울지는 애플이 정한다 — 1년에 세 번까지.
    @Published private(set) var reviewRequest: UUID?
    private let reviewLedger = ReviewLedger()

    /// **노트를 고치고 떠나는 순간에만** — 쓰는 도중 · 처음 며칠 · 같은 판에서 두 번은 묻지 않는다 (Core `ReviewPrompt`).
    /// 둘러보기 자료에서는 묻지 않는다.
    private func askForReviewIfDue() {
        guard editedThisVisit, !isSample else { return }
        let version = Bundle.appVersion
        guard reviewLedger.isDue(version: version) else { return }
        reviewLedger.markAsked(version: version)
        log("평가 부탁 창을 부름 (\(version))")
        reviewRequest = UUID()
    }

    /// 받은 글의 이름이 될 때 — 제목이 하나도 없을 때만 쓴다 (`받은 글 2026-10-04 07-30` · 영어 `Shared 2026-10-04 07-30`).
    private static let shareClock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH-mm"
        return formatter
    }()

    /// `switchingFolder` — 폴더를 **고르기만** 했다 (270). 파일은 그대로라 금고 전체 색인 · 금고 열거를 다시 돌릴 까닭이 없다.
    /// 예전에는 폴더를 바꿀 때마다 둘 다 돌아(노트 1만 개면 1.5~3.5초) 그동안 노트 열기 · 저장이 줄을 섰다. 다른 기기에서 다른 폴더의
    /// 노트를 고친 것은 이 길이 데려왔으므로, **1분이 지났으면** 그때는 돈다 (지켜보기는 보고 있는 폴더만 본다).
    func reloadNotes(switchingFolder: Bool = false) async {
        guard let store else { return }
        isLoading = true
        // **목록에 걸린 시간을 앱이 잰다** (S1 — 300개를 3초 안에). 사람이 초시계를
        // 들 수는 없다. 오래 걸렸을 때만 적는다 — 평소에 최근 일을 어지럽히지 않는다.
        let started = Date()
        folderStamp = await store.stamp(of: selectedFolder)
        let loaded = await store.notes(in: selectedFolder)
        listSeconds = Date().timeIntervalSince(started)
        if loaded.count >= 100 || listSeconds > 0.5 {
            let where_ = selectedFolder.isEmpty ? "최상위" : selectedFolder
            log("목록 \(loaded.count)개 — \(String(format: "%.2f", listSeconds))초 · \(where_)")
        }
        notes = Self.withPreviews(loaded, from: previews)
        // 다 받아진 것은 `받는 중` 에서 뺀다 (156).
        let arrived = Set(loaded.filter(\.isDownloaded).map(\.relativePath))
        if !arrived.isDisjoint(with: downloading) { downloading.subtract(arrived) }
        syncCount(of: selectedFolder, to: loaded.count)
        if !switchingFolder || Date().timeIntervalSince(lastFullRefresh) > Self.switchRefreshInterval {
            lastFullRefresh = Date()
            scheduleIndexRefresh()
            refreshVaultPaths()   // 노트가 생기고 · 이름이 바뀌고 · 옮겨졌을 수 있다 (177)
        }
        // 링크를 따라온 노트는 목록에 없는 것이 맞다 — 지우지 않는다 (T7).
        // **쓰는 중에는 고른 노트를 내리지 않는다** (228) — 이름을 바꾸는 중이면 옛 이름이 잠깐 목록에 없다. 쓰기가 끝나면 쓰기가 새 이름으로 고른다.
        if let current = selectedNoteID, current != linkedNote?.relativePath, !isWriting,
           !loaded.contains(where: { $0.id == current }) {
            selectedNoteID = nil
        }
        if selectedNoteID == nil, autoSelectsFirstNote {
            autoPicking = true
            selectedNoteID = loaded.first?.id
            autoPicking = false
        }
        isLoading = false
        await loadSelectedText()
    }

    // MARK: - 아직 안 내려온 노트 (274)

    /// **진단의 *모두 받기*** (274, 2026-10-24 규모 점검). 안 받은 노트가 500개를 넘으면 색인이 받기를 시키지 않는다(245 — 데이터 · 배터리,
    /// 2026-10-13 사용자 결정). 새 기기 · 저장 공간 정리 뒤에는 모든 노트가 제목으로만 찾혔다 — 사람이 고를 수 있게 단추를 둔다.
    /// 받기를 시킨 뒤 **다 올 때까지 아래 띠에 몇 개 중 몇 개**를 보여 준다. 1분 동안 하나도 안 오면 멈춘다 (iCloud 가 늦으면 다음에 이어진다).
    func downloadAll() async {
        guard let store else { return }
        let pending = await store.allNotes().filter { !$0.isDownloaded }.map(\.relativePath)
        guard !pending.isEmpty else { return }
        let total = pending.count
        log("모두 받기: \(total)개")
        let left = await working(String(localized: "아직 받지 않은 노트를 받는 중"), total: total) { meter in
            _ = await store.requestDownloads(pending)
            var remaining = total
            var lastProgress = Date()
            while remaining > 0, !Task.isCancelled, Date().timeIntervalSince(lastProgress) < 60 {
                try? await Task.sleep(for: .seconds(3))
                let now = await store.allNotes().filter { !$0.isDownloaded }.count
                if now < remaining { lastProgress = Date() }
                remaining = now
                meter(max(0, total - remaining), of: total)
            }
            return remaining
        }
        log(left == 0 ? "모두 받기 끝" : "모두 받기 — \(left)개는 아직 안 옴 (iCloud 가 이어서 받는다)")
        scheduleIndexRefresh()
        if left > 0 {
            report(String(localized: "\(left)개는 아직 받는 중입니다. iCloud 가 이어서 받습니다."))
        }
    }

    /// **시험 도구 — 규모 시험 노트를 이 기기에서 내린다** (274 실기기 확인). iCloud 에만 남긴다 — *모두 받기* · 제목만 찾기를 재현하려고.
    func evictScaleTest() async {
        guard let store else { return }
        let result = await working(String(localized: "규모 시험 노트를 기기에서 내리는 중")) { meter in
            await store.evictNotes(in: Self.scaleFolder, meter: meter)
        }
        log("규모 시험 기기에서 내림: \(result.evicted)개 · 못 내림 \(result.failed)개")
        scheduleIndexRefresh()
        if result.failed > 0 {
            report(String(localized: "\(result.evicted)개를 내렸습니다. \(result.failed)개는 아직 iCloud 에 다 올라가지 않아 못 내렸습니다 — 조금 뒤 다시 누르세요."))
        } else {
            report(String(localized: "\(result.evicted)개를 이 기기에서 내렸습니다. iCloud 에는 그대로 있습니다."))
        }
    }

    /// 폴더를 고르기만 할 때 전체 색인 · 금고 열거를 다시 돌리는 간격 (270).
    private static let switchRefreshInterval: TimeInterval = 60
    /// 마지막으로 전체 색인 · 금고 열거를 부른 때.
    private var lastFullRefresh = Date.distantPast

    func loadSelectedText() async {
        // 노트를 떠난다 — 제목 줄에 커서가 있었어도 여기서 확정한다 (89). **같은 노트를 다시 읽을 때는 아니다** (216) —
        // 목록 다시 읽기가 이 길로 오는데, 제목 줄에서 치는 중에 이것이 내려가면 다음 자동 저장이 치다 만 제목으로 이름을 바꿨다.
        if selectedNote?.relativePath != draftPath { cursorOnTitleLine = false }
        // (금고 목록은 여기서 읽지 않는다 — 256. 목록 다시 읽기 · 폴더 바뀜 · 첨부 넣기가 읽는다. 노트를 고를 때마다 금고를 훑고 있었다.)
        // **읽기 전에 쓴다.** 노트를 바꾸는 길목이 여기다 — 남은 글을 먼저 파일에
        // 넣지 않으면 그대로 사라진다.
        await save()

        guard let store, let note = selectedNote else {
            // **쓰지 못한 글이 있으면 닫지 않는다** (350). 위 저장이 실패했으면(받는 중 · 디스크 문제) 예전에는 여기서 그 글을 버렸다.
            // 노트를 붙든 채 두면 다음 자동 저장 · 앱이 뒤로 갈 때 다시 쓴다.
            if isDirty, let path = draftPath {
                log("쓰지 못한 글이 있어 노트를 닫지 않음: \(path)")
                return
            }
            askForReviewIfDue()   // 고친 노트를 떠나 목록으로 — 평가를 부탁해도 되는 순간
            clearNote()
            return
        }
        // **이미 들고 있는 그 파일이고 디스크도 그대로면 다시 읽지 않는다.** 제목을 따라
        // 이름만 바뀐 뒤(54) · 충돌 사본으로 옮겨 간 뒤 · 같은 노트를 다시 고른 뒤가 여기다.
        // 다시 읽으면 편집기가 글을 갈아 끼우며 커서를 잃는다. 디스크가 바뀌었으면
        // (다른 기기) 읽는다 — 당겨서 새로 고침이 그 길이다.
        if note.relativePath == draftPath, let stamp = draftStamp,
           await store.stamp(of: note.relativePath) == stamp {
            await redrawEmptiedPage()
            return
        }
        // **쓰는 중인 그 노트는 다시 읽지 않는다** (216). 위의 저장은 다른 저장이 도는 중이면 그냥 물러나고(`isWriting`), 그때
        // 디스크 도장은 이미 새것인데 `draftStamp` 는 아직 옛것이라 *디스크가 바뀌었다* 로 읽혔다. 다시 읽으면 그 사이 친 글자를
        // 모델이 잊고(`isDirty = false`) 편집기는 글을 통째로 갈아 끼워 **커서가 글 끝으로** 갔다. 다른 기기의 변화는 저장이 견주고
        // (충돌 사본), 손을 멈추면 3초 지켜보기가 가져온다.
        if note.relativePath == draftPath, isDirty || isWriting {
            log("쓰는 중이라 열린 노트를 다시 읽지 않음: \(note.relativePath)")
            await redrawEmptiedPage()
            return
        }
        // **커서가 튀면 여기를 의심한다.** 열려 있는 노트를 다시 읽으면 편집기가 글을
        // 통째로 갈아 끼우고, 그때 커서는 글 끝으로 가며 화면이 그리로 끌려간다.
        // 제자리 걸음이면 위에서 이미 물러났으므로, 여기까지 왔다는 것은 디스크가 정말
        // 달라졌다는 뜻이다 — 최근 일에 남겨 둬야 다음에 원인을 짚을 수 있다 (빌드 31 · 2번).
        if note.relativePath == draftPath {
            log("열려 있는 노트를 다시 읽음 — 편집기가 글을 갈아 끼운다: \(note.relativePath)")
        }
        let textBefore = noteText
        let opening = Date()
        do {
            let text = try await store.readText(at: note.relativePath)
            let readSeconds = Date().timeIntervalSince(opening)
            // **이 파일이 UTF-8 이었나.** 아니면 예전 인코딩으로 읽어 낸 것이고,
            // 여는 것만으로 고쳐 쓰면 남의 파일을 바꾸는 셈이다 (62를 건너뛴다).
            let encoding = await store.encoding(of: note.relativePath)
            // **읽는 사이에 글이 바뀌었으면 물러난다** (216). 기다리는 동안 사용자가 쳤거나 저장이 끝났다 — 지금 읽은 글이
            // 더 옛것일 수 있다. 옛 글을 넣으면 편집기가 그것으로 갈아 끼운다.
            if note.relativePath == draftPath, isDirty || isWriting || noteText != textBefore {
                log("다시 읽는 사이에 글이 바뀌어 물러남: \(note.relativePath)")
                return
            }
            // **도장도 넣기 전에 잰다** (350). 예전에는 `draftPath` 를 새 노트로 바꾼 **뒤에** 도장을 기다렸다 — 그 사이 편집기는 아직
            // 앞 노트를 보여 주고 있어(정체성이 아래에서 바뀐다), 친 글자가 새 노트 자리의 `draft` 로 들어갈 틈이 있었다.
            let stamp = await store.stamp(of: note.relativePath)
            // **350 — 기다리는 사이에 세상이 바뀌었나.** 저장 → 읽기 → 도장을 기다리는 1~2초 동안 편집기는 앞 노트 그대로다.
            // ① 그 사이 다른 노트를 골랐으면(이 읽기는 취소됐다) 넣지 않는다 — 늦게 온 옛 노트가 새 노트를 덮을 수 있었다.
            guard !Task.isCancelled, selectedNote?.relativePath == note.relativePath else {
                log("여는 사이 다른 노트를 골라 이번 열기를 버림: \(note.relativePath)")
                return
            }
            // ② 그 사이 **앞 노트에 친 글자**가 있으면 먼저 쓴다. 예전에는 아래의 `draft = text` · `isDirty = false` 가 그 글자를 덮어
            // 파일에 가지 않았다 (아이패드 외장 자판 ⌘↓ 뒤 바로 칠 때). 그래도 못 썼으면 **앞 노트에 머문다** — 글자를 버리지 않는다.
            if note.relativePath != draftPath, draftPath != nil, isDirty || isWriting {
                log("여는 사이 앞 노트에 친 글자를 먼저 저장: \(draftPath ?? "")")
                await save()
                guard !Task.isCancelled, selectedNote?.relativePath == note.relativePath else {
                    log("여는 사이 다른 노트를 골라 이번 열기를 버림: \(note.relativePath)")
                    return
                }
                if isDirty, let staying = draftPath, staying != note.relativePath {
                    log("앞 노트를 아직 저장하지 못해 그 노트에 머묾: \(staying)")
                    selectedNoteID = staying
                    return
                }
            }
            let isUTF8 = encoding == .utf8
            if let encoding, !isUTF8 {
                log("UTF-8 이 아닌 파일을 \(FolderStore.encodingName(encoding)) 로 읽음: \(note.relativePath)")
            }
            // **이미 깨진 글자가 든 파일.** 앱이 그렇게 만든 것이 아니라 파일에 그렇게
            // 저장돼 있다 — 고쳐 쓰지 않고 알리기만 한다 (빌드 19 · 14번).
            let broken = text.contains("\u{FFFD}")
            if broken {
                log("이미 깨진 글자가 든 파일: \(note.relativePath)")
                lastError = String(localized: "이 노트에는 이미 깨진 글자가 있습니다. 파일이 그렇게 저장돼 있어 앱이 되살릴 수 없습니다.")
                errorIsAboutNote = true
            }
            // **앱은 본문을 고치지 않는다** (T6, 2026-09-16 사용자 결정). 예전에는 여기서
            // 62(파일명이 이긴다)가 돌아 밖에서 온 파일의 `# 제목` 을 `## ` 로 내리고 파일명을
            // 위에 얹었다. 자료 사고가 전부 거기서 나왔다 (빌드 20 · 1, 30 · 5, 32 · 103).
            // 이제 맞추는 길은 **한 방향뿐이다 — 첫 줄이 파일명을 끌고 간다** (`followTitle`).
            // 밖에서 온 파일은 이름이 달라도 **그대로 둔다.** 목록에는 첫 줄이 보인다.
            let isNewlyOpened = note.relativePath != draftPath
            noteText = text
            draft = text
            draftPath = note.relativePath
            draftStamp = stamp
            isDirty = false
            // **다른 노트로 갈 때만 정체성을 바꾼다** (103). 정체성이 바뀌면 편집기는
            // 글을 **묻지 않고** 갈아 끼운다 — 한글을 조합하는 중이었다면 그 자리에서
            // 쪼개진다 (`팀 이` 와 `ㅅ` 이 따로 남았다). 같은 노트를 다시 읽는 것은
            // 편집기의 `load` 가 판정한다: 사용자가 손댔으면 그쪽이 최신이라 안 덮는다.
            if isNewlyOpened {
                askForReviewIfDue()   // 고친 노트를 떠나 다른 노트로 (아이패드)
                editorSession = UUID()
                editedThisVisit = false
                clearNoteNotice()   // 앞 노트의 *되돌리기로 무를 수 있습니다* 는 여기서 맞지 않다 (236)
            }
            // **노트를 열 때 읽기 모드로** (124). 부른 쪽이 모드를 이미 정했으면(새 노트 ·
            // `왔던 노트` · 시험 파일) 그쪽을 따른다. **편집 모드로 되돌리지는 않는다** —
            // 스위치는 켜는 쪽으로만 움직인다.
            if isNewlyOpened {
                if modeAlreadyChosen { modeAlreadyChosen = false }
                else if opensInReadingMode { isReading = true }
            }
            noteIsDownloading = false
            // **이 노트에 대한 오류만 치운다** (138). 예전에는 어떤 오류든 지웠다.
            if !broken, isUTF8, errorIsAboutNote {
                lastError = nil
                errorIsAboutNote = false
            }
            // **읽기 화면이 보일 때만 그린다** (253 · 229 와 같은 까닭). 쓰기 모드로 열면서도 노트 전체를 HTML 로 바꾸고 역링크까지
            // 세고 있었다. 이제 낡았다고만 표시한다 — 읽기로 넘길 때 그린다 (`finishToggle` · `isReading`).
            openTiming = OpenTiming(path: note.relativePath, read: readSeconds, renderedNow: isReading)
            if isReading {
                await renderReading(path: note.relativePath, text: text)
            } else {
                pageHTML = ""
                pageIsStale = true
            }
            openTiming.total = Date().timeIntervalSince(opening)
            if text.utf8.count >= 100_000 || openTiming.total > 0.5 {
                log("열기 \(note.relativePath) — \(String(format: "%.2f", openTiming.total))초 (읽기 \(String(format: "%.2f", readSeconds)))")
            }
        } catch ReadError.notDownloaded {
            // 아직 내려받는 중이다. **아무것도 쓰지 않는다** — 다 오면 지켜보기가 다시 부른다 (86).
            // 띠 대신 **내용 자리에 도는 표시**를 띄운다 — 띠는 잠깐 떴다 사라져 못 보고 지나친다.
            clearNote()
            noteIsDownloading = true
            // **받으라고 시킨 것을 적어 둔다** (156). `readText` 가 이 자리에서
            // `startDownloadingUbiquitousItem` 을 불렀으므로, 이제는 정말 받는 중이다.
            downloading.insert(note.relativePath)
            log("아직 내려받는 중: \(note.relativePath)")
        } catch CocoaError.fileReadInapplicableStringEncoding {
            clearNote()
            log("글자 인코딩을 못 알아본 파일: \(note.relativePath)")
            lastError = String(localized: "이 파일의 글자 인코딩을 알아보지 못했습니다. UTF-8 로 저장한 뒤 다시 열어 주세요.")
        } catch {
            clearNote()
            lastError = error.localizedDescription
        }
    }

    /// 읽기 모드에 넘길 HTML 을 다시 만든다.
    ///
    /// **이 글의 언어** (222) — 읽기 화면 `<html lang>` 에 넣는다. 보이스오버가 이것으로 목소리를 고른다.
    /// 앞부분(2천 자)만 본다 — 언어를 가리기에 충분하고 긴 노트에서 느려지지 않는다. 모르면 앱의 언어.
    static func language(of text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(2000)))
        if let found = recognizer.dominantLanguage, found != .undetermined { return found.rawValue }
        return AppLanguage.isEnglish ? "en" : "ko"
    }

    /// 두 단계다 (`MarkdownHTML.referencedPaths` 주석 참고): 파일이 있는지 아는
    /// 것은 actor 뿐인데 렌더는 순수 함수라 기다릴 수 없다.
    /// 마지막으로 그린 읽기 화면의 본문 (353) — 역링크만 바뀌면 이것을 다시 감싼다.
    private var lastRendered: (path: String, text: String, body: String, lang: String)?

    /// 본문 + 역링크 → 읽기 화면 한 장. 그리는 길과 역링크만 바꾸는 길이 **같은 감싸기**를 쓴다.
    private static func readingPage(body: String, pointing: [String], lang: String) -> String {
        MarkdownHTML.page(bodyHTML: body + MarkdownHTML.backlinksHTML(pointing, title: String(localized: "이 노트를 가리키는 노트")),
                          css: Palette.cssTokens(), lang: lang)
    }

    private func renderReading(path: String, text: String) async {
        guard let store else { return }
        pageIsStale = false
        let started = Date()
        defer { if openTiming.path == path { openTiming.render = Date().timeIntervalSince(started) } }
        let referenced = MarkdownHTML.referencedPaths(markdown: text, notePath: path)
        let existing = await store.existingPaths(among: referenced)
        // **기다린 사이 다른 노트로 갔으면 버린다** (264 덤) — 앞 노트의 페이지가 늦게 와서 지금 노트의 읽기 화면을 덮을 수 있었다.
        guard draftPath == nil || draftPath == path else { return }
        let rendered = MarkdownHTML.render(markdown: text, notePath: path, existing: existing,
                                           tooDeepNotice: String(localized: "겹침이 너무 깊은 글이라 글자 그대로 보여 줍니다."),
                                           codeLabels: CodeBoxLabels(code: String(localized: "코드"),
                                                                     copy: String(localized: "복사"),
                                                                     expand: String(localized: "크게 보기")),
                                           commentLabels: CommentLabels(one: String(localized: "주석"),
                                                                        lines: String(localized: "주석 · {n}줄")))
        codeBlocks = rendered.codeBlocks

        let pointing = backlinksOwner == path ? backlinks : []
        readingTitleLine = FrontMatterParser.repeatedTitleLine(of: text, fileName: path)     // 347 — 페이지와 같은 글 · 도구 줄에 찍힌 이름으로
        let lang = Self.language(of: text)
        lastRendered = (path, text, rendered.bodyHTML, lang)   // 353
        pageHTML = Self.readingPage(body: rendered.bodyHTML, pointing: pointing, lang: lang)
        attachmentCount = existing.count
        missingAttachments = rendered.missingAttachments
        if backlinksCounted != path { refreshBacklinks(for: path) }
    }

    /// 이 노트를 가리키는 노트를 **뒤에서** 센다 (212). 다 세면 읽기 화면을 한 번 더 그린다 — 같은 노트라
    /// 보던 높이는 지킨다 (`NoteWebView.pageID`). 그사이 다른 노트로 갔으면 버린다.
    private func refreshBacklinks(for path: String) {
        backlinksTask?.cancel()
        backlinksCounted = path
        guard let index else { return }
        backlinksTask = Task { [weak self] in
            // **색인에서** (253) — 예전에는 폴더의 모든 노트 본문을 읽었다 (노트를 열 때마다 · 파일 담당이 그동안 묶였다).
            let started = Date()
            let found = await index.backlinks(to: path)
            self?.openTiming.backlinks = Date().timeIntervalSince(started)
            guard let self, !Task.isCancelled, self.backlinksCounted == path, self.draftPath == path else { return }
            // 이미 그린 것과 같으면 다시 그리지 않는다 — 웹뷰가 한 번 깜빡인다.
            if self.backlinksOwner == path, found == self.backlinks { return }
            let drawn = self.backlinksOwner == path ? self.backlinks : []
            self.backlinks = found
            self.backlinksOwner = path
            if found != drawn {
                let text = self.isDirty ? self.draft : self.noteText
                // **353 — 본문은 다시 그리지 않는다.** 같은 노트 · 같은 글이면 붙들어 둔 본문에 역링크만 새로 붙여 감싼다.
                // 예전에는 역링크가 있는 노트를 열 때마다 본문을 처음부터 두 번 그렸다(주 스레드 · 파싱 두 번씩).
                if let last = self.lastRendered, last.path == path, last.text == text, !self.pageIsStale {
                    self.pageHTML = Self.readingPage(body: last.body, pointing: found, lang: last.lang)
                } else {
                    await self.renderReading(path: path, text: text)
                }
            }
        }
    }

    /// 폴더 안의 다른 노트를 뷰어에서 탭했을 때.
    ///
    /// **목록에 없다고 없는 파일은 아니다** — 목록이 늦었을 수 있다. 그래서 폴더를 다시 읽고
    /// 고른다. 정말 없으면 그렇다고 말한다 (빌드 20 · 10 · 11번 — 링크로 열 때만 어긋났다).
    /// **링크를 따라 다른 노트로 간다** (T7, 사용자 요청 — 메모 앱의 메모 간 링크처럼).
    ///
    /// **보고 있는 폴더를 건드리지 않는다.** 예전에는 그 파일의 폴더로 목록을 통째로 옮겨,
    /// `assets/` 안의 `.md` 로 가면 목록이 `assets` 로 끌려갔다 (빌드 24 · 17번). 지금은
    /// 상세 칸에만 띄우고, 왔던 자리를 **자취**에 쌓아 되돌아갈 수 있게 한다.
    /// 도착하면 **편집 모드**다 — 돌아올 때는 떠날 때의 모드를 되살린다.
    ///
    /// **자취는 노트 안의 링크를 따라갈 때만 쌓는다** (267, 2026-10-23 사용자 — *검색 창에서 노트를 선택해서 들어가면 이전으로 가는 버튼이
    /// 두개가 있는 것이 이상해 … 노트 내용에 있는 다른 노트로 갈때만 나오는 것이 맞아*). 찾기 결과 · 최근 고친 노트로 연 것은 링크를 따라온 것이
    /// 아니다 — 자취를 비우고 연다. 뒤로는 화면의 뒤로 단추 하나뿐이다.
    func open(relativePath: String, followingLink: Bool = false) async {
        guard let commit = await prepareOpen(relativePath: relativePath, followingLink: followingLink) else { return }
        commit()
    }

    /// **노트를 열 준비만 한다** (263 · 264) — 있는지 · 쓰던 글 저장 · 목록에 없으면 요약까지 **기다리는 일을 먼저** 다 끝내고,
    /// 고르기는 돌려준 것을 부를 때 **한 번에** 한다. 아이폰 폴더 화면은 노트 목록 칸을 세우는 것과 이것을 같은 순간에 불러
    /// 화면을 **한 번만** 넘긴다 — 예전에는 칸을 세우고 0.45초 기다린 뒤 열어 두 번 넘어갔고, 그 사이 본문 칸이 옛 모습에 멈췄다 (264).
    /// 노트를 열 수 없으면(없음 · 이미 연 노트) `nil`.
    func prepareOpen(relativePath: String, followingLink: Bool = false) async -> (@MainActor @Sendable () -> Void)? {
        guard let store else { return nil }
        guard await store.existingPaths(among: [relativePath]).contains(relativePath) else {
            log("링크가 가리키는 노트가 없음: \(relativePath)")
            lastError = String(localized: "링크가 가리키는 노트가 폴더에 없습니다: \(relativePath)")
            return nil
        }
        guard relativePath != selectedNoteID else { return nil }
        await save()
        // 목록에 없으면 파일에서 요약을 만든다 — 기다리는 일이라 여기서 (고르는 순간에는 기다리지 않는다).
        let summary = notes.contains(where: { $0.relativePath == relativePath }) ? nil : await store.summary(of: relativePath)
        return { [weak self] in
            guard let self else { return }
            // 링크를 따라갈 때만 왔던 자리를 쌓는다 (267). 찾기로 연 것은 새 출발이다 — 앞의 자취도 지운다.
            var trail: [LinkStep] = []
            if followingLink {
                trail = self.linkTrail
                trail.append(LinkStep(folder: self.selectedFolder, notePath: self.selectedNoteID,
                                      linked: self.linkedNote != nil, wasReading: self.isReading))
            }
            // 목록에 있으면 그 줄을 쓰고(선택 표시가 산다), 없으면 요약으로.
            if let match = self.notes.first(where: { $0.relativePath == relativePath }) {
                self.linkedNote = nil
                self.selectedNoteID = match.id
            } else {
                self.linkedNote = summary
                self.selectedNoteID = relativePath
            }
            self.linkTrail = trail   // `selectedNoteID` 의 `didSet` 이 접은 것을 되돌린다.
            // **모드는 여기서 끝낸다** (264). 예전에는 쓰기로 내렸다가(`false`) 곧이어 읽기 내용을 여는 쪽이 *노트를 열 때 읽기 모드로* 를
            // 보고 다시 올렸다 — 화면이 넘어가는 도중에 뒤집혀 본문 칸이 편집기에 멈췄다(단추는 읽기). 처음부터 설정대로 연다 —
            // 여는 쪽은 켜는 쪽으로만 움직이므로 같은 값이 한 번 더 들어갈 뿐이다.
            // 앞 노트의 읽기 페이지를 비운다 — 읽기로 열 때 새 페이지가 그려지기 전까지 **앞 노트가 비치지 않게.** 미뤄 둔 페이지 표시도
            // 끈다 — 켜 둔 채 읽기로 올리면 `isReading` 의 `didSet` 이 **앞 노트**를 다시 그린다. 새 노트는 여는 쪽(`loadSelectedText`)이 그린다.
            self.pageIsStale = false
            self.pageHTML = ""
            self.isReading = self.opensInReadingMode
            self.log(followingLink ? "링크를 따라 감: \(relativePath)" : "찾기로 엶: \(relativePath)")
        }
    }

    /// **왔던 노트로 되돌아간다** (T7). 폴더 · 노트 · 모드를 떠날 때대로 되살린다.
    func goBackAlongLink() async {
        guard let step = linkTrail.popLast() else { return }
        await save()
        let trail = linkTrail
        if step.folder != selectedFolder {
            selectedFolder = step.folder
            await reloadFolders()
            await reloadNotes()
        }
        if step.linked, let path = step.notePath, let store {
            linkedNote = await store.summary(of: path)
        } else {
            linkedNote = nil
        }
        modeAlreadyChosen = true    // 떠날 때의 모드를 되살린다 — 스위치가 덮지 않는다 (124)
        selectedNoteID = step.notePath
        linkTrail = trail       // `selectedNoteID` 의 `didSet` 이 접은 것을 되돌린다.
        isReading = step.wasReading
        // 이미 들고 있는 노트로 돌아왔으면 새로 여는 일이 없다 — 위 표시가 남아 **다음 노트**가 설정(124)을 건너뛰지 않게 푼다 (369).
        if step.notePath == draftPath { modeAlreadyChosen = false }
        await redrawEmptiedPage()
    }

    /// **비워 둔 읽기 페이지를 다시 채운다** (369). 다른 노트를 열 때 `prepareOpen` 이 페이지를 먼저 비우는데, 그 노트가 열리기 전에
    /// 되돌아오면 모델은 아직 앞 노트를 들고 있다 — `loadSelectedText` 는 *이미 든 노트* 라 물러나고(고른 것이 제자리면 불리지도 않고)
    /// 읽기 화면이 빈 채로 남았다. 든 노트가 고른 노트일 때만 그린다. 쓰기 화면이면 낡았다고만 적어 읽기로 넘길 때 그린다.
    private func redrawEmptiedPage() async {
        guard pageHTML.isEmpty, let path = draftPath, path == selectedNoteID else { return }
        guard isReading else {
            pageIsStale = true
            return
        }
        log("비워 둔 읽기 페이지를 다시 그림: \(path)")
        await renderReading(path: path, text: isDirty ? draft : noteText)
    }

    /// CI — 링크로 다른 노트에 갔다가 **열리기 전에** 되돌아온다 (`-linkReturn` · 369).
    func rehearseLinkReturn() async {
        for _ in 0..<100 where pageHTML.isEmpty { try? await Task.sleep(for: .milliseconds(100)) }
        guard let here = draftPath, let other = notes.first(where: { $0.relativePath != here }),
              let commit = await prepareOpen(relativePath: other.relativePath, followingLink: true) else { return }
        commit()
        await goBackAlongLink()
    }

    private func clearNote() {
        clearNoteNotice()   // 236
        codeBlocks = []     // 237
        noteIsDownloading = false
        cursorImage = nil
        noteText = ""
        draft = ""
        draftPath = nil
        draftStamp = nil
        editorSession = UUID()
        isDirty = false
        editedThisVisit = false
        pageHTML = ""
        attachmentCount = 0
        missingAttachments = []
    }
}
