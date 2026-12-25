import SwiftUI
import UIKit
import Combine
import PhotosUI
import StoreKit
import Core

/// 아이패드는 3단, 아이폰은 같은 뷰가 스택으로 접힌다 (ADR-0006).
struct RootView: View {
    @EnvironmentObject private var library: LibraryModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    /// 337 — 아이폰에서 맨 위에 설 칸. 마지막 노트를 먼저 열었으면 노트 칸으로 — 목록 · 노트 칸이 차례로 밀려 들어오지 않게.
    @State private var compactColumn = NavigationSplitViewColumn.sidebar
    /// 236 — 키보드가 내려간 뒤 아래 띠 높이를 잠깐 1포인트 바꿔 위 화면이 크기를 다시 재게 한다.
    @State private var bannerNudge: CGFloat = 0
    /// 애플의 평가 창 (`LibraryModel.reviewRequest`).
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        // **안내 띠는 제 칸에 둔다** (133 손질). 예전에는 `safeAreaInset` 으로 얹었는데,
        // 그러면 띠가 화면 맨 아래를 **겹쳐 덮는다** — 편집 도구 띠를 아래에 세우자
        // 그 아래로 깔려 잘렸다 (127 · 130 에서 세 바퀴 돌았다). 세로로 쌓으면
        // 겹칠 일이 없다: 위는 화면, 아래는 띠.
        VStack(spacing: 0) {
            splitView
            StatusBanner()
                .padding(.bottom, bannerNudge)
        }
        // **337 — 첫 화면 가리개.** 마지막 노트로 열 때만, 노트가 설 때까지 시작 화면과 같은 종이 바탕(`LaunchPaper` = `Palette.paper`)을
        // 그대로 둔다 — 폴더 화면이 비쳤다가 목록 · 노트 칸이 밀려 들어오는 장면이 보이지 않게. 걷을 때는 짧게 옅어진다.
        .overlay {
            if library.launchCover {
                Palette.paper
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.18), value: library.launchCover)
        .onChange(of: library.openedAtLaunch) { _, opened in
            guard opened else { return }
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { compactColumn = .detail }
            Task { @MainActor in
                // 칸이 자리를 잡고 노트 글이 그려질 틈.
                try? await Task.sleep(for: .milliseconds(450))
                library.liftLaunchCover()
            }
        }
        // 안전망 — 무엇이 늦어져도 가리개가 남지 않는다.
        .task {
            try? await Task.sleep(for: .seconds(2))
            library.liftLaunchCover()
        }
        // **키보드가 내려간 뒤 화면을 한 번 다시 재게 한다** (236, 2026-10-11 사용자 화면). 띠가 떠 있는 채 쓰기에서
        // 목록으로 돌아오면 목록이 **키보드가 떠 있던 때의 높이**에서 잘렸다 — 띠가 없으면 안 잘렸고(사용자 확인), 띠를 닫으면
        // 다시 제대로 나왔다. 닫을 때 일어나는 일(아래 칸의 높이가 바뀐다)을 1포인트만 짧게 흉내 낸다. 넘기는 움직임이 끝난 뒤에.
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                bannerNudge = 1
                try? await Task.sleep(for: .milliseconds(60))
                bannerNudge = 0
            }
        }
        // **평가 부탁** — 노트를 고치고 떠난 순간 모델이 정한다. 목록이 자리를 잡은 뒤에, 시트가 떠 있지 않을 때만.
        .onChange(of: library.reviewRequest) { _, request in
            guard request != nil else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                guard library.sheet == nil else { return }
                requestReview()
            }
        }
    }

    private var splitView: some View {
        NavigationSplitView(columnVisibility: $columnVisibility, preferredCompactColumn: $compactColumn) {
            FolderSidebar()
        } content: {
            NoteList()
        } detail: {
            NoteDetail()
        }
        .navigationSplitViewStyle(.balanced)
        // **323 — iPadOS 27 (SDK 27) 은 세로 화면에서 세 칸을 나란히 두지 않는다** (321 탐색 · 2026-11-19). 시작값이 `.all` 이어도 폴더 칸을 접어
        // 두 칸으로 띄우고, 억지로 `.all` 로 되돌리면 폴더 칸을 **노트 위에 겹쳐** 띄워 뒤를 어둡게 한다(탐색 사진 02 · 04) — 더 나빠서 되돌렸다.
        // 시스템 기본을 따른다: 폴더 칸은 왼쪽 위 단추로 열고, 숨었을 때 찾기는 돋보기(286)가 맡는다.
        // **상세 칸에도 바깥 폭을 알려 준다** (125). 아이패드의 상세 칸은 좁아도 regular 이고,
        // 도구 줄을 아이폰에서만 줄이려면 **바깥 화면**의 폭을 봐야 한다. 예전에는 이 값을
        // 시트에만 건넸다 — 그때는 띠가 둘이 되는 것만 막으면 됐다 (빌드 24 · 13번).
        .environment(\.rootIsCompact, horizontalSizeClass == .compact)
        // 노트 목록 칸이 **폴더 칸이 안 보이는지** 알아야 돋보기를 세운다 (286).
        .environment(\.folderColumnHidden, columnVisibility != .all)
        .tint(Palette.accent)
        // **⌘ 단축키는 앱의 주 메뉴에** (`NotebookApp` 의 `.commands` — 309 · 빌드 148 · 9번). 230 부터 여기 숨은 단추로 걸어
        // 두었는데, 아이패드의 단축키 목록(iPadOS 26 부터는 메뉴 막대)은 주 메뉴만 본다. ⌘F 는 `searchJumpRequestedAt` 으로 아래에 온다.
        // 태그를 눌러 찾기 (301) · ⌘F — 찾기 칸을 여는 길은 하나다.
        .onChange(of: library.searchJumpRequestedAt) { _, at in
            guard at != nil else { return }
            openSearch()
            library.searchJumpRequestedAt = nil
        }
        .task {
            library.autoSelectsFirstNote = prefersPreselectedNote
            await library.start()
            // 공유 메뉴로 받아 둔 글 (213) — 폴더가 선 뒤에.
            await library.importShared()
            if library.launch.attachmentTest { await library.makeAttachmentTest() }
            if library.launch.newNote { await library.createNote() }
            if library.launch.linkReturn { await library.rehearseLinkReturn() }
            if let term = library.launch.searchTerm { library.searchText = term }
            // **앱을 열면 마지막으로 보던 노트로** (302, 2026-11-06 사용자 — *같은 노트에 계속 업데이트가 많아*). **여기서 바로 연다** —
            // 빌드 148 은 폴더 목록 화면에 맡겼는데 아이폰은 그 화면이 덮여 있어 뒤로 가기를 눌러야 돌았다 (`LibraryModel.openLastNote`).
            // 아이폰은 모델이 폴더 · 노트를 고르면 칸이 저절로 선다 (`-openFirstNote` 와 같다). CI 인자가 있으면 그쪽이 먼저다.
            // `-noteMap` 은 폴더 화면에 머문다 — 노트로 넘어가는 칸 넘김과 시트 띄우기가 겹치면 시트가 버려진다 (빌드 화면 사진).
            if library.launch.searchTerm == nil, !library.launch.newNote, !library.launch.openFirstNote, !library.launch.noteMap {
                await library.openLastNote()
            }
        }
        // CI — **아이패드 폴더 칸을 펼친 채로** (`-showFolders` · 341). 세로 화면은 시스템이 폴더 칸을 접으므로 한 번 접었다 다시 편다
        // (그러면 노트 위에 겹쳐 뜬다 — 323). 폴더 칸 도구 줄(`노트 지도` · `새 폴더` · `설정` · 제목)을 찍으려는 것이다.
        .task {
            guard library.launch.showFolders, horizontalSizeClass != .compact else { return }
            // 켜지는 속도가 실행마다 달라 정해진 시간에 펴면 빗나간다 (실행 390 — 접힌 채 · 391 — 세 번 폈더니 들어오는 도중에 찍혔다).
            // **폴더 목록이 선 뒤 한 번, 움직임 없이** 편다.
            for _ in 0..<40 where library.folders.isEmpty {
                try? await Task.sleep(for: .milliseconds(250))
            }
            try? await Task.sleep(for: .milliseconds(1000))
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { columnVisibility = .doubleColumn }
            try? await Task.sleep(for: .milliseconds(300))
            withTransaction(quiet) { columnVisibility = .all }
        }
        // CI — **어디서나 찾기 시트** (`-searchSheet` · 286). 앱이 자리를 잡은 뒤에 · `-search` 와 같이 주면 결과가 든 시트를 찍는다.
        .task {
            guard library.launch.searchSheet else { return }
            try? await Task.sleep(for: .milliseconds(1200))
            library.sheet = .search
        }
        // **단축어** (346) — 앱이 꺼져 있었어도 우체통에 남아 있다(`@Published` 는 지금 값부터 보낸다). 꺼내고 비운다.
        .onReceive(ShortcutInbox.shared.$pending) { request in
            guard let request else { return }
            ShortcutInbox.shared.pending = nil
            Task { await library.runShortcut(request) }
        }
        // CI — **머리글로 건너뛰기 시트** (`-headingsSheet` · 345). 노트를 연 채 · 글이 들어온 뒤에.
        .task {
            guard library.launch.headingsSheet else { return }
            try? await Task.sleep(for: .milliseconds(1500))
            library.showHeadings()
        }
        // CI — **노트 지도** (`-noteMap` · 329). 색인이 견본 노트를 다 읽을 때까지 조금 더 기다린다.
        .task {
            guard library.launch.noteMap else { return }
            // 색인이 견본 노트를 한 바퀴 다 읽은 뒤에 (길어야 10초).
            for _ in 0..<40 where library.indexStatus.lastRefresh == nil {
                try? await Task.sleep(for: .milliseconds(250))
            }
            try? await Task.sleep(for: .milliseconds(800))
            // **섰는지 보고 다시 띄운다** (331 · 빌드 화면 사진 두 번) — 아이폰이 켜지며 노트 목록 칸을 밀어 넣는 순간과 겹치면
            // 시트가 조용히 버려진다. 그 순간은 실행마다 달라 기다리기로는 못 막는다. 시트 화면이 `onAppear` 로 알릴 때까지.
            for _ in 0..<6 where !library.noteMapVisible {
                library.sheet = nil
                try? await Task.sleep(for: .milliseconds(300))
                library.sheet = .noteMap
                try? await Task.sleep(for: .milliseconds(1200))
            }
        }
        .task(id: library.selectedFolder) {
            library.autoSelectsFirstNote = prefersPreselectedNote
            // 폴더를 고르기만 했다 — 금고 전체를 다시 훑지 않는다 (270).
            await library.reloadNotes(switchingFolder: true)
        }
        .task(id: library.selectedNoteID) { await library.loadSelectedText() }
        // 앱이 다시 앞으로 나올 때 iCloud 를 한 번 더 찾아본다. 설치 직후
        // 첫 실행은 컨테이너가 아직 준비되지 않아 못 잡는 일이 있다 (A2).
        .task(id: scenePhase) {
            if scenePhase == .active {
                await library.retryICloud()
                // 다른 앱에서 공유로 보낸 것을 받은 글 폴더에 넣는다 (213). 첫 실행은 위의 시작이 맡는다.
                await library.importShared()
                // 앞에 있는 동안만 다른 기기의 변경을 지켜본다. 뒤로 가면 멈춘다.
                library.startWatching()
            } else {
                library.stopWatching()
            }
        }
        // **앱이 뒤로 갈 때 반드시 쓴다.** `.task(id:)` 는 화면이 사라지면 함께
        // 끊기므로 여기서는 쓰지 않는다 — 저장이 끊기면 그대로 자료가 사라진다.
        .onChange(of: scenePhase) { _, phase in
            guard phase != .active else { return }
            // 뒤로 갈 때는 제목도 확정한다 — 제목 줄에 커서를 둔 채 나갈 수 있다 (89).
            library.cursorOnTitleLine = false
            // **저장이 끝날 때까지 앱을 멈추지 말라고 시스템에 부탁한다** (223). 뒤로 간 앱은 곧 멈추고, 그 뒤 메모리가 모자라
            // 꺼지면 쓰다 만 글이 사라진다. 저장은 앞의 쓰기를 기다렸다가 남은 글까지 쓰므로 시간이 조금 더 걸릴 수 있다.
            let hold = BackgroundSaveHold.begin()
            Task {
                await library.save(settlingTitle: true)
                hold.end()
            }
        }
        // **시트는 하나로 모은다.** 한 뷰에 `.sheet` 를 여러 개 걸면 마지막
        // 것만 뜬다 — 진단을 눌렀는데 설정이 뜨는 식으로 조용히 어긋난다.
        .modifier(NoteActionAlerts())
        // 새 폴더 (52 · 361) — 이름만 묻던 창 대신 **시트 갈래의 새 폴더 화면**(`.newFolder`)이 뜬다. 만들 곳까지 고른다.
        .sheet(item: $library.sheet) { sheet in
            // **시트에 바깥 화면의 폭을 알려 준다.** 아이패드의 시트는 자기 폭이 compact 라
            // 자기 size class 만 보면 아이폰인 줄 안다 — 그래서 띠가 둘이 됐다 (빌드 24 · 13번).
            Group {
                switch sheet {
            case .settings:
                SettingsView().environmentObject(library)
            case .diagnostics:
                DiagnosticsView().environmentObject(library)
            case .incoming(let file):
                IncomingFileSheet(file: file).environmentObject(library)
            case .preview(let url):
                AttachmentPreview(url: url)
            case .share(let url):
                ActivityView(url: url) { library.sheet = nil }
                    .ignoresSafeArea()
                    .onDisappear { library.shareSheetClosed() }
            case .linkFile:
                LinkFilePicker().environmentObject(library)
            case .brokenLinks:
                BrokenLinkList().environmentObject(library)
            case .search:
                SearchSheet().environmentObject(library)
            case .noteInfo:
                NoteInfoSheet().environmentObject(library)
            case .noteMap:
                NoteMapView().environmentObject(library)
            case .headings:
                HeadingsSheet().environmentObject(library)
            case .newFolder:
                NavigationStack {
                    NewFolderForm(movingNote: nil, startParent: library.newFolderParent)
                }
                .environmentObject(library)
            case .code(_, let block):
                CodeViewer(block: block)
            }
            }
            .environment(\.rootIsCompact, horizontalSizeClass == .compact)
            .tint(Palette.accent)      // 316 — 시트는 따로 뜨는 화면이라 한 번 더 건다
        }
    }

    /// ⌘F (230) — 검색 칸이 있는 노트 목록부터 꺼낸다. 아이폰 폭에서는 뒤로 가기와 같이 노트를 닫고 목록으로 간다.
    private func openSearch() {
        // 시트 위에 시트를 올리지 않는다 (286 · 12) — 설정 · 공유가 떠 있으면 아무 일도 없다.
        guard library.sheet == nil else { return }
        if horizontalSizeClass == .compact {
            // **아이폰은 노트를 연 채면 찾기 시트** (286). 예전에는 노트를 닫고 목록의 칸으로 돌아갔다 — 보던 노트를 잃었다.
            if library.selectedNoteID != nil {
                library.sheet = .search
                return
            }
        } else if columnVisibility != .all {
            // **폴더 칸이 안 보이면 찾기 시트** (286). 예전에는 세 칸을 다 열어 버렸다(260) — 노트만 크게 보던 짜임이 깨졌다.
            // 두 칸 · 노트만 · 시스템이 고르던 때(세로 화면은 폴더 칸을 숨길 수 있다) 모두 시트.
            library.sheet = .search
            return
        }
        library.searchRequestedAt = Date()
    }

    /// 아이패드(regular)는 상세 칸이 비면 어색하니 첫 노트를 미리 고른다.
    /// 아이폰은 목록으로 열려야 한다 — `-openFirstNote` 는 CI 가 상세를 찍을 때만.
    private var prefersPreselectedNote: Bool {
        horizontalSizeClass == .regular || library.launch.openFirstNote
    }
}

/// 이름 바꾸기 · 지우기 확인창. **따로 뗀 이유:** 본체의 수식어 체인에 알림창
/// 둘을 더 걸었더니 컴파일러가 타입 검사 시간을 넘겼다 (빌드 8 첫 시도).
private struct NoteActionAlerts: ViewModifier {
    @EnvironmentObject private var library: LibraryModel

    func body(content: Content) -> some View {
        content
            .alert("이름 바꾸기", isPresented: renamePresented, presenting: library.renaming,
                   actions: renameActions, message: renameMessage)
            // **모든 삭제에 확인.** 지우지 않고 `.trash/` 로 옮긴다 (CLAUDE.md §1).
            .alert("지울까요?", isPresented: trashPresented, presenting: library.trashing,
                   actions: trashActions, message: trashMessage)
            // **링크를 고칠지 먼저 묻는다** (T1). 앱이 본문에 손대는 유일한 자리다.
            .alert("링크를 고칠까요?", isPresented: movePresented, presenting: library.moveConfirm,
                   actions: moveActions, message: moveMessage)
            // 아이폰 — 줄을 밀어 `이동` 하면 폴더를 고른다.
            .sheet(item: $library.movingNote) { note in
                FolderPickerView(note: note)
                    .environmentObject(library)
                    .tint(Palette.accent)      // 316
            }
    }

    private var movePresented: Binding<Bool> {
        Binding(get: { library.moveConfirm != nil }, set: { if !$0 { library.moveConfirm = nil } })
    }

    @ViewBuilder
    private func moveActions(_ move: LibraryModel.Move) -> some View {
        Button("고치고 옮기기") { Task { await library.finishMove(move, rebasesLinks: true) } }
        Button("그냥 옮기기") { Task { await library.finishMove(move, rebasesLinks: false) } }
        Button("취소", role: .cancel) { library.moveConfirm = nil }
    }

    /// **하는 일대로 적는다** (291) — 예전 문구(*링크도 새 자리에 맞춰 고쳐야 사진과 첨부가 보입니다*)는 사진이 따라가는 것처럼 읽혔는데
    /// 사진은 옛 폴더에 남았다. 이제 이 노트만 쓰는 첨부는 같이 가고, 남이 쓰는 것은 제자리에 둔다 — 몇 개인지 먼저 센다.
    @ViewBuilder
    private func moveMessage(_ move: LibraryModel.Move) -> some View {
        // **한 덩이 글자로 둔다** (219) — 예전처럼 `+` 로 이으면 `Text` 가 번역 목록을 거치지 않고 `**…**` 도 굵게 안 그린다.
        if move.attachments > 0 {
            Text("이 노트에는 폴더 안을 가리키는 링크가 \(move.links)개 있습니다. **고치고 옮기기** 는 이 노트만 쓰는 사진 · 첨부 \(move.attachments)개를 새 폴더로 함께 옮기고 링크를 새 자리에 맞춥니다. 다른 노트도 쓰는 것은 제자리에 두고 링크만 고칩니다. **그냥 옮기기** 를 고르면 본문도 파일도 그대로입니다.")
        } else {
            Text("이 노트에는 폴더 안을 가리키는 링크가 \(move.links)개 있습니다. **고치고 옮기기** 는 링크를 새 자리에 맞춥니다. 링크가 가리키는 파일은 제자리에 둡니다 — 이 노트만 쓰는 사진이 없습니다. **그냥 옮기기** 를 고르면 본문은 한 글자도 안 건드립니다.")
        }
    }

    private var renamePresented: Binding<Bool> {
        Binding(get: { library.renaming != nil }, set: { if !$0 { library.renaming = nil } })
    }

    private var trashPresented: Binding<Bool> {
        Binding(get: { library.trashing != nil }, set: { if !$0 { library.trashing = nil } })
    }

    @ViewBuilder
    private func renameActions(_ note: NoteSummary) -> some View {
        TextField("파일 이름", text: $library.renameText)
        Button("바꾸기") { Task { await library.finishRename(note) } }
        Button("취소", role: .cancel) { library.renaming = nil }
    }

    private func renameMessage(_ note: NoteSummary) -> some View {
        Text("\(note.fileName) 의 새 이름입니다. 확장자는 안 적어도 됩니다.")
    }

    @ViewBuilder
    private func trashActions(_ note: NoteSummary) -> some View {
        Button("지우기", role: .destructive) { Task { await library.finishTrash(note) } }
        Button("취소", role: .cancel) { library.trashing = nil }
    }

    private func trashMessage(_ note: NoteSummary) -> some View {
        Text("\(note.title) 을 폴더 안 .trash 로 옮깁니다. 설정 → 휴지통에서 되돌릴 수 있습니다.")
    }
}

/// 하위 폴더의 이름 바꾸기 · 지우기 확인창. 노트의 것과 같은 말투로 (사용자 요청).
private struct FolderActionAlerts: ViewModifier {
    @EnvironmentObject private var library: LibraryModel

    func body(content: Content) -> some View {
        content
            .alert("폴더 이름 바꾸기", isPresented: renamePresented, presenting: library.renamingFolder,
                   actions: renameActions, message: renameMessage)
            .alert("폴더를 지울까요?", isPresented: trashPresented, presenting: library.trashingFolder,
                   actions: trashActions, message: trashMessage)
    }

    private var renamePresented: Binding<Bool> {
        Binding(get: { library.renamingFolder != nil }, set: { if !$0 { library.renamingFolder = nil } })
    }

    private var trashPresented: Binding<Bool> {
        Binding(get: { library.trashingFolder != nil }, set: { if !$0 { library.trashingFolder = nil } })
    }

    @ViewBuilder
    private func renameActions(_ folder: FolderSummary) -> some View {
        TextField("폴더 이름", text: $library.folderRenameText)
        Button("바꾸기") { Task { await library.finishRenameFolder(folder) } }
        Button("취소", role: .cancel) { library.renamingFolder = nil }
    }

    private func renameMessage(_ folder: FolderSummary) -> some View {
        Text("\(folder.name) 폴더의 새 이름입니다. 안의 노트는 그대로 따라갑니다.\(renameLinkNotice)")
    }

    /// 이름을 바꾸면 **링크도 따라 고친다** (179) — 몇 개인지 먼저 말한다.
    private var renameLinkNotice: String {
        let count = library.folderLinkNotice
        guard count > 0 else { return "" }
        return String(localized: "\n\n다른 폴더의 노트에 이 폴더 안을 가리키는 링크가 \(count)개 있습니다. 이름을 바꾸면서 함께 고칩니다.")
    }

    /// 폴더 밖 노트가 이 폴더를 가리키는 링크 (168). 없으면 아무 말도 안 붙인다.
    private func linkNotice(verb: String) -> String {
        let count = library.folderLinkNotice
        guard count > 0 else { return "" }
        return String(localized: "\n\n다른 폴더의 노트에 이 폴더 안을 가리키는 링크가 \(count)개 있습니다. \(verb) 그 링크는 열리지 않습니다.")
    }

    @ViewBuilder
    private func trashActions(_ folder: FolderSummary) -> some View {
        Button("지우기", role: .destructive) { Task { await library.finishTrashFolder(folder) } }
        Button("취소", role: .cancel) { library.trashingFolder = nil }
    }

    private func trashMessage(_ folder: FolderSummary) -> some View {
        Text("\(folder.name) 폴더와 안의 노트 \(library.noteCountInside(folder.relativePath))개를 폴더 안 .trash 로 옮깁니다. 안의 폴더도 함께 갑니다. 설정 → 휴지통에서 노트를 되돌리면 폴더도 다시 생깁니다.\(linkNotice(verb: String(localized: "지우면")))")
    }
}

/// **오래 걸리는 일의 띠** (259, 2026-10-20 사용자 — *화면이 멈춰있는 것처럼 보인다 · 진행률을 표시해 진행 중임을 인지할 수 있게*).
/// 몇 개 중 몇 개인지 알면 막대와 숫자, 모르면 도는 표시와 지금까지 한 수. 누를 것은 없다 — 끝나면 저절로 걷힌다.
struct WorkBand: View {
    let work: LibraryModel.Work

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.rowSpacing / 2) {
            HStack(spacing: Metrics.rowSpacing) {
                if work.total == nil { ProgressView() }
                Text(work.title)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if let total = work.total, total > 0 {
                    Text(verbatim: "\(min(work.done, total)) / \(total)")
                        .monospacedDigit()
                        .foregroundStyle(Palette.inkFaint)
                } else if work.done > 0 {
                    Text(String(localized: "\(work.done)개"))
                        .monospacedDigit()
                        .foregroundStyle(Palette.inkFaint)
                }
            }
            if let total = work.total, total > 0 {
                ProgressView(value: Double(min(work.done, total)), total: Double(total))
            }
        }
        .font(.scaled(.footnote, weight: .semibold))
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Metrics.gutter)
        .padding(.vertical, Metrics.rowSpacing)
        .background(Palette.paperRaised)
        .overlay(alignment: .top) {
            Rectangle().fill(Palette.rule).frame(height: 0.5)
        }
        .accessibilityElement(children: .combine)
    }
}

/// 화면 아래 띠. 지금 무엇이 이상한지 **늘 보이게** 한다.
///
/// - 둘러보기 중: 실제 자료와 섞이지 않게 (`LESSONS_LEARNED` §5)
/// - iCloud 로 못 갔을 때: 조용히 기기 안 폴더를 쓰는 것을 숨기지 않는다 (A2)
struct StatusBanner: View {
    @EnvironmentObject private var library: LibraryModel
    /// 시트 안에서는 **오류만** 보여 준다 — iCloud · 둘러보기 안내는 바깥 화면의 몫이다.
    var errorsOnly = false

    var body: some View {
        // **오래 걸리는 일이 먼저다** (259) — 화면이 멈춘 것처럼 보이지 않게. 시트 안에서도(휴지통 비우기) 보인다.
        if let work = library.work {
            WorkBand(work: work)
        } else if let error = library.lastError {
            // **실패는 보여야 한다.** 빌드 7 에서 이 자리를 없앴더니 빌드 8 의
            // 이름 바꾸기 · 지우기가 조용히 실패해도 아무도 몰랐다.
            Button {
                library.clearError()
            } label: {
                HStack(spacing: Metrics.rowSpacing) {
                    Image(systemName: "exclamationmark.circle.fill")
                    Text(error)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "xmark")
                }
                .font(.scaled(.footnote, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Metrics.gutter)
                .padding(.vertical, Metrics.rowSpacing)
                .background(Color.red.opacity(0.16))
                .overlay(alignment: .top) {
                    Rectangle().fill(Palette.rule).frame(height: 0.5)
                }
            }
            .buttonStyle(.plain)
            // 눈에는 오른쪽 `×` 가 닫기라고 말하지만 보이스오버는 글만 읽는다 (232).
            .accessibilityHint(String(localized: "누르면 이 알림을 닫습니다"))
        } else if let notice = library.notice, !errorsOnly {
            // **알려 줄 뿐인 것** (236) — 오류가 아니라 옅은 파랑 · `i` 아이콘. 몇 초 뒤 저절로 걷히고(`notify`),
            // 눌러서 먼저 닫을 수 있다. 오류가 떠 있으면 오류가 먼저다 (위 가지).
            Button {
                library.clearNotice()
            } label: {
                HStack(spacing: Metrics.rowSpacing) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(Palette.accent)
                    Text(notice)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "xmark")
                        .foregroundStyle(Palette.inkFaint)
                }
                .font(.scaled(.footnote, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Metrics.gutter)
                .padding(.vertical, Metrics.rowSpacing)
                .background(Palette.accent.opacity(0.10))
                .overlay(alignment: .top) {
                    Rectangle().fill(Palette.rule).frame(height: 0.5)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "누르면 이 알림을 닫습니다"))
        } else if library.isFallenBackFromICloud, !errorsOnly {
            Button {
                library.sheet = .diagnostics
            } label: {
                HStack(spacing: Metrics.rowSpacing) {
                    Image(systemName: "exclamationmark.icloud")
                    Text("iCloud 폴더를 쓰지 못하고 있습니다 · 눌러서 보기")
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .font(.scaled(.footnote, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Metrics.gutter)
                .padding(.vertical, Metrics.rowSpacing)
                .background(Color.orange.opacity(0.18))
                .overlay(alignment: .top) {
                    Rectangle().fill(Palette.rule).frame(height: 0.5)
                }
            }
            .buttonStyle(.plain)
        } else if library.isSample, !errorsOnly {
            // 한 낱말이 아니라 문장이다. 큰 글씨에서는 **줄을 바꿔야** 한다 —
            // `lineLimit(1)` 은 배지 · 짧은 라벨에만 쓴다.
            Text("둘러보기 자료입니다 · 실제 파일이 아닙니다")
                .font(.scaled(.footnote, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Metrics.gutter)
                .padding(.vertical, Metrics.rowSpacing)
                .background(Palette.paperRaised)
                .overlay(alignment: .top) {
                    Rectangle().fill(Palette.rule).frame(height: 0.5)
                }
        }
    }
}

private struct FolderSidebar: View {
    @EnvironmentObject private var library: LibraryModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// 바깥 화면이 좁은가 (218 · 빌드 85 · 5번). **폴더 칸 자신의 size class 는 아이패드에서도 compact 다** — 칸이 좁기 때문이다.
    /// 그것을 보고 *아이폰* 으로 갈랐더니 아이패드 폴더 칸의 새 폴더가 최상위에 생겼다 (빌드 24 · 13번 · 125 와 같은 함정).
    @Environment(\.rootIsCompact) private var rootIsCompact

    /// 목록의 선택은 `library.selectedFolder` 와 따로 둔다.
    ///
    /// 아이폰에서 뒤로 가 폴더 화면으로 오면 **이미 고른 폴더가 선택된 채**라서,
    /// 다시 눌러도 값이 안 바뀌어 목록으로 넘어가지 않았다 (빌드 9). 그래서 이
    /// 화면이 나타날 때 선택만 비운다 — 어느 줄을 눌러도 값이 바뀌어 넘어간다.
    /// 그 비움이 `library` 까지 가면 목록이 지워지므로 여기 갈라 둔다.
    @State private var selection: String? = ""
    /// 처음 나타날 때는 비우지 않는다 — 비우면 **앱이 폴더 화면으로 열린다**
    /// (빌드 10 첫 시도, CI 스크린샷이 잡았다). 뒤로 돌아왔을 때만 비운다.
    @State private var hasAppeared = false
    /// 폴더 화면의 찾기 칸이 열려 있나 (260 · 261) — 열렸는데 찾는 말이 없으면 최근 고친 노트를 보인다.
    @State private var searchPresented = false
    /// `-openFirstHit` (CI) 가 한 번만 열게.
    @State private var openedFirstHit = false
    /// 찾기 칸에 글쇠가 가 있나 (265 — 칸을 직접 그린다).
    @FocusState private var searchFocused: Bool

    private var query: String { library.searchText.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        List(selection: $selection) {
            // **찾기 칸이 폴더 화면 맨 위에** (260, 2026-10-22 사용자 — *노트 목록에만 있다보니 임의로 아무 폴더를 누른 후 검색*).
            // 찾기는 처음부터 모든 노트를 뒤졌는데 칸이 한 폴더의 목록 위에만 있어 그 폴더만 찾는 줄로 읽혔다.
            //
            // **칸은 직접 그린다** (265, 2026-10-23 사용자 화면 녹화 — *검색 창을 보면 뭔가 어색해*). 시스템 찾기 칸(`.searchable` ·
            // `navigationBarDrawer(.always)`)은 노트 목록에서 돌아올 때 바탕 없이 글자만 먼저 나왔다가 회색 칸이 덧입혀지며 아래로 튀었고,
            // 폴더로 들어갈 때는 칸 글자가 노트 목록 위에 흐리게 남았다 — 화면을 넘길 때 칸을 내비게이션 막대가 따로 움직인다.
            // 화면의 일부로 그리면 화면과 **함께** 움직인다.
            //
            // **목록 위에 붙박이로** (266, 2026-10-23 사용자 — *폴더 목록에서의 검색 창과 노트 목록에서의 검색 창이 이질적*) —
            // 노트 목록의 칸과 **같은 것**(`SearchField`)을 **같은 자리**(`safeAreaInset` — 막대 바로 아래 · 같은 여백)에. 목록을 밀어도 남는다.
            // **아이패드 폴더 칸도** (286, 2026-10-29 사용자 — *검색하면서 위로 검색어 입력칸이 올라간다*). 266 때는 목록의 첫 줄로 두었다 —
            // 떠 있는 옆 칸이라 띠의 바탕이 칸의 바탕과 안 맞아서. 띠의 바탕을 **막대와 같은 재질**(`.bar`)로 칠하면 칸의 바탕 위에 섞인다.
            Group {
                if !query.isEmpty {
                    // 314 — 결과로 연 노트는 그 말로 노트 안 찾기를 연다 (태그 찾기 301 의 `#태그` 도 같다).
                    SearchHitRows { path in
                        let asked = query
                        await openFromFolders(path)
                        library.findAfterSearch(asked)
                    }
                } else if searchPresented {
                    recentSection
                } else {
                    folderSection
                }
            }
            // **아이폰은 묶음 바탕 위 종이 칸** (320). 아이패드 폴더 칸은 떠 있는 유리 칸이라 시스템 그대로 둔다 —
            // 우리 색을 깔면 유리 칸 안에 네모가 따로 선다 (286 의 띠와 같은 까닭).
            .listRowBackground(rootIsCompact ? Palette.paper : nil)
        }
        .scrollContentBackground(rootIsCompact ? .hidden : .automatic)
        .background(rootIsCompact ? Palette.paperGrouped : Color.clear)
        .safeAreaInset(edge: .top, spacing: 0) {
            if rootIsCompact {
                searchField.background(Palette.paperGrouped)
            } else {
                searchField.background(.bar)
            }
        }
        .overlay {
            if !query.isEmpty { SearchUnavailable() }
        }
        // 칸을 누르면 찾기가 열린다 — 빈 칸이면 최근 고친 노트 (261).
        .onChange(of: searchFocused) { _, focused in
            if focused { searchPresented = true }
        }
        // ⌘F (230) — **아이패드는 여기** (260). 아이폰은 노트 목록의 칸이 받는다 (`NoteList`).
        .task(id: library.searchRequestedAt) {
            guard !rootIsCompact, let at = library.searchRequestedAt, Date().timeIntervalSince(at) < 2 else { return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            searchPresented = true
            searchFocused = true
            library.searchRequestedAt = nil
        }
        // CI — 폴더 화면에서 찾기 칸을 연 모습 (`-folderSearch`). 앱이 자리를 잡은 뒤에.
        .task {
            guard library.launch.folderSearch else { return }
            try? await Task.sleep(for: .milliseconds(800))
            searchPresented = true
            searchFocused = true
        }
        // CI — 최근 고친 노트 첫 줄을 손가락과 같은 길로 연다 (`-openFirstRecent` · 263 · 264). 찾기 칸이 열려 목록이 선 뒤에.
        .task(id: searchPresented ? library.recentNotes.first?.relativePath : nil) {
            guard library.launch.openFirstRecent, searchPresented, !openedFirstHit,
                  let first = library.recentNotes.first else { return }
            openedFirstHit = true
            try? await Task.sleep(for: .milliseconds(800))
            await openRecent(first.relativePath)
        }
        // CI — 첫 결과를 손가락과 같은 길로 연다 (`-openFirstHit`). 아이폰은 두 칸을 넘어가는지가 볼 것이다.
        .task(id: library.searchResults.first?.relativePath) {
            guard library.launch.openFirstHit, !openedFirstHit, let first = library.searchResults.first else { return }
            openedFirstHit = true
            try? await Task.sleep(for: .milliseconds(800))
            await openFromFolders(first.relativePath)
        }
        .navigationTitle("폴더")
        .navigationBarTitleDisplayMode(.inline)
        // **341 — 아이패드는 제목을 도구 줄에서 뺀다** (2026-12-03 사용자 — *좌측 상단에 점3 (...) 이게 뭘까?*). 좁은 폴더 칸에 단추 넷
        // (노트 지도 · 새 폴더 · 설정 · 칸 접기)이 서면 `폴더` 두 글자가 들어갈 자리가 없어 말줄임표만 남았다 (화면 사진 `ipad/07-folders` —
        // 고치기 전 `폴` 만 보였다). 목록 맨 위에 폴더 이름이 이미 있다. 아이폰은 그대로 — 제목 · 노트 목록의 뒤로 단추 이름이 이것이다.
        .modifier(HidesTitleInSplit(hides: !rootIsCompact))
        // 노트 목록과 같이 당겨서 새로 고침 (사용자 요청). 지켜보기가 놓친 것도 여기서 잡는다.
        .refreshable {
            await library.reloadFolders()
            await library.reloadNotes()
        }
        .onAppear {
            defer { hasAppeared = true }
            // CI — 아이폰도 폴더 화면에서 시작한다 (`-folderSearch`). 선택을 비우면 폴더 화면으로 열린다 (위 `hasAppeared` 주석).
            if !hasAppeared, library.launch.folderSearch, horizontalSizeClass == .compact {
                selection = nil
                return
            }
            guard hasAppeared, horizontalSizeClass == .compact, library.sheet == nil else { return }
            selection = nil
        }
        .onChange(of: selection) { _, chosen in
            guard let chosen, chosen != library.selectedFolder else { return }
            library.selectedFolder = chosen
        }
        // 새 폴더를 만들면 `library.selectedFolder` 가 먼저 바뀐다. 그때 이 화면의
        // 선택도 따라가야 목록으로 **넘어간다** (빌드 15 · 2번 — `nil` 이면 안 따라가
        // 폴더만 생기고 화면은 그대로였다).
        .onChange(of: library.selectedFolder) { _, folder in
            selection = folder
        }
        // **노트 지도에서 고른 노트** (329) — 시트가 닫힌 뒤 찾기 결과와 같은 길로 열고, 그 말로 노트 안 찾기를 연다 (314 와 같다).
        .onChange(of: library.noteMapOpen) { _, request in
            guard let request else { return }
            library.noteMapOpen = nil
            Task {
                try? await Task.sleep(for: .milliseconds(350))     // 시트가 내려가는 동안 칸을 넘기지 않는다
                await openFromFolders(request.path)
                library.findInNote(request.keyword)
            }
        }
        .toolbar {
            // **노트 지도** (329 · 330) — 폴더 전체의 기간별 키워드.
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    library.showNoteMap()
                } label: {
                    Label("노트 지도", systemImage: "point.3.connected.trianglepath.dotted")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    // **아이패드는 고른 폴더 안에** (218) — 폴더 칸에 고른 폴더가 늘 보인다. **아이폰은 최상위에** — 폴더 화면으로
                    // 돌아오면 고른 폴더가 안 보여, 보이지 않는 폴더 안에 만들면 헷갈린다. 아이폰은 노트 목록 화면의 단추가 그 몫이다.
                    if rootIsCompact {
                        library.beginCreateFolder()
                    } else {
                        library.beginCreateFolderHere()
                    }
                } label: {
                    Label("새 폴더", systemImage: "folder.badge.plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    library.sheet = .settings
                } label: {
                    Label("설정", systemImage: "gearshape")
                }
            }
        }
        .modifier(FolderActionAlerts())
        // 폴더를 다른 폴더 안으로 (204) — 고르는 창.
        .sheet(item: $library.movingFolder) { folder in
            FolderMoveView(folder: folder)
                .environmentObject(library)
                .tint(Palette.accent)      // 316
        }
    }

    /// **폴더 화면의 찾기 칸** (265 · 266) — 노트 목록의 칸과 같은 `SearchField`. *취소* 는 글을 비우고 닫는다 — 폴더 목록으로.
    private var searchField: some View {
        SearchField(focused: $searchFocused, showsCancel: searchPresented || !query.isEmpty) {
            library.searchText = ""
            searchFocused = false
            searchPresented = false
        }
    }

    /// **찾기 칸이 비었을 때 — 최근 고친 노트** (261, 2026-10-22 사용자 — *고친 순 10개*). 모든 폴더에서 고친 시각 순.
    /// 공유 창의 최근 노트(244)와 **같은 값**(`recentNotes`)이다 — 이름 바꾸기 · 옮기기 · 휴지통을 저절로 따라간다.
    /// 가짜 *최근* 폴더 줄은 두지 않는다 — 새 노트 · 새 폴더 · 끌어다 놓기 · 노트 수가 고른 폴더를 실제 폴더로 믿는다.
    private var recentSection: some View {
        // 찾기 시트(286)와 **같은 구역**이다 — 그리는 자리가 둘이면 갈린다.
        RecentNotesSection { path in await openRecent(path) }
    }

    /// 최근 고친 노트 한 줄을 눌렀을 때 — 돌아오면 폴더가 보이게 찾기를 닫는다 (찾을 말이 없었으니 찾기는 여기서 끝난 것이다).
    private func openRecent(_ path: String) async {
        await openFromFolders(path, endingSearch: true)
    }

    /// **폴더 화면에서 노트를 연다** (260 · 261). 아이패드는 오른쪽 칸에 바로 열린다.
    /// **아이폰은 두 칸을 넘어가야 한다** — 폴더 화면 → 노트 목록 → 노트. **한 번에 넘긴다** (263 · 264, 2026-10-23 사용자 화면 녹화):
    /// 기다리는 일(있는지 · 저장 · 요약)을 `prepareOpen` 이 먼저 끝내고, 노트 목록 칸(폴더 줄을 누른 것과 같은 선택)과 노트를 **같은 순간에** 고른다.
    /// 예전에는 칸을 세우고 0.45초 기다린 뒤 열어 두 번 넘어갔다 — 폴더 목록이 비쳤고(263), 그 사이 노트의 본문 칸이 옛 모습에 멈췄다(264).
    /// 폴더는 바꾸지 않는다 — 노트 목록의 찾기 결과와 같다. 찾기를 닫을 때(최근 고친 노트)는 **넘어간 뒤에** 닫는다 — 먼저 닫으면 폴더 목록이 비친다.
    private func openFromFolders(_ path: String, endingSearch: Bool = false) async {
        let commit = await library.prepareOpen(relativePath: path)
        if let commit {
            searchFocused = false   // 글쇠판을 내린다 — 시스템 칸은 넘어갈 때 저절로 내렸다 (265)
            if rootIsCompact { selection = library.selectedFolder }
            commit()
        }
        guard endingSearch else { return }
        if commit != nil, rootIsCompact { try? await Task.sleep(for: .milliseconds(600)) }
        searchPresented = false
    }

    private var folderSection: some View {
        Section {
            // **맨 윗줄도 아래 폴더들과 같은 셈법으로 센다** (153). 예전에는
            // `library.notes.count` — 지금 **고른 폴더**의 노트였다.
            row(name: library.folderName, path: "", count: library.rootNoteCount, isRoot: true)
                // 최상위로도 끌어다 놓을 수 있다 (T1).
                .dropDestination(for: String.self) { paths, _ in drop(paths, into: "") }
            // **두 단계까지 펼친다** (203). 최상위 폴더 아래에 그 안 폴더가 들여 써져 나오고, ▸ 로 접는다.
            // 두 번째 단계 폴더 안에 폴더가 더 있으면 줄 끝에 표시만 — 열면 노트 목록 위에 나온다.
            ForEach(visibleSidebar) { item in
                let folder = item.folder
                row(name: folder.name, path: folder.relativePath, count: folder.noteCount, isRoot: false,
                    depth: item.depth, subfolders: item.subfolders)
                    .swipeActions(edge: .trailing) { folderSwipeActions(for: folder) }
                    // **길게 눌러도 나온다** (167, 2026-09-25 사용자 — 이름 바꾸기가 있는 줄
                    // 몰랐다). 줄 밀기(55)는 있어도 **찾는 사람이 없으면 없는 기능**이다.
                    .contextMenu { folderContextMenu(for: folder) }
                    .dropDestination(for: String.self) { paths, _ in
                        drop(paths, into: folder.relativePath)
                    }
            }
        } footer: {
            // **전체 노트 수** (169, 2026-09-26 사용자). 머리글이 아니라 바닥글에 둔다 —
            // 아이패드 사이드바에서 머리글은 접히는 단추가 되어 폴더 줄이 숨을 수 있다.
            VStack(alignment: .leading, spacing: Metrics.rowSpacing) {
                Text("전체 노트 \(library.totalNoteCount)개")
                Label(library.kind.label, systemImage: icon(for: library.kind))
            }
            .font(.scaled(.caption))
            .foregroundStyle(Palette.inkFaint)
        }
    }

    /// 하위 폴더에도 노트처럼 지우기 · 이름 (사용자 요청, 빌드 17). 최상위는 없다.
    /// 끌어다 놓은 노트를 그 폴더로 (T1). 실을 수 있는 것은 **노트 경로 문자열**이다 —
    /// 남의 앱에서 온 글자는 우리 목록에 없으므로 그냥 무시된다.
    private func drop(_ paths: [String], into folder: String) -> Bool {
        let notes = paths.compactMap { path in library.notes.first { $0.relativePath == path } }
        guard let note = notes.first else { return false }
        Task { await library.beginMove(note, to: folder) }
        return true
    }

    /// 줄 밀기와 **같은 두 가지** — 하는 일이 갈리지 않게 같은 모델 함수를 부른다.
    @ViewBuilder
    private func folderContextMenu(for folder: FolderSummary) -> some View {
        // 최상위 폴더에만 — 이 앱에서 만드는 폴더는 두 단계에서 멈춘다 (203).
        if FolderTree.depth(of: folder.relativePath) < FolderTree.creatableDepth {
            Button {
                library.beginCreateFolder(in: folder.relativePath)
            } label: {
                Label("안에 폴더 만들기", systemImage: "folder.badge.plus")
            }
        }
        Button {
            Task { await library.beginRenameFolder(folder) }
        } label: {
            Label("이름 바꾸기", systemImage: "pencil.line")
        }
        // 이미 있는 폴더들을 새 폴더 안에 모은다 (204, 2026-10-02 사용자).
        Button {
            Task { await library.beginMoveFolder(folder) }
        } label: {
            Label("다른 폴더로 옮기기", systemImage: "arrowshape.turn.up.right")
        }
        Button(role: .destructive) {
            Task { await library.beginTrashFolder(folder) }
        } label: {
            Label("지우기", systemImage: "trash")
        }
    }

    @ViewBuilder
    private func folderSwipeActions(for folder: FolderSummary) -> some View {
        // 노트 줄과 같은 이유로 `role: .destructive` 를 안 쓴다 (위 `swipeActions` 주석).
        Button {
            Task { await library.beginTrashFolder(folder) }
        } label: {
            Label("지우기", systemImage: "trash")
        }
        .tint(.red)
        Button {
            Task { await library.beginRenameFolder(folder) }
        } label: {
            Label("이름", systemImage: "pencil.line")
        }
        .tint(Palette.accent)
    }

    /// 접어 둔 최상위 폴더 (203). 처음에는 다 펼친다 — 두 단계까지 보이는 것이 기본이다.
    @State private var collapsed: Set<String> = []

    /// 접은 폴더의 안쪽 줄을 뺀 폴더 화면의 줄.
    private var visibleSidebar: [SidebarFolder] {
        library.sidebarFolders.filter { item in
            item.depth < 2 || !collapsed.contains(FolderTree.parent(of: item.folder.relativePath))
        }
    }

    private func row(name: String, path: String, count: Int, isRoot: Bool,
                     depth: Int = 1, subfolders: Int = 0) -> some View {
        Label {
            HStack(spacing: Metrics.rowSpacing) {
                Text(name)
                    .font(.scaled(.body, weight: isRoot ? .semibold : .regular))
                Spacer(minLength: 0)
                // 두 번째 단계 폴더 안에 폴더가 더 있다 — 열면 노트 목록 위에 나온다 (203).
                // 최상위 폴더는 안쪽 폴더가 바로 아래 줄에 보이므로 노트 수만.
                FolderCounts(folders: depth >= 2 ? subfolders : 0, notes: count)
            }
        } icon: {
            // 최상위 폴더에 안쪽 폴더가 있으면 아이콘 자리가 ▸ · ▾ — 눌러서 접고 편다 (203).
            if depth == 1, subfolders > 0 {
                Button {
                    if collapsed.contains(path) { collapsed.remove(path) } else { collapsed.insert(path) }
                } label: {
                    Image(systemName: collapsed.contains(path) ? "chevron.right" : "chevron.down")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(collapsed.contains(path) ? String(localized: "펼치기") : String(localized: "접기"))
            } else {
                Image(systemName: isRoot ? "tray.full" : "folder")
            }
        }
        .padding(.leading, depth >= 2 ? Metrics.scaledLength(20) : 0)
        .tag(path)
    }

    private func icon(for kind: FolderKind) -> String {
        switch kind {
        case .iCloudContainer: return "icloud"
        case .userChosen: return "folder.badge.gearshape"
        case .localDocuments: return "iphone"
        case .sample: return "eyeglasses"
        }
    }
}

private struct NoteList: View {
    @EnvironmentObject private var library: LibraryModel
    @Environment(\.rootIsCompact) private var rootIsCompact
    /// 아이패드에서 폴더 칸이 접혔나 (286) — 그때만 막대에 돋보기를 세운다.
    @Environment(\.folderColumnHidden) private var folderColumnHidden
    /// 찾기 칸에 글쇠가 가 있나 (266 — 폴더 화면과 같은 칸을 직접 그린다).
    @FocusState private var searchFocused: Bool

    /// **이 목록이 찾기 결과를 보이나** (260). 아이폰만 — 아이패드는 찾기 칸이 폴더 칸에 있고 결과도 거기 나온다.
    /// 두 칸이 나란히 보이는데 같은 결과를 두 번 그리면 군더더기다.
    private var searching: Bool {
        rootIsCompact && !library.searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        List(selection: $library.selectedNoteID) {
            if !searching {
                // **두 단계보다 깊은 폴더** (203) — 폴더 화면에는 두 단계까지만 보이므로, 두 번째 단계 이상을 열면
                // 그 안 폴더가 노트 위에 나온다. 세 번째 단계부터는 위 폴더로 돌아가는 줄도.
                if FolderTree.depth(of: library.selectedFolder) >= FolderTree.sidebarDepth {
                    deeperFolders
                }
                // **고정된 노트** (T10, 메모 앱처럼). 없으면 구역 자체가 안 보인다.
                if !library.pinnedNotes.isEmpty {
                    Section("고정된 노트") {
                        ForEach(library.pinnedNotes) { note in
                            row(for: note)
                                .tag(note.id)
                                .swipeActions(edge: .trailing) { swipeActions(for: note) }
                        }
                    }
                }
                Section {
                    ForEach(library.looseNotes) { note in
                        row(for: note)
                            .tag(note.id)
                            .swipeActions(edge: .trailing) { swipeActions(for: note) }
                    }
                } header: {
                    // 고정이 없을 때는 머리글도 없다 — 구역이 하나뿐이면 이름이 군더더기다.
                    if !library.pinnedNotes.isEmpty { Text("노트") }
                }
            } else {
                SearchHitRows { path in
                    searchFocused = false   // 글쇠판을 내린다 — 시스템 칸은 넘어갈 때 저절로 내렸다 (266)
                    let asked = library.searchText
                    await library.open(relativePath: path)
                    library.findAfterSearch(asked)    // 314
                }
                .listRowBackground(Palette.paper)
            }
        }
        // **종이 바탕** (320). 줄 바탕은 줄마다 (`RowBackground` · 고른 줄은 우리가 칠한다).
        .scrollContentBackground(.hidden)
        .background(Palette.paper)
        // **324 — 자판 초점 테두리는 옅은 먹색으로** (2026-11-20 사용자 — *옅게 바꾸기*). 아이패드에 외장 자판을 붙이면 iPadOS 27 이 고른 줄 둘레에
        // 자판 초점 테두리를 **강조색**으로 그려 318 의 옅은 초록 칸과 진한 초록이 이중이 됐다(자판을 떼면 안 생긴다 — 사용자 사진 두 장).
        // 테두리는 남긴다(자판으로 오갈 때 어디 있는지). 이 목록 안에서만 강조색을 옅은 먹으로 — 줄 밀기 단추 · *새로 옴* 은 제 색을 따로 정해 두었다.
        // `focusEffectDisabled` 로는 안 사라졌다(빌드 153 사진).
        .tint(Palette.inkFaint)
        // 검색 (ADR-0003). 150ms 디바운스는 모델이 한다. `⌘F` 로 칸을 연다 (S9). **아이폰만** (260 — 아이패드는 폴더 칸).
        // 안내 글은 폴더 화면의 칸과 같다 — 어디서 찾든 모든 노트를 찾는다 (2026-10-22 사용자 (가)).
        // **폴더 화면과 같은 칸 · 같은 자리** (266) — 예전 시스템 칸(`.searchable` · 당기면 나옴)은 폭 · 밝기 · 자리가 폴더 화면의 칸과 달랐다.
        .safeAreaInset(edge: .top, spacing: 0) {
            if rootIsCompact {
                SearchField(focused: $searchFocused,
                            showsCancel: searchFocused || !library.searchText.trimmingCharacters(in: .whitespaces).isEmpty) {
                    library.searchText = ""
                    searchFocused = false
                }
                .background(Palette.paper)
            }
        }
        // ⌘F 는 바깥에 있다 (230 — `RootView.openSearch`). 목록이 서면 부탁을 받아 칸을 연다 — 막 나타나는 중이면
        // 여는 말이 넘기는 움직임에 묻혀 잠깐 기다린다.
        .task(id: library.searchRequestedAt) {
            guard rootIsCompact, let at = library.searchRequestedAt, Date().timeIntervalSince(at) < 2 else { return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            searchFocused = true
            library.searchRequestedAt = nil
        }
        .toolbar {
            // **폴더 칸이 안 보일 때의 찾기** (286, 2026-10-29 사용자 — *1번째 컬럼을 접은 상황이라면 다시 펼쳐서 검색해야*).
            // 아이패드에서 폴더 칸을 접으면 찾기 칸이 함께 사라졌다 — 돋보기가 찾기 시트를 연다. 폴더 칸이 보이면 그 칸이 그 몫이라 세우지 않는다.
            // 아이폰은 이 목록 위에 칸이 붙박이라(266) 필요 없다.
            if !rootIsCompact, folderColumnHidden {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        library.sheet = .search
                    } label: {
                        Label("찾기", systemImage: "magnifyingglass")
                    }
                }
            }
            // **이 폴더 안에 새 폴더** (218) — 노트 목록의 폴더가 곧 고른 폴더다. 아이폰은 여기가 하위 폴더를 만드는 길.
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    library.beginCreateFolderHere()
                } label: {
                    Label(FolderTree.depth(of: library.selectedFolder) == 1 ? String(localized: "이 폴더 안에 새 폴더") : String(localized: "새 폴더"),
                          systemImage: "folder.badge.plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await library.createNote() }
                } label: {
                    Label("새 노트", systemImage: "square.and.pencil")
                }
                // ⌘N 은 바깥에 있다 (230 — 목록이 안 보여도 되게).
            }
        }
        // 당겨서 새로 고침 — iCloud 로 다른 기기에서 온 변화 · 휴지통에서 되돌린 것.
        .refreshable {
            await library.reloadFolders()
            await library.reloadNotes()
        }
        .overlay {
            if searching {
                SearchUnavailable()
            } else if library.notes.isEmpty && !library.isLoading {
                ContentUnavailableView(
                    "노트가 없습니다",
                    systemImage: "doc.text",
                    description: Text("이 폴더에 마크다운 파일이 없습니다."))
            }
        }
        .navigationTitle(listTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // **제목 아래 작은 글씨로 노트 수** (169, 2026-09-26 사용자). 제목은 그대로
            // `navigationTitle` 에도 둔다 — 아이폰의 뒤로 단추 이름이 그것을 쓴다.
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(listTitle)
                        .font(.scaledSerif(.headline))      // 317 — 막대 제목은 명조 (`NotebookApp` 의 막대 글꼴과 같다)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Text("노트 \(library.noteCount(of: library.selectedFolder))개")
                        .font(.scaled(.caption))
                        .foregroundStyle(Palette.inkFaint)
                        .lineLimit(1)
                }
            }
        }
    }

    private var listTitle: String {
        library.selectedFolder.isEmpty ? library.folderName
            : (library.selectedFolder.split(separator: "/").last.map(String.init) ?? library.selectedFolder)
    }

    /// 열린 폴더 안의 폴더 · 위 폴더로 (203). 줄을 누르면 그 폴더의 노트로 바뀐다.
    @ViewBuilder
    private var deeperFolders: some View {
        let inside = library.subfolders(of: library.selectedFolder)
        let up = FolderTree.parent(of: library.selectedFolder)
        let showsUp = FolderTree.depth(of: library.selectedFolder) > FolderTree.sidebarDepth
        if showsUp || !inside.isEmpty {
            Section("폴더") {
                if showsUp {
                    Button {
                        library.selectedFolder = up
                    } label: {
                        Label(up.split(separator: "/").last.map(String.init) ?? up,
                              systemImage: "arrow.turn.left.up")
                            .font(.scaled(.body))
                    }
                }
                ForEach(inside) { folder in
                    Button {
                        library.selectedFolder = folder.relativePath
                    } label: {
                        HStack(spacing: Metrics.rowSpacing) {
                            Label(folder.name, systemImage: "folder")
                                .font(.scaled(.body))
                            Spacer(minLength: 0)
                            FolderCounts(folders: library.subfolders(of: folder.relativePath).count,
                                         notes: folder.noteCount)
                        }
                    }
                }
            }
            .listRowBackground(Palette.paper)     // 320
        }
    }

    @ViewBuilder
    private func swipeActions(for note: NoteSummary) -> some View {
        // **`role: .destructive` 를 쓰지 않는다.** 그 역할을 주면 SwiftUI 가 누르는 즉시
        // **줄이 지워지는 시늉**을 한다 — 아래 노트가 위로 올라왔다가, 우리는 확인창만
        // 띄우고 아무것도 안 지우므로 도로 내려온다. 그 깜빡임이 어색했다 (빌드 21 · 사용자).
        // 빨간색은 손으로 준다 — 보이는 모습은 같고 지우는 시늉만 없앤다.
        Button {
            library.trashing = note
        } label: {
            Label("지우기", systemImage: "trash")
        }
        .tint(.red)
        Button {
            library.beginRename(note)
        } label: {
            Label("이름", systemImage: "pencil.line")
        }
        .tint(Palette.accent)
        // **이동** (T1). 아이패드는 폴더로 끌어다 놓아도 된다.
        Button {
            library.movingNote = note
        } label: {
            Label("이동", systemImage: "folder")
        }
        .tint(Palette.inkFaint)
        // **고정** (T10). 고정된 노트도 목록은 최근 고친 순이다 (249 — `LibraryModel.pinnedNotes`).
        Button {
            Task { await library.togglePin(note) }
        } label: {
            let isPinned = library.isPinned(note.relativePath)
            Label(isPinned ? String(localized: "고정 해제") : String(localized: "고정"), systemImage: isPinned ? "pin.slash" : "pin")
        }
        .tint(Palette.accent)
    }

    private func row(for note: NoteSummary) -> some View {
                // 아이패드에서 폴더로 끌어다 놓기 (T1). 싣는 것은 경로 하나다.
                VStack(alignment: .leading, spacing: Metrics.rowSpacing) {
                    HStack(spacing: Metrics.rowSpacing) {
                        // **제목은 명조** (318) — 읽기 화면 · 편집기의 제목과 같은 글꼴.
                        Text(note.title)
                            .font(.scaledSerif(.body))
                            .foregroundStyle(Palette.ink)
                        if library.isFreshShared(note.relativePath) {
                            // **공유로 새로 온 노트** (311) — 열면 사라진다. 글자로 둔다 (점 하나는 눈에 안 띈다 — 90 과 같은 까닭).
                            Text("새로 옴")
                                .font(.scaled(.caption, weight: .semibold))
                                .foregroundStyle(Palette.accent)
                        }
                        if library.isPinned(note.relativePath) {
                            // 고정된 줄 (T10). 고정 구역 밖(검색 결과)에서도 알아볼 수 있게.
                            Image(systemName: "pin.fill")
                                .font(.scaled(.caption))
                                .foregroundStyle(Palette.inkFaint)
                                .accessibilityLabel(String(localized: "고정됨"))    // 232
                        }
                        if !note.isDownloaded {
                            // iCloud 에 있지만 아직 안 내려온 파일 (설계서 §7.1).
                            // **글자를 함께 둔다** — 아이콘만으로는 눈에 안 띈다. 아이폰은 상세가
                            // 밀려 올라온 뒤에야 도는 표시가 보이므로, 목록에 선 채로 알아야 한다 (90).
                            //
                            // **받는 중과 안 받음은 다르다** (156). 아이클라우드의 상태는
                            // *안 받았다* 는 것까지만 말해 준다. 목록은 내려받기를 시키지
                            // 않으므로, 아무도 받고 있지 않은 파일에 *받는 중* 이라고
                            // 적혀 있었다 — 눌러서 열면 그때 받기 시작한다.
                            let asked = library.isDownloading(note.relativePath)
                            Label(asked ? String(localized: "받는 중") : String(localized: "아직 안 받음"),
                                  systemImage: asked ? "icloud.and.arrow.down" : "icloud")
                                .font(.scaled(.caption))
                                .foregroundStyle(Palette.inkFaint)
                        }
                    }
                    // 첫 줄 미리보기 — **색인에서만** (설계서 §7.5). 색인 전이면 없다.
                    if !note.preview.isEmpty {
                        Text(note.preview)
                            .font(.scaled(.callout))
                            .foregroundStyle(Palette.inkFaint)
                            .lineLimit(1)
                    }
                    // 날짜만으로는 오늘 고친 여러 노트가 안 갈린다 — 시각까지 (50). 올해 것은 연도를 뺀다 (318).
                    Text(note.modifiedAt, format: ListDate.style(for: note.modifiedAt))
                        .font(.scaled(.caption))
                        .foregroundStyle(Palette.inkFaint)
                }
                .padding(.vertical, 2)
                // 종이 바탕 · 고른 줄은 옅은 잎 초록 (318). 아이폰은 고르면 바로 넘어가므로 칠하지 않는다.
                .listRowBackground(RowBackground(selected: !rootIsCompact && library.selectedNoteID == note.id))
                // **구분선을 줄 맨 앞에 맞춘다** (121, 사용자 첨부 — 줄이 끊어져 보였다).
                // SwiftUI 는 줄 안의 어느 요소를 기준으로 구분선을 들여쓸지 스스로 고르는데,
                // `받는 중` 딱지가 붙은 줄에서는 **그 딱지 앞**을 골라 구분선이 화면 가운데서
                // 시작했다. 딱지가 없는 줄은 맨 앞에서 시작하니 줄마다 길이가 달랐다.
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                // **끌어서 폴더로** (T1). 싣는 것은 경로 하나 — 폴더 줄이 그것을 받는다.
                .draggable(note.relativePath)
    }
}

/// **찾기 결과 줄** — 파일명 일치가 앞, 본문 일치가 뒤 (설계서 §6-E). 모든 노트를 본다.
/// 폴더 화면(260)과 아이폰 노트 목록이 **같은 이것**을 그린다 — 보여 주는 자리가 둘이면 갈린다 (CLAUDE §1).
/// 누르면 할 일만 부르는 쪽이 정한다 — 아이폰 폴더 화면은 노트 목록 칸을 먼저 세워야 한다.
private struct SearchHitRows: View {
    @EnvironmentObject private var library: LibraryModel
    let open: @MainActor (String) async -> Void

    var body: some View {
        ForEach(library.searchResults) { hit in
            Button {
                Task { await open(hit.relativePath) }
            } label: {
                VStack(alignment: .leading, spacing: Metrics.rowSpacing) {
                    HStack(spacing: Metrics.rowSpacing) {
                        Text(hit.title)
                            .font(.scaledSerif(.body))      // 318 — 노트 목록과 같은 명조 제목
                            .foregroundStyle(Palette.ink)
                        if hit.byTitle {
                            Image(systemName: "textformat")
                                .foregroundStyle(Palette.inkFaint)
                                // 아이콘만으로는 보이스오버가 *textformat* 이라 읽는다 (232).
                                .accessibilityLabel(String(localized: "제목에서 찾음"))
                        }
                    }
                    if !hit.line.isEmpty {
                        Text(hit.line)
                            .font(.scaled(.callout))
                            .foregroundStyle(Palette.inkFaint)
                            .lineLimit(2)
                    }
                    let folder = Paths.directory(of: hit.relativePath)
                    if !folder.isEmpty {
                        Label(folder, systemImage: "folder")
                            .font(.scaled(.caption))
                            .foregroundStyle(Palette.inkFaint)
                    }
                }
                .padding(.vertical, 2)
            }
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }   // 121
        }
        // 272 — 한도를 넘어 잘랐다는 것을 알린다 (말없이 자르지 않는다). 제목이 맞은 노트는 앞에 있어 잘리지 않는다.
        if library.searchTruncated {
            Text("찾은 노트가 많아 \(library.searchResults.count)개까지만 보여 줍니다. 낱말을 더 넣어 좁혀 보세요.")
                .font(.scaled(.footnote))
                .foregroundStyle(Palette.inkFaint)
        }
        // 245 — 본문을 못 읽은 노트는 제목으로만 찾혔다는 것을 알린다 (없는 것을 *없다* 고 믿지 않게).
        if library.indexStatus.titleOnlyCount > 0 && !library.searchResults.isEmpty {
            Text("아직 이 기기로 받지 않은 노트 \(library.indexStatus.titleOnlyCount)개는 제목으로만 찾았습니다.")
                .font(.scaled(.footnote))
                .foregroundStyle(Palette.inkFaint)
        }
    }
}

/// 찾는 말이 있는데 결과가 없을 때 — 목록 위에 겹쳐 그린다. 폴더 화면 · 아이폰 노트 목록이 같이 쓴다.
private struct SearchUnavailable: View {
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        if library.searchResults.isEmpty && !library.isSearching {
            ContentUnavailableView.search(text: library.searchText)
        }
    }
}

/// **찾기 칸 하나** (265 · 266) — 폴더 화면 · 아이폰 노트 목록이 **같은 이것**을 같은 여백으로 그린다 (보여 주는 자리가 둘이면 갈린다 — CLAUDE §1).
/// 시스템 찾기 칸(`.searchable`)은 내비게이션 막대가 따로 그려 화면을 넘길 때 따로 움직였고(265), 두 화면에서 모양이 달랐다(266).
/// 돋보기 · 안내 글 · 글이 있으면 지우기 단추 · *취소*. 글은 두 칸이 **같은 값**(`searchText`)이다.
private struct SearchField: View {
    @EnvironmentObject private var library: LibraryModel
    var focused: FocusState<Bool>.Binding
    let showsCancel: Bool
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: Metrics.rowSpacing) {
            HStack(spacing: Metrics.rowSpacing) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Palette.inkFaint)
                    .accessibilityHidden(true)
                // 안내 글은 옅은 먹 — 기본 자리표시 색(한 단 더 옅다)은 어두운 화면에서 흐려 보였다 (266).
                TextField("모든 노트에서 찾기", text: $library.searchText,
                          prompt: Text("모든 노트에서 찾기").foregroundStyle(Palette.inkFaint))
                    .font(.scaled(.body))
                    .focused(focused)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                if !library.searchText.isEmpty {
                    Button {
                        library.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Palette.inkFaint)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(String(localized: "찾는 말 지우기"))
                }
            }
            .padding(.horizontal, Metrics.scaledLength(10))
            .padding(.vertical, Metrics.scaledLength(8))
            .background(Palette.fill, in: Capsule())
            if showsCancel {
                Button("취소", action: onCancel)
                    .font(.scaled(.body))
                    .buttonStyle(.borderless)
            }
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.vertical, Metrics.rowSpacing)
        .animation(.default, value: showsCancel)
    }
}

/// **빈 찾기 칸 아래의 최근 고친 노트 구역** (261 · 286). 폴더 화면과 찾기 시트가 **같은 이것**을 쓴다 — 보여 주는 자리가 둘이면 갈린다 (CLAUDE §1).
/// 머리글 · 열 줄 · 없으면 *노트가 없습니다* · 바닥의 안내 글(어디를 · 어떻게 좁히는지 — 260).
private struct RecentNotesSection: View {
    @EnvironmentObject private var library: LibraryModel
    let open: @MainActor (String) async -> Void

    var body: some View {
        Section {
            ForEach(library.recentNotes.prefix(LibraryModel.recentListCount)) { note in
                Button {
                    Task { await open(note.relativePath) }
                } label: {
                    RecentNoteRow(note: note)
                }
            }
            if library.recentNotes.isEmpty {
                Text("노트가 없습니다")
                    .font(.scaled(.callout))
                    .foregroundStyle(Palette.inkFaint)
            }
        } header: {
            Text("최근 고친 노트")
        } footer: {
            // 예전 칸 안 안내(*제목 · 본문 · tag: · path:*)를 여기로 — 칸 안 글은 *어디를* 찾는지를 말한다 (260).
            Text("제목과 본문을 찾습니다. tag:태그 · path:폴더 로 좁힐 수 있습니다.")
                .font(.scaled(.caption))
                .foregroundStyle(Palette.inkFaint)
        }
    }
}

/// **어디서나 찾기 — 한 장의 시트** (286, 2026-10-29 사용자 — *언제 어디서나 노트 내 내용을 검색할 수 있도록*).
/// 노트를 연 채(···) · 아이패드에서 폴더 칸을 접은 채(노트 목록의 돋보기) · ⌘F 로 칸이 안 보일 때 뜬다.
/// 폴더 · 목록의 칸과 **같은 것**(`SearchField` · `RecentNotesSection` · `SearchHitRows` · `SearchUnavailable`)을 올린다 — 새로 그리지 않는다.
/// 고르면 시트를 닫고 **노트만 바꾼다** — 보던 짜임(세 칸 · 두 칸 · 노트만)은 그대로다. 예전 ⌘F 는 세 칸을 다 열거나(260) 노트를 닫았다(230).
/// 닫히면 찾던 말을 **비운다** — 글은 폴더 · 목록의 칸과 하나(`searchText`)라, 남겨 두면 그 화면으로 돌아갔을 때 결과 화면이 서 있다.
private struct SearchSheet: View {
    @EnvironmentObject private var library: LibraryModel
    @FocusState private var searchFocused: Bool

    private var query: String { library.searchText.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            PaperList {
                if query.isEmpty {
                    RecentNotesSection { path in await open(path) }
                } else {
                    SearchHitRows { path in await open(path) }
                }
            }
            // 폴더 화면과 같은 자리 · 같은 바탕 (266). *취소* 는 막대의 **닫기**가 맡는다 — 칸 옆에 또 두면 둘이 된다.
            .safeAreaInset(edge: .top, spacing: 0) {
                SearchField(focused: $searchFocused, showsCancel: false) {}
                    .background(Palette.paperGrouped)
            }
            .overlay {
                if !query.isEmpty { SearchUnavailable() }
            }
            .navigationTitle("찾기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { library.sheet = nil }
                        .keyboardShortcut(.cancelAction)
                }
            }
        }
        // 시트가 다 올라온 뒤에 칸에 초점 — 자판이 바로 선다. 올라오는 중에 주면 움직임에 묻혀 안 선다 (⌘F 와 같은 기다림 — 230).
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            searchFocused = true
        }
        .onDisappear { library.searchText = "" }
    }

    /// 기다리는 일(있는지 · 쓰던 글 저장 · 요약)을 먼저 끝내고(`prepareOpen` · 263), 시트를 닫은 뒤 **한 번에** 연다.
    /// 찾기로 연 것은 링크가 아니다 — 왔던 노트 길(`linkTrail`)에 쌓이지 않는다 (결과 줄과 같다).
    private func open(_ path: String) async {
        let asked = library.searchText
        let commit = await library.prepareOpen(relativePath: path)
        searchFocused = false
        library.sheet = nil
        commit?()
        library.findAfterSearch(asked)    // 314 — 시트가 닫히며 찾는 말을 지우기 전에 받아 두었다
    }
}

/// **최근 고친 노트 한 줄** (261) — 폴더 화면의 빈 찾기 칸 아래. 고친 때는 노트 목록과 같은 모양으로 적는다.
struct RecentNoteRow: View {     // 노트 지도(329)의 노트 줄도 이것 — 같은 줄을 두 벌 그리지 않는다
    let note: NoteSummary

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.rowSpacing) {
            Text(note.title)
                .font(.scaledSerif(.body))      // 318 — 노트 목록과 같은 명조 제목
                .foregroundStyle(Palette.ink)
            // 날짜만으로는 오늘 고친 여러 노트가 안 갈린다 — 시각까지 (50 · 노트 목록과 같은 `ListDate`).
            Text(note.modifiedAt, format: ListDate.style(for: note.modifiedAt))
                .font(.scaled(.caption))
                .foregroundStyle(Palette.inkFaint)
            // 어느 폴더의 노트인지 — 찾기 결과 줄과 같이 맨 위 폴더면 적지 않는다.
            let folder = Paths.directory(of: note.relativePath)
            if !folder.isEmpty {
                Label(folder, systemImage: "folder")
                    .font(.scaled(.caption))
                    .foregroundStyle(Palette.inkFaint)
            }
        }
        .padding(.vertical, 2)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }   // 121
    }
}

/// **폴더 줄 끝의 수** (205, 2026-10-02 사용자 — 폴더는 아이콘과 숫자, 노트는 숫자만이라 보기에 좋지 않다).
/// 둘 다 **작은 그림 + 숫자**로 맞춘다 — 폴더는 폴더 그림, 노트는 종이 그림. 없는 것은 안 보인다.
/// 폴더 화면과 열린 폴더의 **폴더** 구역이 같은 것을 쓴다 — 보여 주는 자리가 둘이면 갈린다.
private struct FolderCounts: View {
    let folders: Int
    let notes: Int

    var body: some View {
        HStack(spacing: Metrics.scaledLength(8)) {
            if folders > 0 { count(folders, systemImage: "folder") }
            if notes > 0 { count(notes, systemImage: "doc.text") }
        }
        .font(.scaled(.caption))
        .foregroundStyle(Palette.inkFaint)
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHidden(folders <= 0 && notes <= 0)
    }

    private func count(_ value: Int, systemImage: String) -> some View {
        HStack(spacing: Metrics.scaledLength(2)) {
            Image(systemName: systemImage)
                .imageScale(.small)
            Text("\(value)")
                .monospacedDigit()
        }
    }

    private var spoken: String {
        var parts: [String] = []
        if folders > 0 { parts.append(String(localized: "폴더 \(folders)개")) }
        if notes > 0 { parts.append(String(localized: "노트 \(notes)개")) }
        return parts.joined(separator: ", ")
    }
}

/// **폴더를 어느 폴더 안으로** (204, 2026-10-02 사용자 — A · B · C 를 새 폴더 D 에 넣고 싶다).
///
/// 고를 수 있는 자리는 맨 위와 최상위 폴더들 (`FolderTree.moveTargets`) — 옮긴 폴더는 두 단계에 선다.
/// 그 안의 폴더는 함께 내려가고, 열어서 들어가는 자리가 된다 (203). 링크는 이름 바꾸기처럼 따라 고친다.
private struct FolderMoveView: View {
    let folder: FolderSummary
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        let targets = library.moveTargets(for: folder)
        NavigationStack {
            PaperList {
                Section {
                    ForEach(targets, id: \.self) { path in
                        Button {
                            Task { await library.finishMoveFolder(folder, into: path) }
                        } label: {
                            Label {
                                Text(path.isEmpty ? String(localized: "\(library.folderName) (맨 위)") : path)
                                    .font(.scaled(.body))
                                    .foregroundStyle(Palette.ink)
                            } icon: {
                                Image(systemName: path.isEmpty ? "tray" : "folder")
                            }
                        }
                    }
                } footer: {
                    // 문구 속 **굵게** 가 그려지도록 문자열을 열쇠로 넘긴다 (Text(String) 은 글자 그대로 보인다).
                    Text(LocalizedStringKey(footer(isEmpty: targets.isEmpty)))
                        .font(.scaled(.caption))
                }
            }
            .navigationTitle("어느 폴더 안으로")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("취소") { library.movingFolder = nil }
                }
            }
        }
    }

    private func footer(isEmpty: Bool) -> String {
        if isEmpty {
            return String(localized: "옮겨 넣을 폴더가 없습니다. 먼저 폴더 화면 위의 새 폴더 단추로 담을 폴더를 만드세요.")
        }
        var text = String(localized: "**\(folder.name)** 폴더를 안의 노트 · 폴더와 함께 옮깁니다. 같은 이름이 있으면 뒤에 번호를 붙입니다. 노트 안의 링크는 새 자리에 맞게 고칩니다.")
        let links = library.folderLinkNotice
        if links > 0 {
            text += String(localized: " 다른 폴더의 노트에서 이 폴더 안을 가리키는 링크 \(links)개도 함께 고칩니다.")
        }
        return text
    }
}

/// **어느 폴더로 옮길까** (T1). 아이폰에는 끌어다 놓을 자리가 없어 목록으로 고른다.
private struct FolderPickerView: View {
    let note: NoteSummary
    @EnvironmentObject private var library: LibraryModel
    @Environment(\.dismiss) private var dismiss

    private var current: String { Paths.directory(of: note.relativePath) }

    var body: some View {
        NavigationStack {
            PaperList {
                // **361 — 새 폴더를 만들어 그리로 옮긴다.** 같은 새 폴더 화면으로 밀어 들어간다(시트를 겹치지 않는다). 처음 골라 둘 곳은 이 노트가 든 폴더 기준.
                Section {
                    NavigationLink {
                        NewFolderForm(movingNote: note, startParent: current)
                    } label: {
                        Label {
                            Text("새 폴더 만들고 옮기기").font(.scaled(.body))
                        } icon: {
                            Image(systemName: "folder.badge.plus")
                        }
                        .foregroundStyle(Palette.accent)
                    }
                }
                Section {
                    row(name: library.folderName, path: "")
                    // 폴더 화면과 같은 두 단계 (203).
                    ForEach(library.sidebarFolders) { item in
                        row(name: item.folder.name, path: item.folder.relativePath)
                            .padding(.leading, item.depth >= 2 ? Metrics.scaledLength(20) : 0)
                    }
                } footer: {
                    Text("**\(note.title)** 을 옮깁니다. 지금 있는 폴더는 고를 수 없습니다.")
                        .font(.scaled(.caption))
                }
            }
            .navigationTitle("어느 폴더로")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("취소") { library.movingNote = nil }
                }
            }
        }
    }

    @ViewBuilder
    private func row(name: String, path: String) -> some View {
        Button {
            Task { await library.beginMove(note, to: path) }
        } label: {
            Label {
                Text(name).font(.scaled(.body))
            } icon: {
                Image(systemName: path.isEmpty ? "tray" : "folder")
            }
            .foregroundStyle(path == current ? Palette.inkFaint : Palette.ink)
        }
        .disabled(path == current)
    }
}

private struct NoteDetail: View {
    @EnvironmentObject private var library: LibraryModel
    @Environment(\.openURL) private var openURL
    /// 아이폰인가 (125). **바깥 화면의 폭**을 본다 — 아이패드의 상세 칸은 좁아도 regular 다.
    @Environment(\.rootIsCompact) private var rootIsCompact
    /// **키보드가 지금 떠 있나** (126). 초점만 보면 안 된다 — 글을 아래로 끌어 키보드를
    /// 내리면(`keyboardDismissMode = .interactive`) 편집기는 **초점을 그대로 쥐고 있어서**
    /// `키보드 내리기` 단추가 키보드도 없이 남았다 (사용자 · 빌드 38 · 1번).
    @State private var keyboardIsUp = false
    @State private var alert: String?
    /// 사진첩에서 고른 것들. 고르면 바로 읽어 **한 번에** 넣고 비운다 (77).
    @State private var pickedPhotos: [PhotosPickerItem] = []
    @State private var showsPhotoPicker = false
    @State private var showsCamera = false
    /// 문서 첨부 창 (78). 사진과 같은 길 — `assets/` 로 복사하고 링크를 넣는다.
    @State private var showsDocumentPicker = false

    var body: some View {
        Group {
            if let note = library.selectedNote {
                content(for: note)
                    // **어디서 온 노트인가** (120 · T7 의 값). 링크를 따라오면 목록에 없는
                    // 노트가 상세 칸에 뜰 수 있다 — 목록은 `assets/` 를 안 보여 주기 때문이다.
                    // 그때 한 줄로 어느 폴더의 파일인지 알린다.
                    .safeAreaInset(edge: .top, spacing: 0) { linkedOrigin }
                    // 제목은 **직접 그린다.** 기본 제목은 iOS 가 툴바 버튼 수에 따라
                    // 가운데 · 왼쪽으로 옮겨 이름마다 자리가 달랐다 (49). 늘 왼쪽 ·
                    // 한 줄 · 꼬리 `…` 로 통일한다.
                    .navigationTitle("")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        // `topBarLeading` 에 두면 iOS 26 이 뒤로 버튼 옆 작은 캡슐로 묶어
                        // `20…` 으로 눌러 버린다 (빌드 13 스크린샷). `principal` 은 가운데
                        // 칸을 통째로 받으므로, 그 안에서 왼쪽에 붙이고 남은 폭을 다 쓴다.
                        ToolbarItem(placement: .principal) {
                            HStack(spacing: 0) {
                                Text(note.title)
                                    .font(.scaledSerif(.headline))      // 317
                                    .foregroundStyle(Palette.ink)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                    // **347** — 본문 맨 위에 같은 제목이 보이는 동안은 숨기고, 제목 줄이 화면 위로 밀려나면 흐려지듯 나타난다.
                                    // 자리는 그대로 지킨다(오른쪽 단추가 움직이지 않게) — 글자만 투명하게.
                                    .opacity(library.barTitleShown ? 1 : 0)
                                    .animation(.easeInOut(duration: 0.2), value: library.barTitleShown)
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity)
                            // 글 읽어 주기는 숨겨도 노트 이름을 읽는다 — 보이는 모습만 덜어낸다.
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(note.title)
                            .accessibilityAddTraits(.isHeader)
                        }
                        toolbarContent(for: note)
                    }
            } else {
                ContentUnavailableView("노트를 고르세요", systemImage: "doc.text.magnifyingglass")
            }
        }
        .background(Palette.paper)
        // **키보드가 떠 있나** (126). UIKit 이 알려 주는 것을 그대로 받는다 — 끌어서 내린
        // 키보드도 여기서는 내려간 것으로 잡힌다. 초점(`editorHasFocus`)만으로는 못 잡는다.
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardIsUp = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
            keyboardIsUp = false
        }
        .photosPicker(isPresented: $showsPhotoPicker, selection: $pickedPhotos,
                      maxSelectionCount: 20, matching: .images)
        .onChange(of: pickedPhotos) { _, items in
            guard !items.isEmpty else { return }
            pickedPhotos = []
            Task {
                var datas: [Data] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) { datas.append(data) }
                }
                await library.insertPhotos(datas)
            }
        }
        // **문서 첨부 창** (325 — 300 의 넷째). 열 때마다 새로 만들고 지금 노트의 폴더에서 연다. 두 번째부터 iOS 가 기억한 자리(지운 폴더)로 가는
        // 것은 앱 밖의 일이라 막지 못했다 — 사용법에 푸는 길을 적었다. 까닭은 `DocumentPicker` · `docs/08-feedback.md` 325.
        .sheet(isPresented: $showsDocumentPicker) {
            DocumentPicker(start: documentPickerStart) { urls in
                Task { await library.attachDocuments(urls) }
            }
            .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraView { data in Task { await library.insertPhoto(data) } }
                .ignoresSafeArea()
        }
        // **조용히 빠뜨리지 않는다** (설계서 §7.6-4). 무엇이 없는지 보여 주고 고르게 한다.
        .alert("찾을 수 없는 첨부가 있습니다", isPresented: Binding(
            get: { library.sharePrompt != nil },
            set: { if !$0 { library.sharePrompt = nil } }),
            presenting: library.sharePrompt) { prompt in
            Button("그래도 보내기") { library.shareAnyway(prompt.package) }
            Button("취소", role: .cancel) { library.cancelShare(prompt.package) }
        } message: { prompt in
            // 앞 문장만 번역하고 파일 이름 목록은 그대로 붙인다 — `+` 로 이으면 통째로 번역을 비껴간다 (222).
            Text(String(localized: "\(prompt.package.missing.count)개를 찾을 수 없어 빼고 보냅니다.") + "\n\n"
                 + prompt.package.missing.prefix(5).joined(separator: "\n"))
        }
        .alert("찾을 수 없습니다", isPresented: Binding(
            get: { alert != nil },
            set: { if !$0 { alert = nil } })) {
            Button("확인", role: .cancel) { alert = nil }
        } message: {
            Text(alert ?? "")
        }
    }

    /// **지금 목록에 없는 노트**를 보고 있을 때의 출처 한 줄 (120 · 문구는 123).
    /// 링크를 따라왔거나 **검색으로 다른 폴더의 노트를 골랐을 때**다.
    /// 목록에 있는 노트면 `linkedNote` 가 비어 있어 아무것도 안 그린다.
    @ViewBuilder
    private var linkedOrigin: some View {
        if let linked = library.linkedNote {
            // **문구는 일어난 일이 아니라 지금 상태를 말한다** (123). 이 줄은 링크뿐 아니라
            // **검색으로 다른 폴더의 노트를 열었을 때도** 뜬다 — 오히려 그쪽이 흔하다.
            // 링크를 따라왔다고 하면 검색으로 온 사람에게는 틀린 말이 된다.
            let folder = Paths.directory(of: linked.relativePath)
            HStack(spacing: Metrics.rowSpacing) {
                Image(systemName: "folder")
                Text("지금 목록에 없는 노트입니다 — **\(folder.isEmpty ? library.folderName : folder)** 의 파일")
                Spacer(minLength: 0)
            }
            .font(.scaled(.caption))
            .foregroundStyle(Palette.inkFaint)
            .lineLimit(1)
            .padding(.horizontal, Metrics.gutter)
            .padding(.vertical, Metrics.rowSpacing)
            .frame(maxWidth: .infinity)
            .background(Palette.paperRaised)
        }
    }

    @ViewBuilder
    private func content(for note: NoteSummary) -> some View {
        if library.noteIsDownloading {
            // **화면이 가만히 있으면 이상하다** (사용자). iCloud 가 이름을 먼저 주고 내용을
            // 나중에 줄 때, 그 사이를 이 표시가 채운다. 다 오면 저절로 열린다 (86).
            VStack(spacing: Metrics.gutter) {
                ProgressView()
                Text("iCloud 에서 받는 중입니다")
                    .font(.scaled(.callout))
                    .foregroundStyle(Palette.inkFaint)
                Text(note.title)
                    .font(.scaled(.caption))
                    .foregroundStyle(Palette.inkFaint)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if library.isReading {
            // 읽기 — 표 · 코드 · 핀치 줌이 공짜다 (ADR-0004)
            // **`ignoresSafeArea` 를 쓰지 않는다.** 바깥 `NavigationSplitView` 에
            // 아래쪽 `safeAreaInset`(배너)이 걸려 있는데 안쪽에서 안전 영역을
            // 무시하면, 아이패드에서 이 뷰가 칸 밖으로 넘쳐 화면 전체를 덮었다
            // (빌드 4 스크린샷 — 사이드바 · 목록까지 사라졌다).
            NoteWebView(
                html: library.pageHTML,
                pageID: library.selectedNote?.relativePath,
                assets: library.assetProvider ?? EmptyAssetProvider(),
                onOpen: handle,
                spotRequest: library.spotRequest,
                onSpot: library.reportSpot,
                restore: library.spotToRestore,
                onRestored: library.spotRestored,
                findRequest: library.findRequest,
                onFindHandled: library.findHandled,
                titleLine: library.readingTitleLine,
                onTitleAway: { library.titleScrolledAway($0, fromReading: true) },
                onLog: library.log)
        } else {
            // 쓰기 — 라이브 편집기 L1 (ADR-0005). 원문은 그대로 두고 속성만 바뀐다.
            //
            // **세로로 쌓는다** — 편집기가 남은 높이를 갖고, 아래 두 띠는 제 높이만 갖는다.
            // 예전에는 `safeAreaInset(edge: .bottom)` 으로 얹었는데 **띠가 아래로 잘렸다**
            // (시뮬레이터 스크린샷 · 127). 키보드가 올라오면 SwiftUI 가 이 쌓기 전체를
            // 밀어 올리므로 띠는 그대로 키보드 위에 선다 — **키보드 툴바를 쓰지 않는다**
            // (CLAUDE.md §1).
            VStack(spacing: 0) {
                MarkdownEditor(
                    noteID: library.editorSession.uuidString,
                    text: library.noteText,
                    onEdit: library.noteEdited,
                    insertion: library.insertion,
                    onInserted: { library.insertion = nil },
                    // **선언 순서가 곧 인자 순서다** (`MarkdownEditor` 의 메모와 같은 자리).
                    format: library.formatRequest,
                    onFormatted: { library.formatRequest = nil },
                    onTitleLineChanged: { library.cursorOnTitleLine = $0 },
                    onFocusChanged: { library.editorHasFocus = $0 },
                    onImageLineChanged: library.cursorImageLineChanged,
                    onActiveChanged: { library.activeFormats = $0 },
                    onLinkQueryChanged: library.linkQueryChanged,
                    onPasteLinks: library.repairPastedLinks,
                    notePath: library.selectedNote?.relativePath,
                    spotRequest: library.spotRequest,
                    onSpot: library.reportSpot,
                    restore: library.spotToRestore,
                    onRestored: library.spotRestored,
                    onLog: library.log,
                    findRequest: library.findRequest,
                    onFindHandled: library.findHandled,
                    onTitleAway: { library.titleScrolledAway($0, fromReading: false) })
                // **커서가 사진 줄에 있으면 아래에 작게 띄운다** (ADR-0005 L3 후퇴판).
                cursorImageBar
                // **`>>` · `[[` 를 치면 노트 목록이 여기 뜬다** (147).
                LinkPickerBar()
                // **도구 띠는 상세 칸 안에 선다** (130, 사용자 — 아이패드에서 화면 폭
                // 전체를 가로질렀다). 아이폰도 같은 길이다 — 화면이 곧 상세 칸이다.
                FormatBar()
            }
        }
    }

    /// 커서가 사진 줄에 있을 때만 서는 띠 (117 · ADR-0005 L3 후퇴판).
    @ViewBuilder
    private var cursorImageBar: some View {
        Group {
                if let found = library.cursorImage, let image = CursorPicture.image(for: found.image) {
                    Button {
                        Task { await library.previewAttachment(found.path) }
                    } label: {
                        HStack(spacing: Metrics.rowSpacing) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: Metrics.scaledLength(44), height: Metrics.scaledLength(44))
                                .clipShape(RoundedRectangle(cornerRadius: Metrics.scaledLength(6)))
                            Text(found.path.split(separator: "/").last.map(String.init) ?? found.path)
                                .font(.scaled(.caption))
                                .foregroundStyle(Palette.inkFaint)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.scaled(.caption))
                                .foregroundStyle(Palette.inkFaint)
                        }
                        .padding(.horizontal, Metrics.gutter)
                        .padding(.vertical, Metrics.rowSpacing)
                    }
                    .buttonStyle(.plain)
                    .background(Palette.paperRaised)
                }
        }
    }

    private func handle(_ action: NoteLinkAction) {
        switch action {
        case .note(let path):
            // 노트 안의 링크 — **이것만** 자취를 쌓아 위에 *왔던 노트로* 단추가 선다 (267).
            Task { await library.open(relativePath: path, followingLink: true) }
        case .external(let url):
            openURL(url)
        case .attachment(let path):
            Task { await library.previewAttachment(path) }
        case .task(let line):
            Task { await library.toggleTask(line: line) }
        case .copyCode(let index):
            // **상자 안 글만 평문으로** (237). 클립보드는 화면 쪽 일이라 여기서 — 모델은 UIKit 을 모른다.
            if let text = library.codeText(at: index) {
                UIPasteboard.general.string = text
                library.notify(String(localized: "코드를 복사했습니다."), aboutNote: true)
            }
        case .showCode(let index):
            library.showCode(at: index)
        case .search(let text):
            // **태그를 누르면 그 태그로 찾기** (301). 찾기 칸은 하나(`searchText`) — 어디서 열지는 ⌘F 와 같은 길(`openSearch`).
            library.requestSearch(text)
        case .missing(let path):
            // 빈 경로만 띄우면 오류처럼 보인다 — 무엇이 없는지 말한다 (빌드 20 · 10번).
            alert = String(localized: "이 링크가 가리키는 파일이 폴더에 없습니다.\n\(path)\n\n링크의 경로는 노트가 있는 폴더 기준입니다.")
        }
    }

    /// 문서 첨부 창의 시작 자리 — 지금 노트가 든 폴더 (300 셋째). 노트가 없으면 iOS 에 맡긴다.
    private var documentPickerStart: URL? {
        guard let note = library.selectedNote,
              let url = library.fileURL(Paths.directory(of: note.relativePath)) else { return nil }
        return URL(fileURLWithPath: url.path, isDirectory: true)
    }

    /// **자판을 내리는 길은 하나** (98 · 300) — 위 도구 줄의 *키보드 내리기* 와 넣기 메뉴의 창들이 같이 쓴다.
    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    /// 넣기 — 사진첩 · 카메라 · 문서 (설계서 §2-4). 아이패드는 제 단추로, **아이폰은
    /// `…` 안에** 선다 (125).
    ///
    /// **창을 열기 전에 자판부터 내린다** (300, 2026-11-04 사용자 — *편집 모드에서 문서 첨부에서 다른 폴더로 이동이 안되는데*).
    /// 쓰기 화면에서 자판이 올라온 채 고르기 창을 띄우면 **자판이 창 위에 그대로 남아** 창 아래의 *최근 항목 · 둘러보기* 띠와
    /// 목록 아래쪽을 가렸다 — 다른 위치 · 위 폴더로 옮겨 갈 길이 막혔다. 읽기 화면(자판 없음)에서는 안 걸려 *편집 모드에서만* 이었다.
    /// 296 은 폴더를 *들어갈 곳* 으로 돌려놓은 것이고 이것은 다른 자리다. 넣는 자리는 편집기가 기억한 커서(`selectedRange`)라 그대로다.
    @ViewBuilder
    private var insertItems: some View {
        Button {
            dismissKeyboard()
            showsPhotoPicker = true
        } label: {
            Label("사진첩에서", systemImage: "photo.on.rectangle")
        }
        if CameraView.isAvailable {
            Button {
                dismissKeyboard()
                showsCamera = true
            } label: {
                Label("카메라로 찍기", systemImage: "camera")
            }
        }
        Button {
            dismissKeyboard()
            showsDocumentPicker = true
        } label: {
            Label("문서 첨부", systemImage: "doc.badge.plus")
        }
        // **이미 있는 파일은 사본을 만들지 않는다** (145). 제자리에 두고 링크만 넣는다 —
        // 사본이 늘면 내용이 갈라지고 어느 쪽이 진짜인지 아무도 모른다 (2026-09-18 사용자).
        Button {
            dismissKeyboard()
            library.startLinkingExistingFile()
        } label: {
            Label("이미 있는 파일 연결", systemImage: "link")
        }
    }

    @ToolbarContentBuilder
    private func toolbarContent(for note: NoteSummary) -> some ToolbarContent {
        // **아이폰에서 늘 서 있는 것은 둘뿐이다** — `읽기 ↔ 쓰기` 와 `…` (125, 사용자 —
        // 단추가 제목을 밀어냈다). 나머지는 `…` 안으로 들어가거나, **쉬는 상태가 아닐 때만**
        // 나온다. 아이패드는 3단이라 위가 넓으므로 지금 그대로 둔다.
        //
        // **저장 상태를 아주 숨기지는 않는다** (설계서 §14 — 아무 표시가 없는 것이 가장
        // 무섭다). 아이폰에서는 **쉬는 상태(`저장됨`)일 때만** 접는다. 쓰는 중이면 연필이,
        // 실패하면 빨간 삼각형이 그대로 뜬다 — 연필이 사라지는 것이 곧 저장됐다는 말이다.
        if !rootIsCompact || library.isDirty || library.saveFailed {
            ToolbarItem(placement: .topBarTrailing) {
                SaveIndicator()
            }
        }
        if !library.linkTrail.isEmpty {
            ToolbarItem(placement: .topBarLeading) {
                // **왔던 노트로** (T7). 시스템 뒤로는 그대로 목록으로 간다 — 둘은 다른 길이다.
                Button {
                    Task { await library.goBackAlongLink() }
                } label: {
                    Label("왔던 노트", systemImage: "arrow.uturn.backward")
                }
            }
        }
        if !library.isReading, library.editorHasFocus, keyboardIsUp {
            ToolbarItem(placement: .topBarTrailing) {
                // **키보드를 내리는 길** (98). 아이폰에는 `완료` 자리가 없어 한번 커서가
                // 붙으면 키보드를 못 치웠다 — 그러면 편집이 끝나는 자리(92)에도 못 닿는다.
                // **키보드 위에 도구를 달지 않는다** (CLAUDE.md) — 위 도구 줄에 세운다.
                Button {
                    dismissKeyboard()
                } label: {
                    Label("키보드 내리기", systemImage: "keyboard.chevron.compact.down")
                }
            }
        }
        if !library.isReading, !rootIsCompact {
            ToolbarItem(placement: .topBarTrailing) {
                // 사진첩 · 카메라 → assets/ → 커서 자리에 링크 (설계서 §2-4).
                Menu {
                    insertItems
                } label: {
                    Label("넣기", systemImage: "photo")
                }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                // 아이폰에서는 넣기가 여기 산다 (125). 편집 모드일 때만이다 —
                // 읽기 모드에는 커서가 없어 넣을 자리가 없다.
                if rootIsCompact, !library.isReading {
                    Section {
                        insertItems
                    } header: {
                        Text("넣기")
                    }
                }
                // **세 성격을 선으로 가른다** (메뉴 검토 1 · 2, 2026-09-22 사용자).
                // 넣기는 **본문에 더하는** 일, 살펴보기는 **보는** 일, 아래는 **노트 파일
                // 자체**를 다루는 일이다. 한 줄로 늘어서 있어서 빌드 47 · 4번에서
                // 사용자가 무슨 말인지 모르겠다고 한 항목이 이 메뉴의 것이었다.
                //
                // **안 열리는 링크 찾기는 살펴보기다** — 읽기 모드에서도 쓸 수 있어야
                // 해서 설정으로 내리지 않고 여기 두되, 제 묶음에 세운다 (146).
                Section {
                    // **노트를 연 채 찾기** (286, 2026-10-29 사용자 — *언제 어디서나 노트 내 내용을 검색할 수 있도록*). 아이폰 · 아이패드
                    // 같은 자리. 막대에 단추를 더 세우지 않는다 — 아이폰 쓰기 모드의 막대는 이미 꽉 찼다 (125). ⌘F 도 같은 시트.
                    Button {
                        library.sheet = .search
                    } label: {
                        Label("모든 노트에서 찾기", systemImage: "magnifyingglass")
                    }
                    // **노트 안에서 찾기** (304) — iOS 찾기 막대. 쓰기 화면에서는 바꾸기도 (⌘⇧F 와 같다).
                    Button {
                        library.findInNote()
                    } label: {
                        Label("노트 안에서 찾기", systemImage: "text.magnifyingglass")
                    }
                    // **머리글로 건너뛰기** (345) — 긴 노트에서 머리글 목록을 보고 그 자리로 (⌘⇧O 와 같다).
                    Button {
                        library.showHeadings()
                    } label: {
                        Label("머리글로 건너뛰기", systemImage: "list.bullet.indent")
                    }
                    // **노트 정보** (315) — 글자 · 낱말 · 문단 · 할 일 · 읽는 시간 (⌘⇧I 와 같다).
                    Button {
                        library.showNoteInfo()
                    } label: {
                        Label("노트 정보", systemImage: "info.circle")
                    }
                    Button {
                        library.showBrokenLinks()
                    } label: {
                        Label("안 열리는 링크 찾기", systemImage: "link.badge.exclamationmark")
                    }
                } header: {
                    Text("살펴보기")
                }
                Section {
                    // **줄바꿈 고치기** (287, 2026-11-01 사용자 노트) — 웹 · 다른 노트 앱에서 온 줄 구분 글자(`U+2028`) · 붙는 빈칸 들여쓰기가
                    // 있을 때만 선다. 누를 때만 파일을 고친다 (ADR-0001). 붙여 넣는 글은 붙일 때 저절로 고친다 — 이것은 이미 들어온 파일 몫이다.
                    if !library.foreignCharacters.isEmpty {
                        Button {
                            Task { await library.repairLineBreaks() }
                        } label: {
                            Label("줄바꿈 고치기", systemImage: "text.alignleft")
                        }
                    }
                    Button {
                        library.beginRename(note)
                    } label: {
                        Label("이름 바꾸기", systemImage: "pencil.line")
                    }
                    Button {
                        Task { await library.share(note) }
                    } label: {
                        Label("공유", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        library.trashing = note
                    } label: {
                        Label("지우기", systemImage: "trash")
                    }
                } header: {
                    Text("이 노트")
                }
            } label: {
                Label("더 보기", systemImage: "ellipsis.circle")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            // 위 토글: 읽기(WKWebView 완전 렌더) ↔ 쓰기(원문). 쓰기가 기본이다.
            Button {
                // 보던 자리를 물은 뒤 바꾼다 (176). 저장도 거기서 한다.
                library.toggleReading()
            } label: {
                Label(library.isReading ? String(localized: "쓰기") : String(localized: "읽기"),
                      systemImage: library.isReading ? "pencil" : "book")
            }
        }
    }

}

/// **도구 띠 단추의 모양** (231). 누르는 동안 흐려지고, 0.4초를 넘게 누르고 있으면 `onHeld` 를 부른다 (220 이름 띄우기).
private struct BarButtonStyle: ButtonStyle {
    let clock: PressClock
    let onHeld: @MainActor () -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.45 : 1)
            .onChange(of: configuration.isPressed) { _, pressed in
                clock.pressChanged(pressed, onHeld: onHeld)
            }
    }
}

/// **얼마나 오래 눌렀나** (231). 화면을 다시 그릴 일이 아니라 `@Published` 를 쓰지 않는 그냥 상자다.
/// 누르기 시작하면 0.4초를 센다. 다 세면 *길게 누름* 으로 적고 이름을 띄운다. 뗄 때 단추의 동작이 이것을 한 번 읽고 지운다.
/// 누르다 단추 밖으로 빠져 동작이 안 와도, 다음 누르기가 시작할 때 지우므로 그 다음 짧은 누르기를 먹지 않는다.
@MainActor
private final class PressClock {
    private var heldTask: Task<Void, Never>?
    private var held = false

    func pressChanged(_ pressed: Bool, onHeld: @escaping @MainActor () -> Void) {
        heldTask?.cancel()
        heldTask = nil
        guard pressed else { return }
        held = false
        heldTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard let self, !Task.isCancelled else { return }
            self.held = true
            onHeld()
        }
    }

    /// 방금 뗀 누르기가 길었나. 읽으면 지운다.
    func consumeHeld() -> Bool {
        defer { held = false }
        return held
    }
}

/// **편집 도구 띠** (127 · T13 1차, 2026-09-18 사용자 — 워드의 도구 띠처럼).
///
/// **여기 있는 것은 마크다운 표준 안쪽이 바탕이다** — 굵게 · 기울임 · 취소선 · 인용 · 표 ·
/// 들여 · 내어쓰기. 글자색 · 밑줄은 마크다운에 없어서 넣지 않았다 (로드맵 T13 검토):
/// 넣으면 **파일에 이 앱만 아는 글자를 심게 되고**, 그러면 다른 앱에서 그대로 드러난다.
/// **형광펜 `==글==` 만 예외**다 (343) — 여러 마크다운 앱이 같은 꼴로 읽는 확장이라 이 앱만 아는 글자가 아니다 (`Formatting`).
///
/// 자리는 **편집기 아래**다. 키보드가 올라오면 `safeAreaInset` 이 그 위로 밀어 올리므로
/// 엄지가 닿는 자리에 선다 — **키보드 툴바(`placement: .keyboard`)는 쓰지 않는다**
/// (CLAUDE.md §1). 좁으면 가로로 민다.
/// **타이핑으로 노트 연결하기 — 고를 목록** (147, 2026-09-18 사용자 — 아이폰 메모처럼).
///
/// `>>회의` 라고 치면 제목에 `회의` 가 든 노트가 여기 뜬다. 고르면 그 자리에 링크가 들어간다.
///
/// **키보드 툴바를 쓰지 않는다** (CLAUDE.md §1). 편집 도구 띠와 같은 자리에, 상세 칸 안에
/// 세로로 쌓아 그린다 — 겹쳐 덮다가 세 바퀴를 돈 적이 있다 (130).
private struct LinkPickerBar: View {
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        if let query = library.linkQuery, !query.text.trimmingCharacters(in: .whitespaces).isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Metrics.rowSpacing) {
                    ForEach(library.linkCandidates) { hit in
                        Button { library.pickLink(hit) } label: {
                            Text(hit.title)
                                .font(Font.scaled(.body))
                                .lineLimit(1)
                                .padding(.horizontal, Metrics.rowSpacing)
                                .padding(.vertical, Metrics.rowSpacing / 2)
                                .background(Palette.paper)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    // **없으면 만든다** (147, 사용자 — 애플 메모처럼). 지금 노트와 같은 폴더에.
                    Button { library.createNoteAndLink(named: query.text) } label: {
                        // `+` 로 이으면 번역 목록을 비껴간다 (219 · 빌드 89 에서 찾음) — 한 덩이 문구로.
                        Label(String(localized: "\(query.text) — 새 노트"), systemImage: "plus")
                            .font(Font.scaled(.body))
                            .lineLimit(1)
                            .padding(.horizontal, Metrics.rowSpacing)
                            .padding(.vertical, Metrics.rowSpacing / 2)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, Metrics.gutter)
                .padding(.vertical, Metrics.rowSpacing)
            }
            // 도구 띠와 같은 까닭으로 세로는 한 줄만 (빌드 40 에서 잘렸던 자리).
            .fixedSize(horizontal: false, vertical: true)
            .background(Palette.paperRaised)
            .overlay(alignment: .top) {
                Rectangle().fill(Palette.rule).frame(height: 0.5)
            }
        }
    }
}

/// **이미 있는 파일 연결하기** (145, 사용자 제안).
///
/// 금고 안의 노트와 첨부를 보여 주고, 고르면 **지금 노트 기준 상대 경로**로 링크를 넣는다.
/// **파일은 제자리에 그대로 둔다** — 사본을 만들면 내용이 갈라져 어느 쪽이 진짜인지
/// 아무도 모르게 된다 (2026-09-18 사용자).
///
/// 타이핑으로 부르는 `>>` · `[[` 와 **속이 같다** (147) — 넣는 부분은 `NoteLinking.link`
/// 하나뿐이고 입구만 둘이다.
/// **코드 상자 크게 보기** (237, 2026-10-11 사용자 — 상자 오른쪽 위의 두 단추). 읽기 화면은 긴 줄을 화면 폭에서 접는다(170) —
/// 여기서는 **줄을 접지 않고** 가로 · 세로로 밀어 원래 모양 그대로 본다. 글을 골라 일부만 복사할 수도 있다.
private struct CodeViewer: View {
    let block: CodeBlockText
    @Environment(\.dismiss) private var dismiss
    /// 위 복사 단추가 잠깐 *복사했습니다* 로 바뀐다 — 시트가 아래 알림 띠를 가린다.
    @State private var copied = false
    /// **줄바꿈 켜고 끄기** (239, 2026-10-11 사용자 결정 *가*). 끄면 원래 줄 모양 그대로 옆으로 밀고(코드), 켜면 화면 폭에서 접어
    /// 위아래로만 읽는다(프롬프트 · 긴 문장). **마지막에 고른 것을 기억한다.** 처음은 끔 — 크게 보기는 원래 줄 모양을 보는 곳이다
    /// (읽기 화면이 늘 접으므로 — 170).
    @AppStorage("code.wrap") private var wraps = false

    /// 상자 글의 줄들. 탭은 빈칸 넷으로 — 한 줄 글자에서 탭 폭이 들쭉날쭉하지 않게 (원문 · 복사는 그대로다).
    private var lines: [String] {
        block.text.replacingOccurrences(of: "\t", with: "    ")
            .split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    }

    var body: some View {
        NavigationStack {
            Group {
                if wraps { wrapped } else { unwrapped }
            }
            .background(Palette.paper)
            .navigationTitle(block.language.isEmpty ? String(localized: "코드") : block.language)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        wraps.toggle()
                    } label: {
                        Label(wraps ? String(localized: "줄바꿈 끄기") : String(localized: "줄바꿈 켜기"),
                              systemImage: wraps ? "arrow.left.and.right" : "arrow.turn.down.left")
                    }
                    Button {
                        UIPasteboard.general.string = block.text
                        copied = true
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(1.5))
                            copied = false
                        }
                    } label: {
                        Label(copied ? String(localized: "복사했습니다") : String(localized: "복사"),
                              systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                }
            }
        }
    }

    /// **줄바꿈 켬** — 글 하나를 화면 폭에서 접는다. 위아래로만 밀고, 글을 여러 줄에 걸쳐 고를 수 있다.
    private var wrapped: some View {
        ScrollView(.vertical) {
            Text(block.text.isEmpty ? " " : block.text)
                .font(.scaledMono(.callout))
                .foregroundStyle(Palette.ink)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Metrics.gutter)
        }
    }

    /// **줄바꿈 끔** — 원래 줄 모양 그대로 옆으로 민다.
    private var unwrapped: some View {
        ScrollView([.horizontal, .vertical]) {
            // **한 줄씩 그리고 줄마다 한 줄로 못 박는다** (237 둘째, 빌드 96 사용자 — *가로 스크롤이 필요한데 자동 줄바꿈되어서
            // 세로 스크롤만*). 글 전체를 `Text` 하나에 담고 `fixedSize` 를 걸었더니 기기에서는 화면 폭에 맞춰 접혔다.
            // `lineLimit(1)` 인 줄은 접힐 수 없고, `fixedSize` 로 제 길이를 다 가지므로 긴 줄만큼 옆으로 밀린다.
            // 글 고르기는 한 줄 안에서만 된다 — 통째로는 위 **복사** 단추가 맡는다.
            // `LazyVStack` 은 보이는 줄만 재서 밀 수 있는 폭이 스크롤마다 달라진다 — 모든 줄을 잰다.
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line.isEmpty ? " " : line)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .font(.scaledMono(.callout))
            .foregroundStyle(Palette.ink)
            .textSelection(.enabled)
            .padding(Metrics.gutter)
        }
    }
}

private struct LinkFilePicker: View {
    @EnvironmentObject private var library: LibraryModel
    @State private var filter = ""

    var body: some View {
        NavigationStack {
            Group {
                if library.isLoadingLinkableFiles {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if shown.isEmpty {
                    ContentUnavailableView("찾는 파일이 없습니다", systemImage: "doc.questionmark",
                                           description: Text("이름의 일부를 적어 보세요."))
                } else {
                    PaperList { ForEach(shown) { file in
                        Button {
                            library.linkExistingFile(file)
                        } label: {
                            VStack(alignment: .leading, spacing: Metrics.rowSpacing / 3) {
                                Text(file.name)
                                    .font(Font.scaled(.body))
                                    .foregroundStyle(Palette.ink)
                                if !file.folder.isEmpty {
                                    Text(file.folder)
                                        .font(Font.scaled(.caption))
                                        .foregroundStyle(Palette.inkFaint)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    } }
                }
            }
            .navigationTitle("이미 있는 파일 연결")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $filter, prompt: "파일 이름")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { library.sheet = nil }
                }
            }
        }
    }

    /// 이름이든 폴더든 적은 말이 들어 있으면 보여 준다.
    private var shown: [LinkableFile] {
        let needle = filter.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return library.linkableFiles }
        return library.linkableFiles.filter {
            $0.relativePath.localizedCaseInsensitiveContains(needle)
        }
    }
}

/// **노트 정보** (315, 2026-11-07 사용자 — *노트에 대한 기초 통계량을 편집모드와 읽기모드에서 볼 수 있도록 어딘가에*).
///
/// **자리는 ··· 메뉴 · ⌘⇧I** — 읽기 · 쓰기 두 화면 모두에 같은 메뉴가 있다. 늘 보이는 숫자는 두지 않는다: 아이폰 쓰기 화면의 막대 · 띠는 이미
/// 꽉 찼고(125), 글을 쓰는 동안 바뀌는 숫자는 눈을 끈다. 셈은 Core `NoteStats` (파이썬 쌍둥이 · 정답표) — **보이는 글**로 센다.
/// 지금 글(`draft` — 저장 전 것까지)로 시트를 여는 순간 한 번 센다.
/// **머리글로 건너뛰기** (345, 2026-12-04 사용자). 지금 노트의 머리글을 단계만큼 들여 늘어놓고, 누르면 시트를 닫고 그 자리로 간다.
/// 목록은 Core `NoteHeadings`(읽기 ↔ 쓰기 자리 잇기와 같은 줄 지도), 가는 길은 `LibraryModel.jump(to:)`.
private struct HeadingsSheet: View {
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        let headings = library.currentHeadings
        let shallowest = headings.map(\.level).min() ?? 1
        NavigationStack {
            PaperList {
                Section {
                    ForEach(headings) { heading in
                        Button {
                            library.jump(to: heading)
                        } label: {
                            Text(heading.title.isEmpty ? String(localized: "이름 없는 머리글") : heading.title)
                                .font(heading.level <= 2 ? .scaledSerif(.body) : .scaled(.body))
                                .foregroundStyle(heading.title.isEmpty || heading.level > 2 ? Palette.inkFaint : Palette.ink)
                                .lineLimit(2)
                                .padding(.leading, Metrics.scaledLength(14) * CGFloat(heading.level - shallowest))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } footer: {
                    if headings.isEmpty {
                        Text("이 노트에는 머리글이 없습니다. 줄 앞에 `#` 과 빈칸을 두면 머리글이 됩니다.")
                    }
                }
            }
            .navigationTitle("머리글로 건너뛰기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { library.sheet = nil }
                        .keyboardShortcut(.cancelAction)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct NoteInfoSheet: View {
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        let stats = NoteStats.of(library.currentNoteText)
        let bytes = library.currentNoteText.utf8.count
        NavigationStack {
            PaperList {
                Section {
                    row(String(localized: "글자 (공백 포함)"), stats.characters)
                    row(String(localized: "글자 (공백 빼고)"), stats.charactersNoSpaces)
                    row(String(localized: "낱말"), stats.words)
                    row(String(localized: "문단"), stats.paragraphs)
                    row(String(localized: "줄"), stats.lines)
                    LabeledContent(String(localized: "읽는 시간")) {
                        Text(stats.readingMinutes == 0 ? String(localized: "없음")
                             : String(localized: "약 \(stats.readingMinutes)분"))
                    }
                } header: {
                    Text("글")
                } footer: {
                    Text("굵게 · 제목 같은 마크다운 표시와 링크 주소는 세지 않고, 읽는 사람이 보는 글만 셉니다. 읽는 시간은 공백을 뺀 500자에 1분으로 셉니다.")
                }
                if stats.tasks > 0 {
                    Section {
                        LabeledContent(String(localized: "끝낸 일")) {
                            Text(verbatim: "\(stats.tasksDone) / \(stats.tasks)")
                        }
                    } header: {
                        Text("할 일")
                    }
                }
                Section {
                    row(String(localized: "링크"), stats.links)
                    row(String(localized: "사진 · 첨부"), stats.images)
                } header: {
                    Text("링크 · 사진")
                }
                Section {
                    if let note = library.selectedNote {
                        LabeledContent(String(localized: "고친 때")) {
                            Text(note.modifiedAt, format: .dateTime.year().month().day().hour().minute())
                        }
                        LabeledContent(String(localized: "자리")) {
                            Text(note.relativePath)
                                .lineLimit(2)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    LabeledContent(String(localized: "크기")) {
                        Text(ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))
                    }
                } header: {
                    Text("파일")
                }
            }
            .font(.scaled(.body))
            .navigationTitle("노트 정보")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { library.sheet = nil }
                        .keyboardShortcut(.cancelAction)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ title: String, _ value: Int) -> some View {
        LabeledContent(title) {
            Text(value, format: .number)
        }
    }
}

/// **안 열리는 링크 보기** (146, 사용자 제안).
///
/// 이 노트에서 가리키는 곳에 파일이 없는 링크를 **몇째 줄인지와 함께** 모아 준다.
///
/// **고치지 않는다. 보여 주기만 한다.** 앱이 본문을 고치는 자리는 둘뿐이다 — 노트를 옮길
/// 때와 붙여넣을 때, 둘 다 사람이 시킨 그 순간이고 몇 개를 고칠지 먼저 알린다.
/// 여기서 몰래 고치기 시작하면 셋째 자리가 생긴다.
private struct BrokenLinkList: View {
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        NavigationStack {
            Group {
                if library.brokenLinks.isEmpty {
                    ContentUnavailableView("안 열리는 링크가 없습니다", systemImage: "checkmark.circle",
                                           description: Text("이 노트의 링크가 모두 제 파일을 가리킵니다."))
                } else {
                    PaperList { ForEach(Array(library.brokenLinks.enumerated()), id: \.offset) { _, broken in
                        VStack(alignment: .leading, spacing: Metrics.rowSpacing / 3) {
                            Text("\(broken.line)째 줄")
                                .font(Font.scaled(.caption))
                                .foregroundStyle(Palette.inkFaint)
                            Text(broken.text)
                                .font(Font.scaled(.body))
                                .foregroundStyle(Palette.ink)
                                .lineLimit(2)
                            Text(broken.resolved.isEmpty
                                 ? String(localized: "폴더 밖을 가리킵니다") : broken.resolved)
                                .font(Font.scaled(.caption))
                                .foregroundStyle(Palette.inkFaint)
                        }
                        .padding(.vertical, Metrics.rowSpacing / 3)
                    } }
                }
            }
            .navigationTitle(library.brokenLinks.isEmpty
                             ? String(localized: "링크 살펴보기") : String(localized: "안 열리는 링크 \(library.brokenLinks.count)개"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { library.sheet = nil }
                }
            }
        }
    }
}

private struct FormatBar: View {
    /// **모델을 여기서 바로 본다.** 클로저로 넘기면 주 액터 격리가 벗겨져 Swift 6 가
    /// 막는다 — 이 화면의 다른 단추들과 같은 꼴로 둔다.
    @EnvironmentObject private var library: LibraryModel
    /// 길게 눌러 띄운 단추 이름 (220). 몇 초 뒤 저절로 걷힌다.
    @State private var shownName: String?
    @State private var hideNameTask: Task<Void, Never>?
    /// 지금 누르는 단추를 얼마나 오래 눌렀나 (231). 띠에 단추가 여럿이어도 손가락은 한 번에 하나다.
    @State private var press = PressClock()

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            // 단추가 제 둘레에 누를 자리를 넉넉히 가지므로(231 · `face`) 사이는 좁힌다 — 띠 길이는 예전과 같다.
            HStack(spacing: Metrics.scaledLength(2)) {
                button(String(localized: "굵게"), "bold", .wrap(.bold), on: library.activeFormats.bold)
                button(String(localized: "기울임"), "italic", .wrap(.italic), on: library.activeFormats.italic)
                button(String(localized: "취소선"), "strikethrough", .wrap(.strikethrough),
                       on: library.activeFormats.strikethrough)
                // **형광펜** (343, 2026-12-04 사용자 — 늘 보임). `==글==` 로 감싼다 — 표준 밖이라 못 읽는 앱에서는 `==` 가 글자로 보인다.
                button(String(localized: "형광펜"), "highlighter", .wrap(.highlight),
                       on: library.activeFormats.highlight)
                // **코드** (166, 2026-09-25 사용자 — *입력하는게 너무 불편해*). 역따옴표는
                // 아이폰 자판에서 세 번 파고 들어가야 나온다. 한 줄이면 감싸고, 여러 줄이면
                // 울타리로, 빈 줄이면 울타리를 세워 그 안에 커서를 둔다.
                button(String(localized: "코드"), "chevron.left.forwardslash.chevron.right", .code,
                       on: library.activeFormats.code)
                rule
                // **링크** (메뉴 검토 3, 2026-09-22 사용자). 띠에 굵게 · 기울임은 있는데
                // 링크가 없었다 — 메모 앱에서 링크는 굵게만큼 자주 쓴다. 누르면 지금
                // 쓰던 **파일 고르기**가 그대로 뜬다 (145) — 길을 새로 만들지 않는다.
                button(String(localized: "링크"), "link") { library.startLinkingExistingFile() }
                button(String(localized: "인용"), "text.quote", .quote, on: library.activeFormats.quote)
                button(String(localized: "표 넣기"), "tablecells", .table)
                // **날짜 · 시각 넣기** (308, 2026-11-06 사용자 — 주간 이슈처럼 한 노트에 덧붙일 때 머리표). 외장 자판은 ⌘⇧D.
                button(String(localized: "날짜 · 시각"), "calendar") { library.insertDateStamp() }
                rule
                listButton
                button(String(localized: "내어쓰기"), "decrease.indent", .shift(deeper: false))
                button(String(localized: "들여쓰기"), "increase.indent", .shift(deeper: true))
            }
            .padding(.horizontal, Metrics.gutter)
        }
        // **세로로는 딱 한 줄만 차지한다.** 가로 스크롤은 세로로도 남는 공간을 다 먹으려
        // 해서, 그냥 두면 띠 높이가 제멋대로 잡히고 **아래가 잘린다** (시뮬레이터
        // 스크린샷에서 잡혔다 — 아이콘 윗부분만 보였다).
        .fixedSize(horizontal: false, vertical: true)
        .background(Palette.paperRaised)
        .overlay(alignment: .top) {
            Rectangle().fill(Palette.rule).frame(height: 0.5)
        }
        // **길게 누른 단추의 이름** (220) — 띠 바로 위 가운데에 잠깐 띄운다. 띠 높이를 바꾸지 않으려고
        // 덧씌우기로 그리고, 말풍선의 아래 끝을 띠 위 끝에 맞춘다 (숫자로 못 박지 않는다).
        .overlay(alignment: .top) {
            if let shownName {
                Text(shownName)
                    .font(.scaled(.footnote))
                    .foregroundStyle(Palette.paper)
                    .padding(.horizontal, Metrics.gutter * 0.75)
                    .padding(.vertical, Metrics.rowSpacing)
                    .background(Capsule().fill(Palette.ink.opacity(0.85)))
                    // 322 — iOS 27 SDK 는 이 닫는 묶음을 Sendable 로 본다. 주 액터 값(`Metrics`)은 만들 때 잡아 둔다.
                    .alignmentGuide(VerticalAlignment.top) { [lift = Metrics.rowSpacing] dimensions in dimensions[.bottom] + lift }
                    .transition(.opacity)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .animation(.easeOut(duration: 0.15), value: shownName)
    }

    /// 단추 이름을 잠깐 띄운다 (220). 연달아 누르면 앞의 것을 거두고 새 이름으로 다시 센다.
    private func showName(_ name: String) {
        hideNameTask?.cancel()
        shownName = name
        hideNameTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1500))
            guard !Task.isCancelled else { return }
            shownName = nil
        }
    }

    private var rule: some View {
        Rectangle()
            .fill(Palette.rule)
            .frame(width: 0.5, height: Metrics.scaledLength(20))
            .padding(.horizontal, Metrics.scaledLength(4))
    }

    /// 글자는 안 보이고 **아이콘만** 선다 — 띠가 한 줄을 넘지 않게. 이름은 보이스오버가 읽고,
    /// **길게 누르면 띠 위에 잠깐 뜬다** (220 — 빌드 88 · 7번에서 사용자가 없는 동작을 찾았다). 길게 누른 것은
    /// 이름만 보려는 것이라 **서식은 걸지 않는다.** 목록 모양 단추(`listButton`)는 길게 누르면 메뉴가 뜬다 — 그대로 둔다.
    ///
    /// **걸려 있으면 눌린 모습**이다 (128) — 파란 칸에 흰 글자. 색만으로 가르지 않으려고
    /// 보이스오버에는 `켜짐` 을 함께 읽힌다 (색을 못 가리는 사람도 있다).
    private func button(_ name: String, _ symbol: String,
                        _ kind: LibraryModel.FormatRequest.Kind,
                        on isOn: Bool = false) -> some View {
        button(name, symbol, on: isOn) { library.format(kind) }
    }

    /// **모양은 한 자리에만 적는다.** 링크 단추를 더하면서 크기 · 색을 옆에 또 적었다가
    /// 곧 갈릴 뻔했다 (`CLAUDE.md` §1 — 같은 것을 재는 곳이 둘이면 갈린다).
    ///
    /// **다시 `Button` 이다** (231, 2026-10-09 전수 조사). 220 에서 두 손짓(누르기 · 길게 누르기)으로 바꿨더니 누르는 동안
    /// 흐려지는 모습과 아이패드 포인터가 단추에 붙는 효과가 함께 사라졌다 — `Button` 만 주는 것들이다.
    /// 이름만 보기는 단추의 모양(`BarButtonStyle`)이 **누른 시간을 재서** 맞춘다: 0.4초를 넘기면 이름을 띄우고,
    /// 뗄 때 오는 동작은 건너뛴다 (`PressClock`). 손짓을 따로 걸지 않으니 띠를 미는 것과 다투지 않는다.
    private func button(_ name: String, _ symbol: String, on isOn: Bool = false,
                        action: @escaping () -> Void) -> some View {
        Button {
            // 길게 눌러 이름을 본 것이면 서식을 걸지 않는다 (220).
            if press.consumeHeld() { return }
            action()
        } label: {
            face(name, symbol, on: isOn)
        }
        .buttonStyle(BarButtonStyle(clock: press) { showName(name) })
        .hoverEffect(.highlight)
        .accessibilityLabel(isOn ? String(localized: "\(name) 켜짐") : name)
    }

    /// 단추의 얼굴 — 일반 단추와 목록 단추(193)가 같이 쓴다.
    ///
    /// **보이는 칸은 34, 누르는 칸은 44** (231 — 손가락 권장 크기). 보이는 칸까지 키우면 눌린 모습의 파란 칸이
    /// 띠를 꽉 채워 무거워 보인다. 바깥 칸이 띠 높이가 되므로 띠의 위아래 여백은 뺐다 — 띠 높이는 예전과 거의 같다.
    private func face(_ name: String, _ symbol: String, on isOn: Bool) -> some View {
        Label(name, systemImage: symbol)
            .labelStyle(.iconOnly)
            .font(.scaled(.body))
            .frame(minWidth: Metrics.scaledLength(40),
                   minHeight: Metrics.scaledLength(34))
            .foregroundStyle(isOn ? Palette.paper : Palette.accent)
            .background {
                RoundedRectangle(cornerRadius: Metrics.scaledLength(7))
                    .fill(isOn ? Palette.accent : .clear)
            }
            .frame(minWidth: Metrics.scaledLength(44),
                   minHeight: Metrics.scaledLength(44))
            .contentShape(Rectangle())
    }

    /// **목록 모양** (193, 사용자 — *탭 누르고 숫자 형태 개요 또는 문자 형태 개요를 변경할 수 있는 버튼*).
    /// **누르면** 번호 ↔ 글머리표 (목록이 아니면 글머리표), **길게 누르면** 넷 가운데 고른다. 문자 개요(`가.`)는
    /// 마크다운 목록이 아니라 다른 앱에서 글자로 보여 넣지 않았다. 규칙은 `ListEditing.restyle`.
    private var listButton: some View {
        Menu {
            Button { library.format(.list(.bullet)) } label: { Label("글머리표", systemImage: "list.bullet") }
            Button { library.format(.list(.number)) } label: { Label("번호", systemImage: "list.number") }
            Button { library.format(.list(.checkbox)) } label: { Label("체크상자", systemImage: "checklist") }
            Button { library.format(.list(.plain)) } label: { Label("목록 해제", systemImage: "text.alignleft") }
        } label: {
            face(String(localized: "목록 모양"), "list.bullet", on: false)
        } primaryAction: {
            library.format(.list(nil))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
        .accessibilityLabel("목록 모양")
        .accessibilityHint("누르면 번호와 글머리표를 바꿉니다. 길게 누르면 모양을 고릅니다")
    }
}

/// 저장됐나 · 저장할 것이 남았나. 글자 하나로 늘 보인다.
private struct SaveIndicator: View {
    @EnvironmentObject private var library: LibraryModel

    var body: some View {
        if library.saveFailed {
            Label("저장 실패", systemImage: "exclamationmark.triangle.fill")
                .labelStyle(.iconOnly)
                .foregroundStyle(.red)
        } else if library.isDirty {
            Label("쓰는 중", systemImage: "pencil.circle")
                .labelStyle(.iconOnly)
                .foregroundStyle(Palette.inkFaint)
        } else if library.lastSaved != nil {
            Label("저장됨", systemImage: "checkmark.circle")
                .labelStyle(.iconOnly)
                .foregroundStyle(Palette.inkFaint)
        }
    }
}

/// 폴더가 아직 없을 때 쓰는 빈 제공자.
private struct EmptyAssetProvider: AssetProvider {
    func thumbnail(forRelativePath path: String, maxPixel: CGFloat) async -> Data? { nil }
    func data(forRelativePath path: String) async -> Data? { nil }
}

/// 바깥(루트) 화면이 compact 인가 — 시트가 바깥 띠를 가리는지 알려면 **시트 자신의** size class
/// 가 아니라 이것을 봐야 한다. 아이패드의 시트는 자기 폭이 compact 라 헷갈린다 (빌드 24 · 13번).
private struct RootIsCompactKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var rootIsCompact: Bool {
        get { self[RootIsCompactKey.self] }
        set { self[RootIsCompactKey.self] = newValue }
    }
}

/// 아이패드에서 **폴더 칸이 접혔나** (286) — 찾기 칸이 폴더 칸에 있으므로, 접히면 노트 목록 막대에 돋보기를 세운다.
/// `columnVisibility` 는 바깥 화면의 상태라 환경으로 내린다.
private struct FolderColumnHiddenKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var folderColumnHidden: Bool {
        get { self[FolderColumnHiddenKey.self] }
        set { self[FolderColumnHiddenKey.self] = newValue }
    }
}

/// **뒤로 가는 순간의 저장을 지킨다** (223). `beginBackgroundTask` 로 몇 초를 얻고, 저장이 끝나면 돌려준다.
/// 시간이 다 되면(시스템이 거둬 가면) 그때 돌려준다 — 돌려주지 않으면 시스템이 앱을 끈다.
@MainActor
final class BackgroundSaveHold {
    private var id: UIBackgroundTaskIdentifier = .invalid

    static func begin() -> BackgroundSaveHold {
        let hold = BackgroundSaveHold()
        hold.id = UIApplication.shared.beginBackgroundTask(withName: "save") { [weak hold] in
            MainActor.assumeIsolated { hold?.end() }
        }
        return hold
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}


/// **341** — 칸이 여럿 보일 때 도구 줄의 제목을 뺀다. `navigationTitle` 은 남는다 (접근성 · 창 이름). iOS 18 부터의 길이라 17 은 그대로 둔다.
private struct HidesTitleInSplit: ViewModifier {
    let hides: Bool

    func body(content: Content) -> some View {
        if hides {
            if #available(iOS 18.0, *) {
                content.toolbar(removing: .title)
            } else {
                content
            }
        } else {
            content
        }
    }
}

/// **커서 줄 사진을 한 번만 푼다** (354). 예전에는 화면을 그릴 때마다 `UIImage(data:)` 로 사진을 다시 풀었다
/// (커서가 사진 줄에 있는 동안 다시 그리기마다). 마지막 하나만 붙든다 — 띠에는 한 장만 선다.
@MainActor
private enum CursorPicture {
    private static var last: (data: Data, image: UIImage?)?

    static func image(for data: Data) -> UIImage? {
        if let last, last.data == data { return last.image }
        let image = UIImage(data: data)
        last = (data, image)
        return image
    }
}

/// **새 폴더** (361 · 2026-12-20 사용자 — *상위 폴더를 지정할 수 있게 화면 모양을 통일시키자. 현재 폴더 위치에 따라서*).
/// 모든 입구(폴더 화면 · 노트 목록 · 길게 눌러 *안에 폴더 만들기* · 노트 옮기기)가 이 화면 하나를 연다. 폴더 이름과 **만들 곳**을 고른다.
/// 만들 곳은 맨 위와 최상위 폴더뿐이다 — 이 앱이 만드는 폴더는 두 단계에서 멈춘다(`FolderTree.creatableDepth` · 203). 처음 골라 둘 곳은
/// 입구가 준다(`startParent` → `FolderTree.creationParent`). 옮기기에서 왔으면(`movingNote`) 만든 뒤 그 노트를 그 안으로 옮긴다 — 옮기기 화면의
/// 줄과 같은 길(`beginMove` — 링크가 있으면 묻는다).
private struct NewFolderForm: View {
    let movingNote: NoteSummary?
    let startParent: String
    @EnvironmentObject private var library: LibraryModel
    @State private var name = ""
    @State private var parent = ""
    @State private var started = false
    @State private var working = false
    @FocusState private var nameFocused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        PaperList {
            Section {
                TextField("폴더 이름", text: $name)
                    .font(.scaled(.body))
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .onSubmit { create() }
            } header: {
                Text("폴더 이름")
            }
            Section {
                parentRow(name: library.folderName, path: "")
                ForEach(library.creatableParents) { folder in
                    parentRow(name: folder.name, path: folder.relativePath)
                }
            } header: {
                Text("만들 곳")
            } footer: {
                Text(footer).font(.scaled(.caption))
            }
        }
        .navigationTitle("새 폴더")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if movingNote == nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { library.sheet = nil }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(movingNote == nil ? String(localized: "만들기") : String(localized: "만들고 옮기기")) { create() }
                    .disabled(trimmed.isEmpty || working)
            }
        }
        .onAppear {
            guard !started else { return }
            started = true
            parent = FolderTree.creationParent(for: startParent)
            nameFocused = true
        }
    }

    private var footer: String {
        let place = parent.isEmpty ? String(localized: "맨 위") : (parent.split(separator: "/").last.map(String.init) ?? parent)
        if let note = movingNote {
            return String(localized: "\(place) 에 새 폴더를 만들고 \(note.title) 을 그 안으로 옮깁니다. 폴더는 두 단계까지라 맨 위나 맨 위 폴더 안에만 만듭니다. 같은 이름이 있으면 뒤에 번호를 붙입니다.")
        }
        return String(localized: "\(place) 에 새 폴더를 만듭니다. 폴더는 두 단계까지라 맨 위나 맨 위 폴더 안에만 만듭니다. 같은 이름이 있으면 뒤에 번호를 붙입니다.")
    }

    @ViewBuilder
    private func parentRow(name: String, path: String) -> some View {
        Button {
            parent = path
        } label: {
            HStack(spacing: Metrics.rowSpacing) {
                Label {
                    Text(name).font(.scaled(.body))
                } icon: {
                    Image(systemName: path.isEmpty ? "tray" : "folder")
                }
                .foregroundStyle(Palette.ink)
                Spacer(minLength: 0)
                if parent == path {
                    Image(systemName: "checkmark")
                        .font(.scaled(.body))
                        .foregroundStyle(Palette.accent)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(parent == path ? .isSelected : [])
    }

    private func create() {
        guard !working, !trimmed.isEmpty else { return }
        working = true
        let chosenName = trimmed
        let chosenParent = parent
        let note = movingNote
        Task {
            let made = await library.createFolder(named: chosenName, in: chosenParent, opensIt: note == nil)
            working = false
            guard let made else { return }
            if let note {
                await library.beginMove(note, to: made)
            } else {
                library.sheet = nil
            }
        }
    }
}
