import AppIntents
import SwiftUI

/// **단축어** (346, 2026-12-04 사용자 — 1.1.33 에 더할 기능으로 골랐다). `단축어` 앱 · Siri · 동작 버튼 · 잠금 화면에서
/// **새 노트**와 **마지막 노트 열기**를 부른다. 둘 다 앱을 앞으로 띄운 뒤 앱 안의 같은 길(⌘N · 마지막 노트로 열기 302)로 간다 —
/// 단축어만의 노트 만들기 · 열기를 따로 두지 않는다 (CLAUDE.md §1 — 값의 출입구는 하나).
///
/// 단축어는 앱이 꺼져 있을 때도 온다 — 그때는 폴더가 서기 전이다. 그래서 **우체통**(`ShortcutInbox`)에 넣고, 화면(`RootView`)이 꺼내
/// 모델에 건네면 모델은 폴더가 설 때까지 붙들고 있다가 한다 (`파일` 앱이 건넨 파일과 같은 꼴 — `pendingOpen`).
@MainActor
final class ShortcutInbox: ObservableObject {
    static let shared = ShortcutInbox()
    @Published var pending: LibraryModel.ShortcutRequest?
}

struct NewNoteIntent: AppIntent {
    static let title: LocalizedStringResource = "새 노트"
    static let description = IntentDescription("느린 여백 을 열고 지금 폴더에 새 노트를 만듭니다.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.pending = .newNote
        return .result()
    }
}

struct OpenLastNoteIntent: AppIntent {
    static let title: LocalizedStringResource = "마지막 노트 열기"
    static let description = IntentDescription("느린 여백 을 열고 마지막으로 보던 노트를 엽니다.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.pending = .lastNote
        return .result()
    }
}

/// 앱을 깔면 `단축어` 앱에 저절로 서는 둘. 말(Siri)에는 앱 이름이 꼭 들어가야 한다.
struct NoteShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: NewNoteIntent(),
                    phrases: ["\(.applicationName) 새 노트", "\(.applicationName)에 새 노트 만들기"],
                    shortTitle: "새 노트",
                    systemImageName: "square.and.pencil")
        AppShortcut(intent: OpenLastNoteIntent(),
                    phrases: ["\(.applicationName) 마지막 노트", "\(.applicationName) 마지막 노트 열기"],
                    shortTitle: "마지막 노트 열기",
                    systemImageName: "clock.arrow.circlepath")
    }
}
