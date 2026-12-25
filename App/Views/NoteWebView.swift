import SwiftUI
import WebKit
import Core

/// 읽기 모드 — 렌더된 마크다운 (ADR-0004).
///
/// 표 · 코드 블록 · 핀치 줌 · 글자 선택 · 찾기가 전부 `WKWebView` 에서 공짜다.
/// SwiftUI 로 다시 만들지 않는다 — 지난 앱에서 핀치 줌 하나로 세 바퀴 돌았다.
struct NoteWebView: UIViewRepresentable {

    /// 완전한 HTML 문서 (`MarkdownHTML.page`).
    let html: String
    /// 어느 노트의 페이지인가. **같은 노트의 페이지가 새로 오면 보던 높이를 지킨다** (211 —
    /// 체크상자를 누르면 저장이 페이지를 다시 그린다. 그때마다 맨 위로 튀면 쓸 수 없다).
    var pageID: String? = nil
    /// 폴더 안 파일을 읽어 주는 것. 웹뷰의 `yb://` 요청이 여기로 온다.
    let assets: AssetProvider
    /// 뷰어 안에서 무언가를 탭했을 때.
    var onOpen: (NoteLinkAction) -> Void
    /// **보던 자리를 묻는다** (176). 새 값이 오면 맨 위 블록을 재서 `onSpot` 으로 답한다.
    var spotRequest: UUID? = nil
    var onSpot: @MainActor (LibraryModel.Spot?) -> Void = { _ in }
    /// 쓰기에서 넘어왔을 때 **가야 할 자리.** 페이지가 다 뜬 뒤에 간다.
    var restore: LibraryModel.SpotRestore? = nil
    var onRestored: @MainActor () -> Void = {}
    /// **노트 안에서 찾기** (304 · 314). 페이지가 다 뜬 뒤에 iOS 찾기 막대를 연다.
    var findRequest: LibraryModel.FindRequest? = nil
    var onFindHandled: @MainActor () -> Void = {}
    /// **도구 줄 제목이 본문에 되풀이되는 원문 줄** (347 · `FrontMatterParser.repeatedTitleLine`). 그 줄의 블록(`data-line`)이
    /// 화면 위로 밀려나면 `onTitleAway(true)`. `nil` 이면 늘 참 — 본문에 겹치는 제목이 없다.
    var titleLine: Int? = nil
    var onTitleAway: @MainActor (Bool) -> Void = { _ in }
    /// 최근 일에 한 줄 (347 — 도구 줄 제목이 바뀐 자리를 숫자로 남긴다).
    var onLog: @MainActor (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(onOpen: onOpen)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        // **자바스크립트를 끈다.** 남이 쓴 노트를 여는 것이 정상 경로이고,
        // 이 웹뷰는 `yb://` 로 사용자 폴더를 읽어 준다 (설계서 ADR-0004 안전).
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        configuration.setURLSchemeHandler(context.coordinator.schemeHandler,
                                          forURLScheme: MarkdownHTML.scheme)

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = Palette.paperUIColor     // 316 — 종이 (페이지가 뜨기 전에도 흰 화면이 번쩍이지 않게)
        webView.scrollView.backgroundColor = Palette.paperUIColor
        // 핀치 줌은 웹뷰가 한다.
        webView.scrollView.minimumZoomScale = 1
        webView.scrollView.maximumZoomScale = 4
        // 늘 보이는 스크롤 막대 (202) — 쓰기 화면과 같은 것.
        ScrollGaugeView.attach(to: webView.scrollView)
        // **iOS 찾기 막대** (304) — 보이는 글에서 찾아 모두 칠하고 하나씩 오간다. 읽기 화면이라 바꾸기는 없다.
        webView.isFindInteractionEnabled = true
        // 347 — 스크롤을 지켜보며 제목 블록이 밀려났는지 잰다. 웹 화면의 스크롤 대리자는 웹 화면 것이라 갈아 끼우지 않는다 (스크롤 막대와 같은 길).
        let coordinator = context.coordinator
        // 360 — **앞으로 돌아올 때 비었나 묻는다** (안전망). 웹 화면 프로세스가 끝났다는 알림이 늦거나 안 와도 다시 그린다.
        coordinator.webView = webView
        coordinator.activeObservation = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak coordinator] _ in
            MainActor.assumeIsolated { coordinator?.checkStillDrawn() }
        }
        coordinator.offsetObservation = webView.scrollView.observe(\.contentOffset, options: []) { [weak coordinator] scrollView, _ in
            MainActor.assumeIsolated { coordinator?.reportTitleAway(scrollView) }
        }
        // 크기가 바뀌어도(칸 열고 닫기 · 돌리기) 다시 잰다.
        coordinator.boundsObservation = webView.scrollView.observe(\.bounds, options: []) { [weak coordinator, weak webView] scrollView, _ in
            MainActor.assumeIsolated {
                guard let coordinator else { return }
                // 354 — **폭이 바뀌면 제목 블록을 다시 잰다.** 돌리기 · 칸 여닫기로 글이 다시 줄바꿈되면 제목 블록의 아래 끝도 달라진다 —
                // 예전에는 처음 잰 숫자로 견줘 도구 줄 제목이 엉뚱한 자리에서 나타나거나 숨었다 (347 뒤끝).
                let width = scrollView.bounds.width
                if width > 0, width != coordinator.measuredWidth, let webView {
                    coordinator.measuredWidth = width
                    if coordinator.titleBottom != nil {
                        coordinator.measureTitle(webView)
                        return
                    }
                }
                coordinator.reportTitleAway(scrollView)
            }
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onOpen = onOpen
        coordinator.onSpot = onSpot
        coordinator.onRestored = onRestored
        coordinator.onTitleAway = onTitleAway
        coordinator.onLog = onLog
        coordinator.titleLine = titleLine
        coordinator.schemeHandler.assets = assets
        if let restore, coordinator.restoredID != restore.id {
            coordinator.restoredID = restore.id
            coordinator.restoring = restore
            coordinator.restoreIfReady(webView)
        }
        if let spotRequest, coordinator.answered != spotRequest {
            coordinator.answered = spotRequest
            coordinator.reportSpot(webView)
        }
        if let findRequest, coordinator.answeredFind != findRequest.id {
            coordinator.answeredFind = findRequest.id
            coordinator.pendingFind = findRequest.kind
            let handled = onFindHandled
            DispatchQueue.main.async { handled() }   // 받아 두었다 — 모델의 말은 거둔다
        }
        defer { coordinator.findIfReady(webView) }
        guard coordinator.loadedHTML != html else { return }
        // 같은 노트를 다시 그리는 것이면 지금 높이를 붙들어 둔다 — 다 뜬 뒤 그리로 간다.
        if coordinator.loadedHTML != nil, pageID != nil, coordinator.loadedPageID == pageID {
            coordinator.keptOffset = webView.scrollView.contentOffset.y
                + webView.scrollView.adjustedContentInset.top
        } else {
            coordinator.keptOffset = nil
        }
        coordinator.loadedPageID = pageID
        coordinator.loadedHTML = html
        coordinator.isLoaded = false
        coordinator.loadCount += 1
        coordinator.titleBottom = nil           // 347 — 새 페이지에서 다시 잰다
        coordinator.lastTitleAway = nil
        // `yb://` 를 기준 주소로 삼아야 상대 주소가 우리 스킴으로 풀린다.
        webView.loadHTMLString(html, baseURL: URL(string: "\(MarkdownHTML.scheme)://note/"))
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        if let token = coordinator.activeObservation {
            NotificationCenter.default.removeObserver(token)
            coordinator.activeObservation = nil
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        /// 다시 그릴 때 쓸 웹 화면 (360).
        weak var webView: WKWebView?
        /// 앱이 앞으로 돌아올 때의 알림 (360).
        var activeObservation: NSObjectProtocol?
        let schemeHandler = NoteSchemeHandler()
        var onOpen: (NoteLinkAction) -> Void
        var loadedHTML: String?
        var loadedPageID: String?
        /// 같은 노트를 다시 그릴 때 지킬 높이 (211). 페이지 맨 위에서 잰 값.
        var keptOffset: CGFloat?
        var onSpot: @MainActor (LibraryModel.Spot?) -> Void = { _ in }
        var onRestored: @MainActor () -> Void = {}
        /// 이미 답한 물음 · 가는 중인 자리 · 페이지가 다 떴나.
        var answered: UUID?
        var restoring: LibraryModel.SpotRestore?
        var restoredID: UUID?
        var isLoaded = false
        /// 페이지를 실은 횟수 (370) — 기다린 사이 새로 실었는지 가린다.
        var loadCount = 0
        /// 찾기 (304 · 314) — 받은 말 · 페이지가 뜨면 할 일.
        var answeredFind: UUID?
        var pendingFind: LibraryModel.FindRequest.Kind?

        /// 페이지가 다 떴고 **빈 페이지가 아니면** 찾기를 한다. 노트를 열 때는 빈 페이지를 먼저 그리므로(`prepareOpen`) 그것은 건너뛴다.
        func findIfReady(_ webView: WKWebView) {
            guard let kind = pendingFind, isLoaded, !(loadedHTML ?? "").isEmpty,
                  let interaction = webView.findInteraction else { return }
            pendingFind = nil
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

        init(onOpen: @escaping (NoteLinkAction) -> Void) {
            self.onOpen = onOpen
        }

        // MARK: 도구 줄 제목 (347)

        var titleLine: Int?
        var onTitleAway: @MainActor (Bool) -> Void = { _ in }
        var offsetObservation: NSKeyValueObservation?
        var boundsObservation: NSKeyValueObservation?
        var onLog: @MainActor (String) -> Void = { _ in }
        /// 마지막으로 잰 숫자 — 바뀔 때 최근 일에 함께 적는다.
        private var measured = ""
        /// 제목 블록의 아래 끝 — 페이지 맨 위에서 잰 CSS 픽셀. 아직 못 쟀으면 `nil`.
        var titleBottom: Double?
        /// 제목 블록을 잰 폭 (354) — 이 폭이 바뀌면 다시 잰다.
        var measuredWidth: CGFloat = 0
        var lastTitleAway: Bool?

        /// 페이지가 다 뜨면 제목 블록의 아래 끝을 한 번 잰다. 블록을 못 찾거나 스크립트가 안 돌면 제목을 **늘 보인다** —
        /// 숨긴 채 남는 것보다 두 번 보이는 편이 낫다.
        func measureTitle(_ webView: WKWebView) {
            guard let line = titleLine else {
                report(away: true)
                return
            }
            let script = """
            (function(n){var e=document.querySelector('[data-line="'+n+'"]');if(!e){return -1;}\
            var r=e.getBoundingClientRect();return r.bottom+window.scrollY;})(\(line))
            """
            webView.evaluateJavaScript(script) { [weak self, weak webView] value, _ in
                guard Thread.isMainThread else { return }
                MainActor.assumeIsolated {
                    guard let self else { return }
                    let bottom = (value as? NSNumber)?.doubleValue ?? -1
                    guard bottom.isFinite, bottom >= 0 else {
                        self.titleBottom = nil
                        self.report(away: true)
                        return
                    }
                    self.titleBottom = bottom
                    if let scrollView = webView?.scrollView { self.reportTitleAway(scrollView) }
                }
            }
        }

        func reportTitleAway(_ scrollView: UIScrollView) {
            guard isLoaded, !(loadedHTML ?? "").isEmpty else { return }
            guard titleLine != nil else {
                report(away: true)
                return
            }
            guard let bottom = titleBottom else { return }      // 아직 재는 중 — 모델이 숨겨 둔 그대로
            guard scrollView.window != nil, scrollView.bounds.height > 0 else { return }
            // **화면에 보이는 자리로 견준다** (빌드 167 아이패드 — 편집기와 같은 까닭). 페이지의 세로 자리 × 확대 = 스크롤 뷰 안의 자리.
            // 제목 블록의 아래 끝과 안전 영역 위 끝(도구 줄 바로 아래)을 둘 다 창 좌표로 바꿔 본다 — 스크롤 여백에 기대지 않는다.
            let zoom = max(scrollView.zoomScale, 0.01)
            let onScreen = scrollView.convert(CGPoint(x: 0, y: CGFloat(bottom) * zoom), to: nil).y
            let top = scrollView.convert(CGPoint(x: 0, y: scrollView.bounds.minY), to: nil).y + scrollView.safeAreaInsets.top
            measured = " · 제목 아래 \(Int(onScreen)) · 보이는 위 \(Int(top))"
            report(away: onScreen <= top)
        }

        private func report(away: Bool) {
            guard away != lastTitleAway else { return }
            lastTitleAway = away
            onLog("읽기 화면 — 도구 줄 제목 \(away ? "보임" : "숨김")\(measured)")
            measured = ""
            onTitleAway(away)
        }

        // MARK: 보던 자리 (176)
        //
        // 블록마다 `data-line` 이 붙어 있다 (`LineMap.annotate`). 순번은 Core 의 블록 표와 같은
        // 문서 순서다. **노트 안의 스크립트는 여전히 끈다** — 이것은 앱이 넣는 짧은 물음이다(A17).
        // 물음이 실패하면(스크립트가 안 돌면) 스크롤 비율로 물러선다.

        /// 맨 위 블록 · 그 안의 비율 · 전체 비율. 품은 블록이 여럿이면 **가장 안쪽**(문서 순서로 마지막).
        static let measureScript = """
        (function(){var y=window.scrollY;var h=Math.max(1,document.documentElement.scrollHeight-window.innerHeight);\
        var els=document.querySelectorAll('[data-line]');var pick=-1,f=0;\
        for(var i=0;i<els.length;i++){var r=els[i].getBoundingClientRect();var top=r.top+y;\
        if(top>y+1){if(pick<0){pick=i;f=0;}break;}\
        if(r.bottom+y>y){pick=i;f=(y-top)/Math.max(1,r.height);}}\
        return pick+','+f+','+Math.min(1,Math.max(0,y/h));})()
        """

        func reportSpot(_ webView: WKWebView) {
            let fallback = ratio(of: webView.scrollView)
            guard isLoaded else {
                onSpot(LibraryModel.Spot(ratio: fallback))
                return
            }
            webView.evaluateJavaScript(Self.measureScript) { [weak self] value, _ in
                // 완료 처리는 주 스레드에서 온다 — 아니면 가정하지 않고 물러선다(400ms 뒤 비율로) (184).
                guard Thread.isMainThread else { return }
                MainActor.assumeIsolated {
                    guard let self else { return }
                    let parts = (value as? String)?.split(separator: ",").compactMap { Double($0) } ?? []
                    // `NaN` 이 오면 `Int(_:)` 가 앱을 끈다 (184).
                    guard parts.count == 3, parts.allSatisfy(\.isFinite) else {
                        self.onSpot(LibraryModel.Spot(ratio: fallback))
                        return
                    }
                    let block = Int(parts[0])
                    self.onSpot(LibraryModel.Spot(block: block >= 0 ? block : nil,
                                                  fraction: parts[1], ratio: parts[2]))
                }
            }
        }

        func restoreIfReady(_ webView: WKWebView) {
            guard isLoaded, let restoring else { return }
            let spot = restoring.spot
            self.restoring = nil
            let block = spot.block ?? -1
            let script = """
            (function(i,f,ratio){var els=document.querySelectorAll('[data-line]');var y;\
            if(i>=0&&i<els.length){var r=els[i].getBoundingClientRect();y=r.top+window.scrollY+f*r.height;}\
            else{y=ratio*Math.max(0,document.documentElement.scrollHeight-window.innerHeight);}\
            window.scrollTo(0,y);return y;})(\(block),\(spot.fraction),\(spot.ratio))
            """
            webView.evaluateJavaScript(script) { [weak self, weak webView] _, error in
                guard Thread.isMainThread else { return }
                MainActor.assumeIsolated {
                    if error != nil, let scrollView = webView?.scrollView {
                        // 스크립트가 안 돌면 비율로 (A17 이 틀린 경우).
                        let range = max(0, scrollView.contentSize.height - scrollView.bounds.height
                                        + scrollView.adjustedContentInset.bottom)
                        scrollView.setContentOffset(
                            CGPoint(x: 0, y: spot.ratio * range - scrollView.adjustedContentInset.top),
                            animated: false)
                    }
                    self?.onRestored()
                }
            }
        }

        private func ratio(of scrollView: UIScrollView) -> Double {
            let top = scrollView.contentOffset.y + scrollView.adjustedContentInset.top
            let range = scrollView.contentSize.height - scrollView.bounds.height
                + scrollView.adjustedContentInset.top + scrollView.adjustedContentInset.bottom
            guard range > 0 else { return 0 }
            return min(1, max(0, Double(top / range)))
        }

        // MARK: 웹 화면이 비었을 때 (360)

        /// **웹 화면을 그리던 프로세스가 끝났다** (360, 2026-12-14 사용자 — *다른 앱에서 작업하다 돌아오면 가장 최근에 읽은 노트의 내용이 안
        /// 보이는 경우 · 다른 노트를 눌렀다 다시 고르면 나타난다*). 앱이 뒤로 가 있는 동안 iOS 가 메모리를 정리하며 이 프로세스를 끝내면 웹 화면이 빈다.
        /// 예전에는 이 알림을 받지 않았고, 갱신은 *같은 HTML 이면 다시 싣지 않는다* 라 빈 채로 남았다. 들고 있는 페이지를 그 자리에서 다시 싣는다.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            reloadAfterLoss(webView, why: "웹 화면 프로세스가 끝남")
        }

        /// 앞으로 돌아왔을 때 페이지가 그려져 있나 묻는다 — 비었거나 대답이 없으면 다시 싣는다 (안전망).
        func checkStillDrawn() {
            guard let webView, let html = loadedHTML, !html.isEmpty else { return }
            // 370 — **그리다 만 채로 돌아왔다.** 뒤에 있는 동안 다시 그리던 것이 끝나지 못하면 `isLoaded` 가 거짓이라 예전에는 그냥 지나쳤다.
            // 막 그리는 중일 수도 있으니 5초를 기다려, 그동안 다 뜨지도 새로 싣지도 않았을 때만 다시 싣는다.
            guard isLoaded else {
                let waiting = loadCount
                Task { [weak self, weak webView] in
                    try? await Task.sleep(for: .seconds(5))
                    guard let self, let webView, !self.isLoaded, self.loadCount == waiting else { return }
                    self.reloadAfterLoss(webView, why: "돌아온 뒤에도 다 그려지지 않음")
                }
                return
            }
            webView.evaluateJavaScript("document.body ? document.body.childElementCount : 0") { [weak self, weak webView] value, error in
                guard Thread.isMainThread else { return }
                MainActor.assumeIsolated {
                    guard let self, let webView else { return }
                    let count = (value as? NSNumber)?.intValue ?? 0
                    guard error != nil || count == 0 else { return }
                    self.reloadAfterLoss(webView, why: "앞으로 돌아와 보니 비어 있음")
                }
            }
        }

        private func reloadAfterLoss(_ webView: WKWebView, why: String) {
            guard let html = loadedHTML, !html.isEmpty else { return }
            onLog("읽기 화면을 다시 그림 — \(why)")      // 최근 일 — 고친 뒤에도 생기면 기록으로 본다
            let top = webView.scrollView.contentOffset.y + webView.scrollView.adjustedContentInset.top
            keptOffset = top > 0 ? top : keptOffset   // 보던 높이로 돌아간다 (다 뜬 뒤 `didFinish` 가). 그리다 만 것이면 붙들어 둔 높이 그대로 (370)
            isLoaded = false
            loadCount += 1
            titleBottom = nil
            lastTitleAway = nil
            webView.loadHTMLString(html, baseURL: URL(string: "\(MarkdownHTML.scheme)://note/"))
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoaded = true
            findIfReady(webView)
            if !(loadedHTML ?? "").isEmpty { measureTitle(webView) }     // 347
            // 쓰기에서 넘어온 자리가 있으면 그것이 먼저다.
            if restoring != nil {
                keptOffset = nil
                restoreIfReady(webView)
            } else if let kept = keptOffset {
                keptOffset = nil
                keepOffset(kept, in: webView)
            }
        }

        /// 다시 그린 페이지를 **보던 높이로** 되돌린다 (211). 스크립트가 안 돌면 스크롤 뷰로 직접.
        private func keepOffset(_ y: CGFloat, in webView: WKWebView) {
            let value = Double(y)
            guard value.isFinite else { return }
            webView.evaluateJavaScript("window.scrollTo(0,\(value));") { [weak webView] _, error in
                guard Thread.isMainThread else { return }
                MainActor.assumeIsolated {
                    guard error != nil, let scrollView = webView?.scrollView else { return }
                    scrollView.setContentOffset(
                        CGPoint(x: 0, y: y - scrollView.adjustedContentInset.top), animated: false)
                }
            }
        }

        /// **`async` 판으로 쓴다.** 클로저를 받는 판은 Xcode 26.6 의 WebKit 에서 클로저 타입이
        /// `@MainActor @Sendable` 로 바뀌어, 우리 메서드가 "거의 맞지만 다른" 것으로 취급돼
        /// **호출되지 않았다** (컴파일 경고 하나뿐이었다). 그러면 링크를 가로채지 못해 웹뷰가
        /// `.md` 원문을 문자 집합 없이 열어 한글이 깨지고, 없는 파일은 빈 화면이 됐다
        /// (빌드 24 · 11 · 12번, 빌드 20 · 10 · 11번도 같은 원인). `async` 판은 서명이 하나뿐이다.
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            // 첫 로드(loadHTMLString)는 그대로 통과시킨다.
            guard navigationAction.navigationType == .linkActivated,
                  let url = navigationAction.request.url else {
                return .allow
            }
            onOpen(NoteLinkAction(url: url))
            return .cancel
        }
    }
}

/// 뷰어에서 탭한 것이 무엇인가.
enum NoteLinkAction {
    /// 폴더 안의 다른 노트 — 앱 안에서 연다.
    case note(String)
    /// 폴더 안의 다른 첨부 — QuickLook.
    case attachment(String)
    /// 바깥 주소 — Safari.
    case external(URL)
    /// 참조했는데 없는 것 — 알린다.
    case missing(String)
    /// 체크상자 — 그 줄의 `[ ]` · `[x]` 를 뒤집는다 (211). 줄 번호는 `LineMap` 과 같다.
    case task(Int)
    /// 코드 상자의 **복사** (237) — 번호는 `RenderedNote.codeBlocks` 의 자리다.
    case copyCode(Int)
    /// 코드 상자의 **크게 보기** (237).
    case showCode(Int)
    /// **태그로 찾기** (301) — `yb://search/<글>`. 찾기 칸에 그 글을 넣는다.
    case search(String)

    init(url: URL) {
        guard url.scheme == MarkdownHTML.scheme else {
            self = .external(url)
            return
        }
        let path = MarkdownHTML.relativePath(fromURLPath: url.path)
        switch url.host {
        case "search":
            self = .search(path)
        case "missing":
            self = .missing(path)
        case "task":
            // `MarkdownHTML.linkTasks` 가 만든 `yb://task/<줄>`.
            if let line = Int(path) {
                self = .task(line)
            } else {
                self = .missing(path)
            }
        case "copy", "code":
            // `MarkdownHTML.decorateCodeBlocks` 가 만든 `yb://copy/<번호>` · `yb://code/<번호>` (237).
            if let index = Int(path) {
                self = url.host == "copy" ? .copyCode(index) : .showCode(index)
            } else {
                self = .missing(path)
            }
        case "note":
            // **`.md` 는 어디에 있든 노트로 연다** (T7, 사용자 요청 — 메모 앱의 메모 간 링크처럼).
            // 빌드 26 까지는 `assets/` 안의 것만 미리보기로 물러섰다. 노트로 열면 보고 있는
            // 폴더가 `assets` 로 끌려갔기 때문이다 (빌드 24 · 17번). 이제 **링크로 여는 길은
            // 폴더를 안 건드린다** — 그 제약이 없어졌다.
            self = Paths.isNoteFile(path) ? .note(path) : .attachment(path)
        default:
            self = .missing(path)
        }
    }
}
