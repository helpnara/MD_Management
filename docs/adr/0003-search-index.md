# ADR-0003 — 검색은 SQLite FTS5 trigram, 2글자는 LIKE 폴백

**상태** 확정 (2026-09-13, 사용자 결정)

## 맥락

한글은 부분 문자열 검색이 필요하다. `노후자` 로 `노후자금` 을 찾아야 하는데, 공백
단위로 토큰을 나누는 보통의 전문 검색기는 이것을 못 한다. FTS5 의 `trigram`
토크나이저가 정확히 이 문제를 푼다.

**그런데 trigram 에는 문서에 적힌 한계가 있다: 3글자 미만의 질의에는 아무것도
반환하지 않는다.** 한국어에서 `회의` · `세금` · `일기` · `기획` 같은 2글자 검색어는
드문 것이 아니라 가장 흔하다. v0.4 설계서의 안정화 기준 S6 이 `노후자`(3글자)였던
탓에 이 구멍이 보이지 않았다.

## 결정

**FTS5 trigram 을 쓰되, 2글자 이하 질의는 FTS 를 건너뛰고 `LIKE` 로 폴백한다.**

```sql
CREATE TABLE note(
  id       INTEGER PRIMARY KEY,
  rel_path TEXT UNIQUE NOT NULL,   -- 폴더 기준 상대경로 (NFC 정규화)
  title    TEXT NOT NULL,
  mtime    INTEGER NOT NULL,       -- 초 단위, 재색인 판단
  size     INTEGER NOT NULL,
  tags     TEXT NOT NULL DEFAULT ''
);

-- external content 를 쓰지 않는다. 색인은 캐시이므로 본문 사본을 FTS 안에 둔다.
CREATE VIRTUAL TABLE note_fts USING fts5(
  rel_path UNINDEXED, title, body, tags,
  tokenize='trigram'
);
```

- **`content=` external content 를 쓰지 않는다.** v0.4 초안은 `content='note_body'` 에
  `note_body(id, body)` 를 뒀는데, FTS 가 `SELECT title, body, tags FROM note_body`
  를 실행하므로 `title` · `tags` 칼럼이 없어 재구축 · `snippet()` 시점에 실패한다.
  게다가 external content 는 트리거로 손수 동기화해야 한다. 색인이 캐시인 이상 얻을
  것이 없다.
- **질의 길이에 따른 두 경로** (`Core/Index/SearchQuery.swift` 가 순수 함수로 가른다):
  - 모든 낱말이 3글자 이상 → `note_fts MATCH ?`
  - 하나라도 2글자 이하 → 그 낱말은 `note.rel_path` 를 훑는 `body LIKE '%…%'` 폴백
  - 두 결과를 AND 로 교차한다.
- 색인 버전 번호를 파일에 적어 두고, 다르면 **통째로 지우고 다시** 만든다.
  마이그레이션을 쓰지 않는다.
- 설정에 **"색인 다시 만들기"** 버튼 — "검색이 이상해요" 를 한 바퀴에 끝낸다.
- 색인은 `Application Support` 에 둔다. **iCloud 로 보내지 않는다.**

## 버린 대안

| 대안 | 버린 이유 |
|---|---|
| trigram 만 쓰고 2글자는 포기 | `회의` 검색이 빈 결과를 낸다. 사용자는 앱이 고장 났다고 느낀다 |
| 자소 단위 2-gram 색인을 직접 만든다 | 2글자는 물론 초성 검색까지 된다. 대신 색인기가 복잡해지고 Core/App 경계 설계가 늘어 1.0 3주 일정에 부담이다. **2.0 후보** → **제목 초성은 자소 색인 없이 만들었다** (246 · 1.1.6 — `HangulInitials` 가 제목 첫소리와 견준다). 본문 초성은 여전히 후보 |
| Spotlight(`CSSearchableIndex`) 만 | 앱 안에서 즉시 검색이 안 된다 |
| GRDB · SQLite.swift | 외부 의존 하나가 심사 · 빌드 · 리눅스 테스트를 다 끌고 온다. 시스템 `libsqlite3` 를 C API 로 직접 부른다 |

## 미확인 → **모두 확인됐다** (2026-10-11 다시 봄 — 날짜 · 빌드는 `docs/roadmap.md` 가정 표가 원본이다)

- ✅ **A4** — FTS5 trigram 이 iOS 내장 SQLite 에 있는가 → 2026-09-15 빌드 25 · 14번 (`노후자` 로 `노후자금`).
- ✅ **A5** — 300개 · 20MB 첫 색인이 10초 안인가 → 2026-09-16 빌드 32 · 11번.
- ✅ **A5b** — 색인 파일 크기 (원문의 3~5배 예상) → 2026-09-16 빌드 32 · 11번 (200MB 기준 아래).
- ✅ **A5c** — 2글자 LIKE 폴백이 0.5초 안인가 → 2026-09-16 빌드 32 · 12번 (300개 · 20MB).
  **여전히 이 결정의 약점은 여기다** — 파일이 수천 개로 늘면 먼저 느려지는 자리다.

## 덧붙임 (2026-09-15) — 만들었다 (빌드 23)

`App/Search/SearchIndex.swift` 하나에 SQLite 호출을 다 모았다. 스키마는 위 그대로에 `note.first_line`
(목록 미리보기)만 더했다. 여는 순간 trigram 을 **probe** 해서(A4) 없으면 `unicode61` 로 만들고 모든 낱말을
LIKE 로 보낸다. 스니펫은 `snippet()` 대신 본문에서 **낱말이 든 첫 줄**을 스위프트로 고른다 — 한글이 안 잘린다.
색인은 `Application Support/Index/<폴더>-v1.sqlite`, 폴더를 바꾸면 다른 파일이다.

## 덧붙임 (2026-10-22) — 지금 색인

색인 판 **v4** (`Index/<폴더>-v4.sqlite` · 빌드 112 — 판이 다르면 통째로 지우고 다시 만든다). `note` 에 `first_line` · `links`
(이 노트가 가리키는 폴더 안 경로 — *이 노트를 가리키는 노트* 는 여기서 찾는다, 253). `note_fts` 의 rowid = `note.id` · 쓰기는 50개씩
트랜잭션(255) · 저장할 때는 그 노트 하나만(254). 아직 안 받은 노트가 500개를 넘으면 그것들은 제목만 색인한다(245 · `downloadLimit`).
찾는 말이 한글 자음만이면 제목 초성과도 견준다(246). 찾기 칸은 폴더 화면 맨 위에 있다 — 처음부터 모든 노트를 찾았다 (260).

## 덧붙임 (2026-12-05) — 색인 판 11

판이 v4 뒤로 여러 번 올랐다 — 노트 지도(328 · 333 · 335 · 336)의 열이 붙으며 **v7 → v10**, 본문 초성 찾기(344 · 1.1.33)로 **v11**.
v11 은 `note.initials` 열을 더했다: 머리말을 뗀 본문 **줄마다** 낱말의 첫소리(`HangulInitials.bodyInitials` · 파이썬 `body_initials` 가 기댓값).
**낱말을 넘어 잇지 않는다** — 제목(246)처럼 이으면 긴 본문에서 자음 둘셋이 아무 데나 맞는다. 찾는 말이 자음만이면 `initials LIKE ?` 로 보고,
맞은 줄을 미리보기로 보인다. 제목이 맞은 노트가 먼저다. 제목만 색인한 노트(245 · 아직 안 받은 노트)는 `''` 를 적는다.
마이그레이션은 여전히 없다 — 판이 다르면 통째로 지우고 다시 만든다 (업데이트 뒤 첫 실행이 잠깐 늦다).
