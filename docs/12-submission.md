---
title: 심사 제출 절차서
updated: 2026-10-22
---

# 심사 제출 절차서

**이 문서는 손으로 따라 하는 순서다.** App Store Connect 는 웹이라 내가 못 만진다 —
값은 여기 다 적어 두었으니 **붙여넣기만** 하면 된다.

**스크린샷은 CI 가 찍는다** (`store-shots.yml` · `docs/11-store-screenshots.md` 1.1.4 · 1.1.8 · 1.1.11 · 1.1.12 절).

---

## 0. 지금 상태 (2026-12-27 — **1.1.40 (빌드 180 · 367 개요의 드문 모양 · 371 사진 검사) 승인 · 배포 2026-12-28 · `main` = 1.1.40** · **1.1.39 (빌드 179 · 362 ~ 366 개요 · 369 · 370 읽기 화면) 승인 · 배포 2026-12-27 · `main` = 1.1.39** · **1.1.38 (빌드 177 · 361 새 폴더 화면) 승인 · 배포 2026-12-21 · `main` = 1.1.38** · **1.1.37 (빌드 176 · 359 ↑↓ · 360 읽기 화면) 승인 · 배포 2026-12-16 · `main` = 1.1.37** · **1.1.36 (빌드 174 · 아이콘 둥근 창 판) 승인 · 배포 2026-12-14 · `main` = 1.1.36** · **1.1.35 (빌드 171 · 349 ~ 356) 승인 · 배포 2026-12-13 · `main` = 1.1.35** · **1.1.34 (빌드 168 · 347 제목 한 번만 · 348 아이패드 글줄 폭) 승인 · 배포 2026-12-11 · `main` = 1.1.34** · **1.1.33 (빌드 166 · 형광펜 · 본문 초성 · 머리글 · 단축어) 승인 · 배포 2026-12-05 · `main` = 1.1.33** · **1.1.32 (빌드 163 · 마지막 노트 한 번에) 승인 · 배포 2026-12-03 · `main` = 1.1.32** · **1.1.29 (빌드 160 · 노트 지도) 승인 · 배포 · `main` = 1.1.29** · **1.1.30 (빌드 161) 승인 · 배포 · `main` = 1.1.30** · **1.1.31 (빌드 162) 승인 · 배포 · `main` = 1.1.31** · **1.1.28 (빌드 156 · 제목 앞 주석) 승인 · 배포 · `main` = 1.1.28** · **1.1.27 (빌드 155 · iOS 27 SDK) 승인 · 배포** · **1.1.26 (빌드 152 · 디자인 묶음) 승인 · 배포 · 스토어 그림 모두 새로 · `main` = 1.1.26** · **1.1.25 (빌드 151) 승인 · 배포 · 설명 두 문장** · 1.1.24 (빌드 150) 배포 · 1.1.23 (빌드 147) 배포 · 1.1.22 (빌드 145) 배포 (1.1.21 거둠) · 1.1.19 (빌드 134) 배포 · 1.1.18 (빌드 133) 배포 · 1.1.21 · 1.1.17 · 1.1.13 건너뜀 · 한국어 + 영어(Slow Margin) · `main` = 1.1.23)

| | |
|---|---|
| 번들 ID | `com.helpnara.markdown` |
| 출시된 판 | **1.1.33** (빌드 166 · 2026-12-05 배포 — 형광펜 · 자음으로 본문 찾기 · 머리글로 건너뛰기 · 단축어 · 새 앱 아이콘) — 한국어 · 영어. 그 앞 1.1.32 (빌드 163 · 앱을 열면 마지막 노트가 한 번에) · 1.1.31 (빌드 162 · 노트 지도 주제어 중심) · 1.1.30 (빌드 161 · 노트 지도 덜어내기 · 사람 구역) · 1.1.29 (빌드 160 · 노트 지도) · 1.1.28 (빌드 156 · 제목 앞 주석) · 1.1.27 (빌드 155 · Xcode 27 첫 판) · 1.1.26 (빌드 152 · 디자인 묶음) · 1.1.25 (빌드 151) · 1.1.24 (빌드 150) · 1.1.23 (빌드 147) · 1.1.22 (빌드 145) · 1.1.19 (빌드 134) · 1.1.18 (빌드 133) · 1.1.16 (빌드 123) · 1.1.15 (빌드 122). 1.1.13 · 1.1.17 · 1.1.21 은 내지 않고 건너뜀 (1.1.21 은 심사 중 거둠 — 1.1.22 에 합쳐 냈다) |
| 빌드 번호 | **CI 실행 번호와 같다** (`testflight.yml` 이 `github.run_number` 를 넣는다) — 심사에 낼 빌드를 확인 목록 0번의 판으로 고른다 |
| 처리방침 · 지원 | 한국어 `/privacy/` · 영어 `/en/privacy/` (열리는 것 확인 — 2026-09-24 · 2026-10-07) |
| 스크린샷 | 두 언어 같은 짜임 — 아이폰 6.1" · 6.5" · 6.9" 다섯 장씩 · 아이패드 13" 세로 다섯 장 (글귀 · CI 촬영 · `docs/store/screenshots/{ko,en}/`). 아이패드 5번(찾기)은 1.1.12 에서 갈았다 · 아이폰 미리보기 영상 두 언어 |
| 첫 심사 | 2026-09-26 제출 → 2.1 정보 요청 → 답장 · 녹화 → 2026-09-28 승인 (§5) |

---

## 1. 붙여넣을 값

**붙여넣을 값은 여기 한 곳에만 있다.** `docs/10-concept-review.md` §5 는 **왜 그렇게
골랐나**를 적어 둔 곳이고, 글자는 여기 것이 원본이다.

**글자 수를 문서에 적지 않는다.** `python3 Tools/store/count.py` 가 이 문서를 읽어 센다.

### 이름

```
느린 여백
```

### 부제

```
글이 파일로 남는 마크다운 노트 · 메모
```

### 프로모션 텍스트

심사 없이 나중에 바꿀 수 있다.

```
글은 앱이 아니라 당신의 아이클라우드 폴더에 마크다운 파일로 남습니다. 앱을 지워도, 다른 앱으로 옮겨도 그 자리에 있습니다.
```

### 키워드

```
markdown,md,메모장,기록,일기,글쓰기,아이클라우드,icloud,에디터,텍스트,체크리스트,할일,태그,링크,스크랩,모음,위키,백링크,문서,다이어리,저널,정리,오프라인
```

### 설명

> **1.1.29 에서 보강했다** (2026-11-26 사용자 — 노트 지도 절을 *찾기* 앞에 더할까 물었더니 *더한다*). 새 절 *요즘 무엇을 썼나* 두 줄 · 영어 *What you've been writing about* 도 같이.
> **1.1.25 에서 보강했다** (2026-11-07 사용자 — *두 문장 넣기*). 찾기 절에 노트 안에서 찾기(304) · 쓰는 동안 절에 노트 정보(315) 한 문장씩 · 영어도 같이. 그 앞:
> **1.1.24 에서 보강했다** (2026-11-07 사용자 — 아래 *다음 판 보강 후보* 를 물었더니 *모두 넣기*). 쓰는 동안 절에 날짜 · 시각 단추(308) · 마지막 노트로(302) ·
> 새 절 *옮겨 오기*(289) · 찾기 절에 태그 누르기(301) · 새 절 *지워도 돌아옵니다*(292) · 아이패드 절의 *하드웨어 키보드 단축키* 를 외장 자판 · 단축키 화면(309 · 313)으로.
> PDF 첫 쪽 카드(295)는 다른 앱에서 옮겨 온 `![](…pdf)` 에만 해당하는 드문 경우라 뺐다. 영어 설명도 같이.
> **1.1.12 에서 보강했다** (2026-10-22 — 찾기 문단에 최근 고친 노트(261) 한 줄 · 영어 설명도). 그 앞:
> **1.1.10 에서 보강했다** (2026-10-19 — 1.1.6 의 제목 초성 찾기(246) · 1.1.10 의 지도 장소 붙여넣기(252) 한 줄씩). 그 앞:
> **1.0.7 에서 보강했다** (2026-10-06 · 2026-10-03 사용자 — *누락된 추가 기능 설명은 다음 버전할때 포함시키자*): 1.0.6 의 새 기능 셋 —
> 읽기 화면에서 체크상자 누르기(211) · 이 노트를 가리키는 노트(212) · 다른 앱의 공유 메뉴로 보내기(213). 글자 수는 `Tools/store/count.py` 로.
> 설명은 **새 판을 낼 때만** 고칠 수 있다 — 1.0.7 판 화면의 설명 칸에 이 울타리 전체를 다시 붙인다.

```
글은 파일로 남습니다.

느린 여백은 아이클라우드 폴더의 마크다운(.md) 파일을 그대로 열어 읽고 고칩니다.
앱 안에 따로 담아 두지 않습니다. 그래서 앱을 지워도, 다른 앱으로 옮겨도, 몇 년 뒤에
열어도 글은 그 자리에 있습니다.

파일 앱에서도 맥에서도 같은 파일이 보입니다. 이미 마크다운을 모아 둔 폴더가 있다면
그대로 열 수 있습니다.

— 쓰는 동안 원문과 싸우지 않습니다

커서가 있는 줄만 마크다운 원문으로 보이고, 나머지는 읽는 모습 그대로입니다.
편집과 미리보기를 오갈 일이 없습니다.

아래 띠에 굵게 · 기울임 · 취소선 · 링크 · 인용 · 표 · 들여쓰기가 있습니다.
목록에서 줄바꿈을 하면 다음 항목이 따라오고, 탭으로 단계를 넣고 뺍니다.
띠의 달력 단추는 지금 날짜와 시각을 한 줄 넣습니다.

설정에서 켜 두면 앱을 열 때 마지막으로 보던 노트로 바로 갑니다.
··· 메뉴의 노트 정보에서 글자 · 낱말 · 문단 · 할 일 · 읽는 시간을 봅니다.

읽기 화면에서는 체크상자를 눌러 바로 켜고 끕니다. 쓰기 화면으로 넘어가지 않아도
노트 파일에 저장됩니다.

— 사진과 첨부도 그 자리에

사진첩이나 카메라에서 넣으면 노트 옆 assets 폴더에 들어가고 본문에 링크가 섭니다.
PDF 같은 문서도 붙일 수 있고, 눌러서 바로 봅니다.

— 노트끼리 잇습니다

[[ 를 치면 제목으로 노트를 찾아 목록을 보여 줍니다. 고르면 링크가 걸리고,
없는 제목이면 새 노트를 만들어 잇습니다. 파일에는 표준 마크다운 링크만 남습니다.

읽기 화면 맨 아래에는 이 노트를 가리키는 노트가 모여 있어, 누르면 그 노트로 갑니다.

안 열리는 링크를 한 번에 모아 보는 자리도 있습니다.

— 붙여넣으면 알아서 맞춥니다

웹 주소를 붙이면 링크가 되고, 표를 복사해 오면 마크다운 표가 됩니다.
이미 번호를 쳐 둔 줄에 목록을 붙여도 번호가 겹치지 않습니다.
지도 앱에서 복사한 장소는 장소 이름 링크와 주소 한 줄이 됩니다.

— 다른 앱에서 보내기

다른 앱의 공유 메뉴에서 느린 여백을 고르면 글 · 웹 주소 · 사진을 보낼 수 있습니다.
앱을 열면 받은 글 폴더에 새 노트로 들어갑니다.

— 옮겨 오기

다른 노트 앱이 마크다운으로 내보낸 폴더를 설정 → 폴더에서 가져옵니다.
노트는 한 폴더에 나란히, 사진은 그 폴더의 assets 로 모으고 링크를 맞춥니다.
고른 폴더는 그대로 둡니다.

— 요즘 무엇을 썼나

폴더 화면의 노트 지도는 4주 · 3개월 · 1년 동안 고친 노트에 자주 쓴 말과 구절을 막대로 보여 줍니다.
말을 누르면 함께 나온 말이 작은 관계도로, 그 말이 든 노트가 아래에 모입니다.

— 찾기

본문과 제목을 한 번에 찾습니다. 두 글자부터 됩니다.
제목은 초성으로도 찾습니다. ㅎㅇㄹ 만 쳐도 회의록이 나옵니다.
폴더 화면의 찾기 칸을 누르면 최근에 고친 노트 열 개가 먼저 보입니다.
읽기 화면의 #태그를 누르면 그 태그가 든 노트를 찾습니다.
노트 안에서 찾기는 지금 노트의 낱말을 모두 칠해 하나씩 오가고, 쓰기 화면에서는 바꾸기도 합니다.

— 지워도 돌아옵니다

지운 노트와 폴더는 폴더 안 휴지통으로 옮겨져 설정에서 되돌릴 수 있습니다.
영구 삭제는 한 번 더 묻습니다.

— 계정이 없습니다

회원가입이 없습니다. 서버가 없습니다. 광고도 추적도 없습니다.
쓰신 글은 기기와 당신의 아이클라우드에만 있고, 만든 사람도 볼 수 없습니다.

— 아이폰과 아이패드

같은 앱 하나입니다. 아이패드에서는 폴더 · 목록 · 노트가 한 화면에 나란히 섭니다.
외장 자판으로 노트를 오가고 서식을 넣습니다. 단축키는 설정 → 도움 → 단축키에 모여 있습니다.
```

> ✅ **1.1.24 에 넣었다** (2026-11-07 — PDF 카드만 뺌). **설명에 아직 없는 기능 — 다음 판 보강 후보** (2026-11-05 전수 조사). 설명은 판을 낼 때만 바뀐다 — 다음 제출 때 아래 절 둘을 *찾기* 앞에 넣을지 사용자에게 묻는다. 다른 앱 이름은 쓰지 않는다 (CLAUDE §6).
>
> - **내보낸 폴더 가져오기** (289 · 1.1.21~22) — `— 옮겨 오기` / *다른 노트 앱이 마크다운으로 내보낸 폴더를 설정 → 폴더에서 가져옵니다. 노트는 한 폴더에 나란히, 사진은 그 폴더의 assets 로 모으고 링크를 맞춥니다. 고른 폴더는 그대로 둡니다.*
> - **지운 것은 휴지통에서 되돌리기 · 폴더째도** (292 · 휴지통 편) · **노트를 옮기면 그 노트만 쓰는 사진도 같이** (291) — `— 지워도 돌아옵니다` / *지운 노트와 폴더는 폴더 안 휴지통으로 옮겨져 설정에서 되돌릴 수 있습니다. 영구 삭제는 한 번 더 묻습니다.*
> - **사진처럼 넣은 PDF 는 첫 쪽이 보이고, 다른 첨부는 이름 카드** (295) — 기존 *사진 · 첨부* 줄 뒤에 한 문장.
> - 1.1.23 의 문서 첨부 창 고침(300)은 고친 것이라 설명에 넣지 않는다.

> **`>>` 를 뺐다** (2026-09-24 · 160). 줄 맨 앞의 `>>` 는 **인용**이라 목록이 안 뜬다 —
> 정한 대로다. 그런데 설명에 `>>` 라고 적어 두면 **심사자가 줄 맨 앞에서 쳐 보고
> 안 된다고 볼 수 있다.** `[[` 는 어디서든 되므로 그것만 적는다.
> 사용자 본인도 같은 자리에서 헷갈렸다 — **설명이 그 헷갈림을 심사자에게 물려주면 안 된다.**

### 지원 URL · 개인정보 처리방침 URL

```
https://helpnara.github.io/MD_Management/privacy/
```

> ✅ **열리는 것을 확인했다** (2026-09-24 사용자 — *열어봤는데 잘 보여*). 가정 표의 **A16**.
> 여기서는 GitHub Pages 를 원리적으로 못 연다 (`CLAUDE.md` §2 — 2026-09-13 실측
> `connect_rejected`). **사람만 닫을 수 있는 칸이었고, 닫혔다.**
>
> 지원 URL 은 처리방침과 같은 주소를 써도 되지만, **연락 방법이 있는 편**이 낫다.

### 지원 메일

✅ **App Store Connect 에 넣었다** (2026-09-24 · §4 9번). 저장소가 public 이라 여기 안 적는다.

> ✅ 처리방침 페이지(지원 URL 과 같은 주소)의 `문의` 칸은 **게시할 때 저장소 변수 `SUPPORT_EMAIL` 로 채운다.**
> 2026-09-27 까지 `support@example.com` 자리표시자였다 — 고쳐서 게시했고 사용자가 페이지에서 확인했다 (**171** 🟢).

## 1-영어. 영어 칸 (219 · 1.1)

> **2026-10-07 사용자 결정** — 영어 이름 **Slow Margin** (앱 스토어에 같은 이름이 없는 것을 사용자가 확인). 문구는 세션이 쓰고 다듬어 바로 싣는다
> (사용자 — *너가 나보다 영어 실력이 좋을테니 … 검토해주고, 앱에 반영하면 될 것 같아*). 한국어 칸과 **같은 것만** 말한다 — 없는 기능을 팔지 않는다 (§6).
> App Store Connect → 앱 정보 → 오른쪽 위 언어에서 **English (U.S.)** 를 더하면 칸이 하나 더 생긴다. 한국어 칸은 그대로 둔다.
> 글자 수는 `python3 Tools/store/count.py` 가 이 칸들도 센다. 다른 앱 이름은 쓰지 않는다 (애플의 `Files` · 맥은 한국어 칸에도 쓴 말이다).

### 1.1 제출 순서 — 영어 칸 더하기 (2026-10-07 사용자 — *빌드 하고 심사 제출하자*)

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1` (한국어 칸은 지난 판에서 따라온다)
2. 한국어 칸: *이 버전의 새로운 기능* 에 §6 아래 울타리를 붙인다 · **빌드** 칸에서 **92** 를 고른다 (91 은 새 아이콘 전 — 고르지 않는다)
3. 오른쪽 위 언어 메뉴 → **English (U.S.)** 더하기 → 아래 *Name* ~ *What’s New* 를 칸마다 붙인다
   - **앱 정보** 쪽(이름 · 부제 · 개인정보 처리방침 URL)과 **버전** 쪽(프로모션 · 설명 · 키워드 · 지원 URL · 새로운 기능 · 스크린샷)이 다른 화면이다 — 둘 다 English 로 바꿔 채운다
   - 개인정보 처리방침 URL · 지원 URL 은 영어 쪽 주소 (아래)
   - **언어 더하기 자세히** (2026-10-08 사용자 질문). 언어 메뉴는 왼쪽 목록이 아니라 **화면 오른쪽 위**, 페이지 제목 줄 끝의 `한국어 ▾` 다.
     ① 왼쪽 **앱 정보** → 오른쪽 위 `한국어 ▾` → 목록에서 **English (U.S.)** → 빈 영어 칸이 열린다: 이름 · 부제 · 개인정보 처리방침 URL → **저장**.
     ② 왼쪽 **iOS 앱 1.1** → 오른쪽 위 언어 메뉴를 **English (U.S.)** 로 바꾼다 (①에서 더했으므로 목록에 있다) → 스크린샷 · 프로모션 · 설명 · 키워드 · 지원 URL · 새로운 기능 → **저장**.
     기본 언어(한국어)는 바꾸지 않는다 — 한국어 칸은 그대로다. 메뉴로 언어를 오가며 칸이 빠졌는지 본다. **칸 이름 · 자리는 콘솔이 바뀌면 조금 다를 수 있다** (여기서 콘솔을 못 본다).
4. **영어 스크린샷.** 영어 칸에 안 올리면 **한국어 스크린샷이 그대로 보인다.** 영어 견본 노트 `docs/samples/en/` 으로 한국어 때와 같은 차례로 찍는다
   (`docs/samples/README.md` — 이 앱만 English 로 바꾸고 견본 폴더를 골라 찍기 · 아이폰 3장 · 아이패드 4장 · `Tools/store/fit.py` 로 칸 크기)
5. 출시 방식 **자동** · 단계적 출시 끔 (§6) → **심사에 제출**

### 1.1.40 제출 순서 — 빌드 180 (2026-12-27 준비 · 빌드 180 확인 끝 — 사용자 *빌드 180 체크리스트 확인 완료* · *1.1.40 심사 제출 준비하자* · **제출함 2026-12-27** (사용자 — *1.1.40 심사 제출 완료*) · `main` 병합 = 1.1.40 · **승인 · 배포 2026-12-28** (사용자 — *배포 완료*))

> 367 개요의 드문 모양(엔터 · 마커 떼기 뒤의 하위 항목 · 1 이 아닌 번호로 시작하는 목록) — `docs/114-build-180.md`. 371 은 자동 검사만 고친 것이라 글에 안 적는다.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-27).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.40` → **빌드** 칸에서 **180** (`1.1.40 (180)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 세 줄 (`docs/store/1.1.40-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 세 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → 승인 · 배포 기다림 (`main` 은 준비 때 병합 = 1.1.40)

```
• 하위 항목이 있는 아홉째 항목에서 엔터를 치면 하위 항목이 새 10번 항목 아래에 그대로 남습니다.
• 하위 항목이 있는 항목의 번호나 글머리표를 지우면 하위 항목이 한 단계 밖으로 나오고 번호가 맞게 다시 매겨집니다.
• 1이 아닌 번호로 시작하는 목록에서 첫 항목의 번호를 지워도 아래 항목들이 목록으로 남습니다.
```

```
• Pressing Return on a ninth item that has sub-items now keeps those sub-items nested under the new tenth item.
• Removing the number or bullet from an item that has sub-items now moves the sub-items out one level and renumbers them correctly.
• Removing the number from the first item of a list that doesn't start at 1 now keeps the items below it as a list.
```

### 1.1.39 제출 순서 — 빌드 179 (2026-12-26 준비 · 빌드 179 확인 끝 — 사용자 *빌드 179 체크리스트 확인 완료* · *1.1.39 심사 제출 준비하자* · **제출함 2026-12-26** (사용자 — *1.1.39 심사 제출 완료*) · `main` 병합 = 1.1.39 · **승인 · 배포 2026-12-27** (사용자 — *배포 완료*))

> 362 ~ 366 개요 다섯 가지 · 369 · 370 빈 읽기 화면 — `docs/112-build-178.md` · `docs/113-build-179.md`. 368 은 자동 검사만 고친 것이라 글에 안 적는다.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-26).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.39` → **빌드** 칸에서 **179** (`1.1.39 (179)` — 178 이 아니다)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 다섯 줄 (`docs/store/1.1.39-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 다섯 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → 승인 · 배포 기다림 (`main` 은 준비 때 병합 = 1.1.39)

```
• 항목 밑에 설명을 적은 개요에서도 단계와 번호가 끊기지 않고 이어집니다.
• 번호 항목을 내어쓰면 뒤따르던 항목이 그 아래로 들어가고 번호가 맞게 다시 매겨집니다.
• 깊이가 다른 여러 줄을 골라 들여쓰거나 내어쓰면 모두 한 단계씩 움직입니다.
• 더 옮길 곳이 없는 항목에서 들여쓰기 · 내어쓰기를 눌러도 개요가 흐트러지지 않습니다.
• 링크로 다른 노트에 갔다가 바로 되돌아오면 읽기 화면이 비어 보일 수 있던 것을 고쳤습니다.
```

```
• Outlines with a description under an item now keep their levels and numbering.
• When you outdent a numbered item, the items after it move under it and the numbers update to match.
• Indenting or outdenting several lines at different depths now moves each of them by one level.
• Indenting or outdenting an item that has nowhere to go no longer disrupts the outline.
• Fixed the reading view sometimes appearing blank when you followed a link to another note and went straight back.
```

### 1.1.38 제출 순서 — 빌드 177 (2026-12-20 준비 · 빌드 177 확인 끝 — 사용자 *빌드 177 체크리스트 확인 완료* · *어제가 아니니깐 심사 제출하자* · 1.1.37 배포(12-16) 뒤 나흘 · **제출함 2026-12-20** (사용자 — *1.1.38 심사 제출 완료*) · `main` 병합 = 1.1.38 · **승인 · 배포 2026-12-21** (사용자 — *배포 완료*))

> 361 새 폴더 화면 하나(만들 곳 고르기 · 옮기기 화면에서 만들고 옮기기) — `docs/111-build-177.md`.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-20).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.38` → **빌드** 칸에서 **177** (`1.1.38 (177)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 두 줄 (`docs/store/1.1.38-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 두 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.38) → 승인 · 배포 기다림

```
• 새 폴더를 만들 때 이름과 함께 만들 곳(맨 위 또는 맨 위 폴더 안)을 고를 수 있습니다. 처음에는 지금 보고 있는 폴더 자리가 골라져 있습니다.
• 노트를 옮기는 화면에서 바로 새 폴더를 만들고 그 안으로 옮길 수 있습니다.
```

```
• When creating a folder, you can now choose where it goes — the top level or inside a top-level folder — along with its name. The folder you're viewing is selected to start.
• When moving a note, you can create a new folder right there and move the note into it.
```

### 1.1.37 제출 순서 — 빌드 176 (2026-12-15 준비 · 빌드 176 확인 — 사용자 *우선 재현이 어려우니 완료 처리* · *1.1.37 심사 제출 준비하자* · 1.1.36 배포 뒤 · **제출함 2026-12-15** (사용자 — *1.1.37 심사 제출 완료*) · `main` 병합 = 1.1.37 · **승인 · 배포 2026-12-16** (사용자 — *배포 완료*))

> 359 ↑↓ 가 화면 폭에 접힌 줄에서 멈추던 것 · 360 다른 앱에 갔다 오면 읽기 화면이 비던 것 — `docs/109-build-175.md` · `docs/110-build-176.md`. 둘 다 재현이 어려워 쓰면서 확인하기로 하고 완료 처리했다.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-15).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.37` → **빌드** 칸에서 **176** (`1.1.37 (176)` — 175 가 아니다)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 두 줄 (`docs/store/1.1.37-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 두 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.37) → 승인 · 배포 기다림

```
• 외장 키보드의 ↑↓ 로 여러 줄로 접힌 긴 문단(링크가 든 개요 등)을 지날 때 커서가 멈추거나 줄을 건너뛰던 것을 고쳤습니다.
• 다른 앱을 쓰다 돌아왔을 때 읽던 노트의 내용이 비어 보이던 것을 고쳤습니다.
```

```
• Fixed the cursor getting stuck or skipping lines when moving with the ↑ and ↓ keys on a hardware keyboard through long, wrapped paragraphs (such as outline items with links).
• Fixed the note you were reading sometimes appearing blank after returning from another app.
```

### 1.1.36 제출 순서 — 빌드 174 (2026-12-13 준비 · 빌드 174 확인 끝 — 사용자 *체크리스트 확인 완료.* · 1.1.35 배포 당일 · **제출함 2026-12-13** (사용자 — *심사 제출 완료*) · `main` 병합 = 1.1.36 · **승인 · 배포 2026-12-14** (사용자 — *1.1.36 배포 완료*))

> 357 · 358 앱 아이콘 (`docs/107-build-172.md` · `docs/108-build-173.md`). **앱 코드는 1.1.35 와 같다 — 바뀐 것은 아이콘 그림뿐.**
> 1~2주 간격(§6)보다 이르다 — 사용자 결정(2026-12-13): *아이콘을 먼저 보여주는 것이 좋을 것 같다.* 새로운 기능 글에 *안정성 개선* 을 넣자는 말도 있었으나
> 이 판에는 그런 고침이 없어(CLAUDE.md §6 — 없는 것을 적지 않는다) **아이콘만 풀어 쓰기**로 정했다(사용자 — *가로 가자*).
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. 스토어의 아이콘은 이 빌드를 따라 바뀐다 — 콘솔에 따로 올리지 않는다.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.36` → **빌드** 칸에서 **174** (`1.1.36 (174)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 한 줄 (`docs/store/1.1.36-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 한 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.36) → 승인 · 배포 기다림

```
• 앱 아이콘을 새로 디자인했습니다. 크림빛 바탕을 눌러 판 둥근 창 안에 종이 한 장과 새싹을 담아, 홈 화면에서 더 또렷하게 보입니다.
```

```
• Redesigned the app icon: a sheet of paper and a sprout set in a round window pressed into a cream background, so it stands out more clearly on the Home Screen.
```

### 1.1.35 제출 순서 — 빌드 171 (2026-12-12 준비 · 빌드 171 확인 끝 — 사용자 *빌드 171 체크리스트 확인 완료* · *심사 제출 준비하자* · 1.1.34 배포 뒤 · **제출함 2026-12-12** (사용자 — *1.1.35 심사 제출 완료*) · `main` 병합 = 1.1.35 · **승인 · 배포 2026-12-13** (사용자 — *배포 완료*))

> 349 ~ 352 (빌드 169) · 353 ~ 355 (빌드 170) · 356 (빌드 171) — `docs/104-build-169.md` · `docs/105-build-170.md` · `docs/106-build-171.md`.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-12).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.35` → **빌드** 칸에서 **171** (`1.1.35 (171)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 네 줄 (`docs/store/1.1.35-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 네 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.35) → 승인 · 배포 기다림

```
• 서식 단추: 커서가 굵은 글 안에 있으면 굵게 단추가 눌린 모양이 되고, 누르면 그 굵게가 풀립니다. 기울임 · 취소선 · 형광펜 · 코드도 같습니다.
• 폴더를 지울 때 숨김 파일까지 휴지통으로 옮깁니다.
• 노트를 바꾸는 순간에 친 글자도 놓치지 않고 저장합니다.
• 큰 노트에서 글을 쓰고 열 때의 무게를 덜었고, 찾기 색인을 더 튼튼하게 다듬었습니다.
```

```
• Formatting buttons: with the cursor inside bold text, the Bold button shows as on, and tapping it removes the bold. Italic, strikethrough, highlight and code work the same way.
• Deleting a folder now moves hidden files to the trash too.
• Text typed while switching notes is no longer missed when saving.
• Writing in and opening large notes is lighter, and the search index is sturdier.
```

### 1.1.34 제출 순서 — 빌드 168 (2026-12-10 준비 · 빌드 168 확인 끝 — 사용자 *빌드 168 체크리스트 확인 완료.* · *심사 제출 준비하자.* · 1.1.33 배포 뒤 · **제출함 2026-12-10** (사용자 — *1.1.34 심사 제출 완료*) · `main` 병합 = 1.1.34 · **승인 · 배포 2026-12-11** (사용자 — *배포 완료*))

> 347 도구 줄 제목은 본문 제목이 밀려난 뒤에만 · 348 아이패드 쓰기 화면 글줄 폭 — `docs/102-build-167.md` · `docs/103-build-168.md`.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-10).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.34` → **빌드** 칸에서 **168** (`1.1.34 (168)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 두 줄 (`docs/store/1.1.34-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 두 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.34) → 승인 · 배포 기다림

```
• 노트를 열면 본문 맨 위의 제목만 보이고, 글을 밀어 올려 제목이 화면 위로 사라지면 위 도구 줄에 노트 이름이 나타납니다. 같은 제목이 두 번 보이지 않습니다.
• 아이패드에서 쓰기 화면의 글줄도 읽기 화면처럼 알맞은 폭에서 멈추고 가운데에 섭니다. 쓰기와 읽기를 오가도 글 폭이 그대로입니다.
```

```
• When you open a note, only the title at the top of the note is shown. The note name appears in the top bar once the title scrolls out of view, so the same title no longer shows twice.
• On iPad, lines in the editor now stop at a comfortable width and stay centered, just like in reading view, so the width stays the same when you switch between writing and reading.
```

### 1.1.33 제출 순서 — 빌드 166 (2026-12-04 준비 · 빌드 166 확인 끝 — 사용자 *빌드166 체크리스트 확인 완료* · 1.1.32 배포 뒤 · **제출함 2026-12-04** (사용자 — *1.1.33 심사 제출 완료*) · `main` 병합 = 1.1.33 · **승인 · 배포 2026-12-05** (사용자 — *1.1.33 승인 완료*))

> 343 형광펜 · 344 본문 초성 찾기 · 345 머리글로 건너뛰기 · 346 단축어 · 338~341 · 342 앱 아이콘 — `docs/101-build-166.md`.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-04).
> 앱 아이콘은 빌드에 들어 있어 콘솔에서 따로 올리지 않는다 — 스토어의 아이콘도 이 빌드를 따라 바뀐다.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.33` → **빌드** 칸에서 **166** (`1.1.33 (166)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 여섯 줄 (`docs/store/1.1.33-새로운-기능.txt` · 글자 수는 `python3 Tools/store/count.py`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 여섯 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.33) → 승인 · 배포 기다림

```
• 형광펜: 글을 고르고 도구 띠의 형광펜 단추를 누르면 바탕이 칠해집니다. 파일에는 ==글== 로 적힙니다.
• 자음으로 본문 찾기: 찾기 칸에 ㅎㅇㄹ 처럼 자음만 치면 제목뿐 아니라 본문에서도 찾고, 맞은 줄을 보여 줍니다.
• 머리글로 건너뛰기: 더 보기 → 살펴보기 → 머리글로 건너뛰기에서 긴 노트의 머리글을 골라 그 자리로 바로 갑니다.
• 단축어: 단축어 앱 · Siri 에서 새 노트, 마지막 노트 열기를 부를 수 있습니다.
• 노트 지도가 도움이 안 되는 말(위한 · 어떻게 · 필요사항 같은)을 덜 세웁니다.
• 아이패드 폴더 칸 위에 보이던 점 셋을 없앴고, 앱 아이콘을 새로 다듬었습니다.
```

```
• Highlight: select text and tap Highlight on the formatting bar to shade it. The file stores it as ==text==.
• Search text by Korean consonants: type only consonants such as ㅎㅇㄹ to search note text as well as titles, with the matching line shown.
• Jump to Heading: More → Review → Jump to Heading lists a long note's headings and takes you straight there.
• Shortcuts: run New Note and Open Last Note from the Shortcuts app or Siri.
• Note Map shows fewer filler words.
• Removed the stray dots above the iPad folder column, and refreshed the app icon.
```

### 1.1.32 제출 순서 — 빌드 163 (2026-12-02 준비 · 빌드 163 확인 끝 — 사용자 *빌드 163 체크리스트 확인 완료.* · *사용자 편의 기능이니깐 바로 심사 제출 준비하자.* · **제출함 2026-12-02** (사용자 — *1.1.32 심사 제출 완료.*) · `main` 병합 = 1.1.32 · **승인 · 배포 2026-12-03** (사용자 — *1.1.32 승인 완료*))

> 337 앱을 열면 마지막 노트가 한 번에 — `docs/98-build-163.md`.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-12-02).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.32` → **빌드** 칸에서 **163** (`1.1.32 (163)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 한 줄 (`docs/store/1.1.32-새로운-기능.txt` · 115자)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 한 줄 (205자) → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.32) → 승인 · 배포 기다림

```
• 앱을 열면 마지막에 본 노트가 한 번에 열립니다. 폴더 화면과 노트 목록을 거치지 않고 바로 나타나고, 뒤로 가면 그 노트가 든 폴더의 목록으로 돌아갑니다. (설정 → 노트 → 앱을 열면 마지막 노트로)
```

```
• Opening the app now shows the last note you viewed right away, without passing through the folder screen and note list. Going back takes you to that note's folder. (Settings → Notes → Open the Last Note)
```

### 1.1.31 제출 순서 — 빌드 162 (2026-11-27 준비 · 빌드 162 확인 끝 — 사용자 *빌드 162 체크리스트 확인 완료.* · **1.1.30 승인 · 배포 뒤에 낸다** · 1.1.30 배포 2026-11-27 · **제출함 2026-11-27** (사용자 — *1.1.31 심사 제출 완료*) · `main` 병합 = 1.1.31 · **승인 · 배포 2026-11-28** (사용자 — *1.1.31 승인 · 배포 완료*))

> 334 의존 명사 + 조사 · 335 제목 · 머리글 가중 · 336 상태어 → *함께 쓴 상태* — `docs/97-build-162.md` · 설계 §12.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로. §1 *이 버전의 새로운 기능* · §1-영어 *What’s New* 울타리는 아래 글로 갈아 끼웠다 (2026-11-27).

1. 1.1.30 이 **배포**된 뒤 App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.31` → **빌드** 칸에서 **162** (`1.1.31 (162)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 두 줄 (`docs/store/1.1.31-새로운-기능.txt` · 160자)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 두 줄 (315자) → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.31) → 승인 · 배포 기다림

```
• 노트 지도가 주제어 중심으로 정리됩니다. 노트 제목에 쓴 말을 주제로 더 쳐 주고, 진행 · 완료 · 검토 같은 상태를 나타내는 말은 목록 대신 말을 누른 화면 맨 위 함께 쓴 상태에 노트 수로 보여 줍니다.
• 것이 · 수가 처럼 뜻 없이 자주 쓰이는 말이 키워드로 서지 않습니다.
```

```
• Note Map now centers on topics. Words from your note titles count as stronger topics, and status words such as in progress, done, or review move off the list to Status Words Used With It at the top of a word's page, with note counts.
• Common filler words (like the Korean 것이 or 수가) no longer show up as keywords.
```

### 1.1.30 제출 순서 — 빌드 161 (2026-11-26 준비 · 빌드 161 확인 끝 — 사용자 *체크리스트 확인 완료.* · **1.1.29 승인 · 배포 뒤에 낸다** — 한 번에 한 판만 심사에 들어간다 · 1.1.29 배포 2026-11-26 · **제출함 2026-11-26** (사용자 — *1.1.30 심사 제출 완료.*) · `main` 병합 = 1.1.30 · **승인 · 배포 2026-11-27** (사용자 — *1.1.30 승인 · 배포 완료*))

> 333 노트 지도 덜어내기(문맥 다양성 · 기능 명사 · 동사 꼴 · 한 글자+조사 · 굳은 표현 · 구절이 덮는 낱말) · `사람 — 참고` 구역 — `docs/96-build-161.md` · 설계 `docs/92-note-map-design.md` §11.
> 설명 · 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 1.1.29 그대로 (설명의 *요즘 무엇을 썼나* 절이 이미 노트 지도를 말한다).
> 예로 든 이름(홍길동)은 가짜 이름이다 — 사용자의 노트에서 가져오지 않았다.

1. 1.1.29 가 **배포**된 뒤 App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.30` → **빌드** 칸에서 **161** (`1.1.30 (161)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 세 줄 (`docs/store/1.1.30-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 세 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.30) → 승인 · 배포 기다림

```
• 노트 지도가 요즘 하는 일 중심으로 더 또렷해졌습니다. 관련 · 기존 · 가능처럼 어디에나 쓰이는 말, 동사 · 형용사 꼴, 예를 들어 같은 굳은 표현은 키워드에서 빠집니다.
• 늘 함께 붙여 쓰는 말은 낱말 대신 구절 하나로 보여 줍니다.
• 노트에 자주 나오는 이름과 직함(예: 홍길동 책임)은 맨 아래 사람 구역에 참고로 따로 모입니다.
```

```
• Note Map now focuses more clearly on what you've been working on. Words that show up everywhere (like related, existing, or possible), verb and adjective forms, and set expressions such as for example are left out of the keywords.
• Words you almost always write together now appear as a single phrase instead of separate words.
• Names with titles that appear often in your notes (like Manager Hong) are gathered separately at the bottom in People, for reference.
```

### 1.1.29 제출 순서 — 빌드 160 (2026-11-26 준비 · 빌드 160 확인 끝 — 사용자 *빌드 160 체크리스트 0-6 확인 완료* · *심사 제출 준비하자* · **제출함 2026-11-26** (사용자 — *심사 제출 완료*) · `main` 병합 = 1.1.29 · **승인 · 배포 2026-11-26** (사용자 — *1.1.29 승인 · 배포 완료.*))

> 329 노트 지도(기간별 키워드 · 숨긴 말) · 330 키워드 중심 작은 관계도 · 331 차례 고르기 · 두 낱말 구절 · 332 구절 · 낱말 두 구역 · 328 첨부 실패 안내 — `docs/93-build-158.md` · `docs/94-build-159.md` · `docs/95-build-160.md` · 설계 `docs/92-note-map-design.md`.
> **설명을 바꾼다** — 새 절 *요즘 무엇을 썼나* (한국어 · 영어 · §1 *설명* · §1-영어 *Description* 울타리 전체를 다시 붙인다). 스토어 그림 · 키워드 · 부제 · 메모(Notes)는 그대로 (사용자 — 그림은 *이번엔 그대로*).
> 프로모션 텍스트는 지금 11월 홍보 글 그대로 — **12-01 에 아래 노트 지도 글로 바꾼다** (사용자 정함 · 1.1.29 가 배포된 뒤일 때. 아직이면 원래 글로 되돌리고 배포 뒤에 바꾼다). 글자 수는 `python3 Tools/store/count.py`.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.29` → **빌드** 칸에서 **160** (`1.1.29 (160)`) — 157 · 158 · 159 가 아니라 **160**
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 네 줄 (`docs/store/1.1.29-새로운-기능.txt` · 384자 / 4000)
3. 한국어 칸 **설명** — §1 *설명* 울타리 전체를 지우고 다시 붙인다 (새 절 *— 요즘 무엇을 썼나* · 1801자 / 4000)
4. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 네 줄 (771자) · **Description** — §1-영어 *Description* 울타리 전체 (3532자) → **저장**
5. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
6. 제출 → `main` 병합 (= 1.1.29) → 승인 · 배포 기다림

```
• 노트 지도 — 폴더 화면 위의 노트 지도 단추를 누르면 4주 · 3개월 · 1년 동안 고친 노트에 자주 쓴 말과 자주 붙여 쓰는 말(구절)이 막대로 보입니다. 많이 쓴 순과 두드러진 순(앞 기간 · 다른 노트보다 이 기간에 두드러진 말)을 고를 수 있고, 앞 기간보다 늘어난 말에는 ↑, 새로 나온 말에는 새로 표시가 붙습니다.
• 말을 누르면 그 말과 함께 자주 나온 말이 작은 관계도로, 그 말이 든 노트가 아래에 모입니다. 노트를 누르면 그 말을 찾은 채 열립니다.
• 필요 없는 말은 길게 눌러 숨길 수 있습니다. 노트 글은 한 글자도 바뀌지 않고, 숨긴 말은 다른 기기에도 따라갑니다.
• 문서 첨부가 되지 않는 파일이면 파일 앱에서 복제한 사본을 넣는 방법을 알려 줍니다.
```

```
• Note Map — Tap Note Map at the top of the folder screen to see, as bars, the words and two-word phrases you used most in notes edited over the last 4 weeks, 3 months, or year. Sort by Most Used or Standout (words that stand out in this period compared with the previous period and your other notes); words on the rise get ↑, and words that just appeared get New.
• Tap a word to see a small map of the words that often appear with it, with the notes that contain it below. Tap a note to open it with that word found.
• Touch and hold a word you don't need to hide it. Your notes aren't changed by a single character, and hidden words follow you to your other devices.
• If a file can't be attached, the app now explains how to attach a copy duplicated in the Files app.
```

**12-01 프로모션 텍스트 (노트 지도 · 1.1.29 배포 뒤)** — 한국어 103자 · 영어 168자 / 170.

```
노트 지도가 생겼습니다. 4주 · 3개월 · 1년 동안 노트에 자주 쓴 말과 구절을 한눈에 보고, 그 말이 든 노트로 바로 갑니다. 글은 늘 당신의 아이클라우드 폴더에 파일로 남습니다.
```

```
New: Note Map. See the words and phrases you used most over the past 4 weeks, 3 months, or year, then jump to the notes behind them. Your notes stay as files in iCloud.
```

### 1.1.28 제출 순서 — 빌드 156 (2026-11-22 준비 · 빌드 156 확인 끝 — 사용자 *빌드 156 체크리스트 확인 완료.* · *1.1.28 심사 제출 준비하자* · **제출함 2026-11-22** (사용자 — *1.1.28 심사 제출 완료.*) · `main` 병합 = 1.1.28 · **승인 · 배포** (사용자 — *1.1.28 심사 승인 및 배포 완료*))

> 326 · 327 제목 앞의 HTML 주석 — 읽기 화면은 접힌 칸 · 쓰기 화면은 흐린 글 · 첫 줄 셈 · 이름 바꾸기 · 미리보기가 주석을 건너뜀 — `docs/89-build-156.md`.
> 스토어 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.27 그대로 (그림에 주석이 든 노트가 없어 화면이 같다).
> 프로모션 텍스트는 11월 홍보 글 그대로 (12-01 에 되돌림 — 알림 예약됨). 글자 수는 `python3 Tools/store/count.py`.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.28` → **빌드** 칸에서 **156** (`1.1.28 (156)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 세 줄 (`docs/store/1.1.28-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 세 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.28) → 승인 · 배포 기다림

```
• 노트에 적어 둔 주석(<!-- … -->)을 읽기 화면에서 옅은 작은 칸 하나로 접어 보여 줍니다. 누르면 펼쳐집니다. 예전에는 제목 앞의 주석이 큰 제목 글자로 보였습니다.
• 쓰기 화면에서도 주석 줄은 흐린 글자로 보이고, 제목 모양은 주석 다음의 첫 줄에 붙습니다.
• 노트 목록의 제목 · 미리보기 줄과 첫 줄을 따라가는 파일 이름이 주석 안의 글을 건너뜁니다. 노트 이름을 바꿀 때도 주석은 그대로 두고 제목 줄만 바꿉니다.
```

```
• Comments in your notes (<!-- … -->) now appear in the reading view as a single small, subtle box that you can tap to expand. Previously, a comment above the title showed up in large title text.
• In the editor, comment lines are shown in faded text, and the title style goes to the first line after the comment.
• Note titles and preview lines in the note list, and file names that follow the first line, now skip text inside comments. Renaming a note changes only the title line and leaves comments untouched.
```

### 1.1.27 제출 순서 — 빌드 155 (2026-11-20 준비 · 빌드 155 확인 끝 — 사용자 *0-3번 확인 완료.* · *1.1.27 심사 제출 준비하자* · **제출함 2026-11-20** · `main` 병합 = 1.1.27 · **승인 · 배포 2026-11-21**)

> iOS 27 SDK 전환 (321) · 322 · 323 아이패드 세로 두 칸 · 324 자판 초점 테두리 옅게 · 325 문서 첨부 창 안내 — `docs/86-build-153.md` · `docs/87-build-154.md` · `docs/88-build-155.md`.
> **Xcode 27 (iOS 27 SDK) 로 만든 첫 판** — 2027-04 부터의 의무를 미리 맞췄다. 스토어 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.26 그대로 (그림은 1.1.26 에 새로 찍었고 화면이 같다).
> 프로모션 텍스트는 11월 홍보 글 그대로 (12-01 에 되돌림 — 알림 예약됨). 글자 수는 `python3 Tools/store/count.py`.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.27` → **빌드** 칸에서 **155** (`1.1.27 (155)`) — 153 · 154 가 아니라 **155**
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 네 줄 (`docs/store/1.1.27-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 네 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.27) → 승인 · 배포 기다림

```
• iOS 27 · iPadOS 27 에 맞춰 새로 만들었습니다.
• 아이패드를 세로로 두면 iPadOS 27 방식대로 노트 목록과 노트 두 칸으로 보입니다. 폴더 칸은 왼쪽 위 단추로 엽니다. 가로로 두면 예전처럼 세 칸입니다.
• 아이패드에 외장 키보드를 붙였을 때 고른 노트 둘레에 생기던 진한 테두리를 옅은 색으로 바꿨습니다.
• 문서 첨부 창이 지운 폴더에 갇혀 다른 폴더로 못 나갈 때 푸는 방법을 설정 → 도움 → 사용법에 적었습니다.
```

```
• Rebuilt for iOS 27 and iPadOS 27.
• On iPad in portrait, you now see two columns—the note list and the note—as iPadOS 27 does. Open the folder column with the button at the top left. In landscape, you still get all three columns.
• On iPad with a hardware keyboard, the bold outline around the selected note is now a soft, subtle color.
• If the Attach Document window gets stuck in a deleted folder, Settings → Help → Guide now explains how to fix it.
```

### 1.1.26 제출 순서 — 빌드 152 (2026-11-14 준비 · 빌드 152 확인 끝 — 사용자 *0-10번 확인 완료.* · *1.1.26 심사 제출 준비하자* · **제출함 2026-11-14** · `main` 병합 = 1.1.26 · **승인 · 배포 2026-11-15**)

> 디자인 묶음 — 316 종이 · 먹 · 잎 초록 팔레트 · 317 명조 제목 · 318 목록 줄 · 319 읽기 화면 글맵시 · 320 묶음 목록 종이 칸 (ADR-0010 · `docs/84-build-152.md`).
> **스토어 그림을 모두 간다** — 앱이 흰 바탕 · 파란 링크에서 종이 · 먹 · 잎 초록이 됐으므로 옛 그림은 앱과 다르다. 자동 촬영(`store-shots.yml`)이 새 앱으로 다시 찍고,
> 글귀 틀도 앱과 같은 색(`Palette.swift` 에서 읽음) · 같은 명조 글꼴로 바꿨다 (`Tools/store/frame.py`). 칸은 지난번과 같다 — 아이폰 6.1" · 6.5" · 6.9" · 아이패드 13" × 한국어 · 영어 × 다섯 장.
> 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.25 그대로 (설명에 색 · 글꼴을 말한 문장이 없다). 프로모션 텍스트는 11월 홍보 글 그대로 (12-01 에 되돌림 — 알림 예약됨).
> 앱 크기가 8.4MB 남짓 커진다 (명조 글꼴) — 콘솔에서 할 일은 없다. 글자 수는 `python3 Tools/store/count.py`.
> **그림 찍음 (2026-11-14 · `store-shots.yml` 실행 43532395742 · 커밋 `bb48d22`)** — 두 언어 × 아이폰 6.1" · 6.5" · 6.9" · 아이패드 13" × 다섯 장 = 40 장, 칸 크기 모두 잼 · 눈으로 봄 (흰 바탕 · 파란 링크 없음 · 글귀 명조). 2 번(파일 앱)은 시스템 화면이라 흰 바탕 그대로.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.26` → **빌드** 칸에서 **152** (`1.1.26 (152)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 여섯 줄 (`docs/store/1.1.26-새로운-기능.txt`)
3. 한국어 칸 **스크린샷** — 아이폰 **6.9"** · **6.5"** · **6.1"** 칸과 **아이패드 13"** 칸의 옛 그림을 **모두 지우고** `docs/store/screenshots/ko/` 의 새 그림을 1 ~ 5 차례로 올린다
   (6.9" 칸 = `ko/6.9/` · 6.5" 칸 = `ko/6.5/` · 6.1" 칸 = `ko/iphone-*.png` · 아이패드 = `ko/ipad-*.png`). **줄을 모두 펼쳐 옛 그림이 남은 칸이 없는지** 본다 (250)
4. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 여섯 줄 → 스크린샷 — 3 과 같이 `docs/store/screenshots/en/` → **저장**
5. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
6. 제출 → `main` 병합 (= 1.1.26) → 승인 · 배포 기다림

```
• 새 옷을 입었습니다. 종이 같은 바탕, 먹빛 글자, 잎 초록 강조색 — 밝은 화면에서도 어두운 화면에서도 눈이 편한 따뜻한 색입니다.
• 노트 제목은 명조로. 목록 · 쓰기 · 읽기 화면의 제목이 단정한 명조 글씨로 보입니다. 본문은 읽기 편한 고딕 그대로이고, 글자 크기 설정을 따라 함께 커집니다.
• 노트 목록이 가벼워졌습니다. 올해 고친 노트는 날짜에서 연도를 뺐고, 아이패드에서는 고른 노트가 옅은 초록으로 표시됩니다.
• 읽기 화면을 다듬었습니다. 줄 간격을 넉넉히 하고, 아이패드의 넓은 화면에서는 글줄이 너무 길어지지 않게 가운데에 모았습니다.
• 설정과 도움말 화면도 같은 종이 바탕으로 맞췄습니다.
• 바뀐 것은 보이는 모습뿐입니다. 노트 파일은 한 글자도 바뀌지 않습니다.
```

```
• A fresh look: paper-toned backgrounds, ink-colored text, and a leaf-green accent — warm and easy on the eyes in both light and dark mode.
• Note titles now appear in an elegant serif typeface in the note list, the editor, and the reading view. Body text stays in the easy-to-read system font, and both grow with your text size setting.
• A lighter note list: notes edited this year drop the year from their date, and on iPad the selected note is marked in soft green.
• A refined reading view with more generous line spacing. On the wide iPad screen, lines stay centered at a comfortable length.
• Settings and Help now share the same paper background.
• Only the look has changed — your note files stay exactly as they were.
```

### 1.1.25 제출 순서 — 빌드 151 (2026-11-07 준비 · 빌드 151 확인 끝 — 사용자 *빌드 151 체크리스트 확인 완료* · 1.1.24 승인 뒤 · **제출함 2026-11-07 · 승인 · 배포 2026-11-09**)

> 둘째 묶음 — 304 노트 안에서 찾기(바꾸기) · 314 찾기로 연 노트 · 310 안 쓰는 첨부 수 · 303 새 노트 날짜 이름 · 311 새로 옴 · 315 노트 정보.
> **설명을 바꾼다** — 위 §1 *설명* · §1-영어 *Description* 에 한 문장씩 (2026-11-07 사용자 — *두 문장 넣기*). 그림 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로.
> 프로모션 텍스트는 11월 홍보 글 그대로 (12-01 에 되돌림 — 알림 예약됨). 글자 수는 `python3 Tools/store/count.py`.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.25` → **빌드** 칸에서 **151** (`1.1.25 (151)`)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 다섯 줄 (`docs/store/1.1.25-새로운-기능.txt`)
3. 한국어 칸 *설명* — §1 *설명* 울타리 **전체**를 지우고 다시 붙인다
4. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 다섯 줄 → *Description* — §1-영어 *Description* 울타리 전체 → **저장**
5. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
6. 제출 → `main` 병합 (= 1.1.25) → 승인 · 배포 기다림

```
• 노트 안에서 찾기 — ··· 메뉴의 노트 안에서 찾기(외장 자판 ⌘⇧F)로 지금 노트의 낱말을 모두 칠하고 하나씩 오갑니다. 쓰기 화면에서는 바꾸기도 됩니다.
• 모든 노트에서 찾기로 고른 노트는 그 낱말이 채워진 채 열립니다.
• 노트 정보 — 글자 · 낱말 · 문단 · 할 일 · 읽는 시간을 ··· 메뉴에서 봅니다.
• 설정에서 켜면 새 노트 이름이 오늘 날짜가 됩니다.
• 공유로 받아 아직 안 연 노트에 ‘새로 옴’이 붙습니다. 안 쓰는 첨부 수는 설정에서 바로 보입니다.
```

```
• Find in Note — use Find in Note in the ··· menu (⌘⇧F on an external keyboard) to highlight every match in the current note and step through them. While editing, you can replace too.
• Notes opened from a search now open with your search word already in the find bar.
• Note Info — see characters, words, paragraphs, tasks, and reading time from the ··· menu.
• Turn it on in Settings, and new notes are named with today’s date.
• Notes you shared in and haven’t opened yet are marked “New”. Settings now shows how many unused attachments you have.
```

### 1.1.24 제출 순서 — 빌드 150 (2026-11-07 준비 · 빌드 150 확인 끝 — 사용자 *0-5번 확인 완료.* · *심사 제출 준비하자* · **제출함 · 승인 · 배포 2026-11-07**)

> 편의성 첫 묶음 — 301 태그 찾기 · 302 마지막 노트로 · 305 목록 차례 · 308 날짜 · 시각 · 309 외장 자판 · 313 단축키 화면 (빌드 148 · 149 · 150).
> **설명을 바꾼다** — 위 §1 *설명* · §1-영어 *Description* (2026-11-07 사용자 — *모두 넣기*). 그림 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로.
> 프로모션 텍스트는 11월 홍보 글 그대로 (12-01 에 되돌림 — 알림 예약됨). 글자 수는 `python3 Tools/store/count.py`.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.24` → **빌드** 칸에서 **150** (`1.1.24 (150)`) — 148 · 149 가 아니다 (302 아이패드 · 메뉴 막대 안내가 150 에만)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 다섯 줄 (`docs/store/1.1.24-새로운-기능.txt`)
3. 한국어 칸 *설명* — §1 *설명* 울타리 **전체**를 지우고 다시 붙인다
4. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 다섯 줄 → *Description* — §1-영어 *Description* 울타리 전체 → **저장**
5. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
6. 제출 → `main` 병합 (= 1.1.24) → 승인 · 배포 기다림

```
• 읽기 화면에서 #태그를 누르면 그 태그가 든 노트를 찾습니다.
• 설정에서 켜면 앱을 열 때 마지막으로 보던 노트로 바로 갑니다.
• 노트 목록을 이름순으로도 볼 수 있습니다 (설정 → 노트).
• 쓰기 화면 띠에 날짜 · 시각 넣기 단추가 생겼습니다 (외장 자판은 ⌘⇧D).
• 외장 자판으로 이전 · 다음 노트(⌥⌘↑↓), 들여 · 내어쓰기(⌘] ⌘[), 새 폴더(⌘⇧N)를 할 수 있습니다. 모든 단축키는 설정 → 도움 → 단축키에 있습니다.
```

```
• Tap a #tag in Read mode to find every note with that tag.
• Turn on “Open the Last Note” in Settings to jump straight back to the note you were on.
• Sort the note list by name (Settings → Notes).
• A Date & Time button on the writing toolbar inserts a timestamp (⌘⇧D on an external keyboard).
• External keyboard: previous/next note (⌥⌘↑↓), indent/outdent (⌘] ⌘[), new folder (⌘⇧N). Every shortcut is listed under Settings → Help → Shortcuts.
```

### 1.1.23 제출 순서 — 빌드 147 (2026-11-04 준비 · 빌드 147 확인 끝 · **제출함 2026-11-04**)

> 300 문서 첨부 창 — 늘 지금 노트의 폴더에서 열고 자판을 먼저 내린다 (빌드 146 · 147). 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로. 프로모션 텍스트는 11월 홍보 글 그대로 (12-01 에 되돌림 — 알림 예약됨).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.23` → **빌드** 칸에서 **147** (`1.1.23 (147)`) — 146 이 아니다(시작 폴더 고침이 없다)
2. 한국어 칸 *이 버전의 새로운 기능* — 아래 한 줄 (`docs/store/1.1.23-새로운-기능.txt` · 108자 / 4000)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 한 줄 (199자 / 4000) → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출 → `main` 병합 (= 1.1.23) → 승인 · 배포 기다림

```
• 문서를 첨부할 때 고르기 창이 지난번에 쓰던 폴더에서 열려, 그 폴더가 지워졌으면 다른 폴더로 옮겨 갈 수 없던 것을 고쳤습니다. 이제 지금 노트가 든 폴더에서 열고, 자판도 먼저 내립니다.
```

```
• Fixed the file picker for attachments opening in the last-used folder, which left you stuck if that folder had been deleted. It now opens in the current note’s folder and closes the keyboard first.
```

### 1.1.22 제출 순서 — 빌드 145 (2026-11-01 준비 · 빌드 145 확인 끝 · **1.1.21 을 거두고 바로 낸다** — 사용자 *1.1.21 심사 제출 취소하고 바로 1.1.22로 제출 준비하자*)

> 1.1.21 몫 — 287 줄바꿈 고치기 · 289 마크다운으로 내보낸 폴더 가져오기 · 290 찾기 NFC · 291 옮길 때 사진 같이 · 292 휴지통 지운 폴더 · 293 설정 · 진단 재구성 (빌드 136 ~ 138) **+** 1.1.22 몫 — 294 ↑↓ 커서 튐 · 295 `![](…pdf)` 첫 쪽 그림 · 파일 카드 · 296 문서 첨부 창 파일만 · 297 `#` 든 파일 이름 링크 (빌드 144) · 298 메모 붙여넣기 안전장치 · 299 긴 손글씨 그림 (빌드 145). 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로.
> **1.1.21 은 출시되지 않으므로 새로운 기능에 두 판의 줄을 합쳐 적는다** — 열두 줄. 1.1.21 은 1.1.13 · 1.1.17 처럼 건너뛴 판이 된다.
> 거두는 길은 1.1.13 때와 같다 (아래 1.1.13 → 1.1.14 절) — 거둔 판은 *개발자가 거부함* 상태가 되고 **그 화면의 버전 번호 칸을 고쳐** 쓴다. 심사 중이면 새 판(**iOS 앱 +**)은 못 만든다.

1. App Store Connect → 앱 → 왼쪽 **1.1.21** (심사 대기 중 · 심사 중) → 오른쪽 위 **심사에서 제거** (심사 중이면 *심사 취소* 로 보일 수 있다) → 확인 → 상태가 **개발자가 거부함** 으로 바뀐다
2. 그 화면 맨 위 **버전 번호** 칸(연필)을 `1.1.22` 로 고친다 (안 고쳐지면 **iOS 앱 +** → `1.1.22` 로 새로 만들고 아래를 거기에 넣는다)
3. **빌드** 칸 — 138 을 빼고(−) **145** 를 고른다 (`1.1.22 (145)`) — 144 가 아니다(298 · 299 가 없다)
4. 한국어 칸 *이 버전의 새로운 기능* — 1.1.21 여섯 줄이 들어 있을 것이다. **지우고** 아래 열두 줄로 바꾼다 (`docs/store/1.1.22-새로운-기능.txt` · 851자 / 4000)
5. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — 아래 영어 열두 줄로 바꾼다 (1660자 / 4000) → **저장**
6. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
7. 제출 → `main` 병합 (= 1.1.22) → 승인 · 배포 기다림

```
• 다른 곳에서 옮겨 온 글의 보이지 않는 줄바꿈 · 빈칸 글자를 고칩니다. 붙여 넣을 때 저절로 고치고, 이미 들어온 노트는 더 보기 메뉴의 ‘줄바꿈 고치기’로 고칩니다. 제목과 목록이 제 모양으로 섭니다.
• 다른 노트 앱이 마크다운으로 내보낸 폴더를 가져옵니다. 설정 → 폴더 → ‘마크다운으로 내보낸 폴더 가져오기’를 누르면 노트는 한 폴더에 나란히, 사진은 그 폴더의 assets 로 모으고 링크를 맞춥니다. 고른 폴더는 그대로 둡니다.
• 노트를 다른 폴더로 옮길 때 그 노트만 쓰는 사진도 함께 옮깁니다. 옛 폴더를 지워도 사진이 깨지지 않습니다.
• 휴지통에서 지운 폴더를 폴더째 되돌릴 수 있습니다.
• 다른 기기에서 만든 글의 한글 낱말이 찾기에 걸리지 않던 것을 고쳤습니다.
• 설정 화면을 정리했습니다. 폴더 · 노트 · 정리 · 도움 네 묶음으로 줄이고, 안내는 ‘사용법’ 한 화면에 모았습니다. 앱 판은 설정 맨 아래에 있습니다.
• 외장 키보드로 글머리표 목록을 위아래 화살표로 오갈 때 커서가 글의 처음이나 끝으로 튀던 것을 고쳤습니다.
• 노트에 사진처럼 넣은 PDF 는 첫 쪽이 보이고, 누르면 PDF 를 엽니다. 동영상 · 문서 같은 다른 첨부는 이름이 든 카드로 보이고 눌러서 엽니다. 빈칸으로 보이던 자리입니다.
• 문서를 첨부할 때 고르기 창에서 폴더 안으로 들어갈 수 있습니다.
• 제목에 # 이 든 노트로 가는 링크가 열리지 않던 것을 고쳤습니다.
• 다른 앱에서 복사한 글이 서식과 사진 없이 붙던 경우를 고쳤습니다. 줄 번호 뒤에 보이지 않는 빈칸이 있을 때였습니다.
• 세로로 긴 손글씨 그림을 붙여 넣으면 흐려지던 것을 고쳤습니다. 긴 그림도 가로 폭을 지켜 저장합니다.
```

```
• Fixes hidden line breaks and spaces in text brought in from elsewhere. Pasting fixes them automatically; for notes already in your folder, choose Fix Line Breaks from the More menu. Headings and lists show up as they should.
• Import a folder exported as Markdown from another notes app: Settings → Folder → Import an Exported Markdown Folder. Notes go side by side in one folder, photos into its assets folder, and links are updated. The chosen folder stays as it is.
• Moving a note to another folder now moves the photos only that note uses along with it, so deleting the old folder no longer breaks them.
• Restore a deleted folder from the Trash in one step.
• Korean words in text made on other devices now show up in search.
• A tidier Settings screen: four groups — Folder, Notes, Cleanup, Help — with the explanations gathered on a single Guide page. The app version is at the bottom of Settings.
• Fixed the cursor jumping to the start or end of a note when moving through a bulleted list with the arrow keys on an external keyboard.
• A PDF placed in a note like a photo now shows its first page, and tapping it opens the PDF. Other attachments such as videos and documents appear as a card with the file name — tap to open. These used to show as a blank space.
• When attaching a document, you can now open folders in the file picker.
• Fixed links to notes whose title contains a # not opening.
• Fixed text copied from other apps sometimes pasting without its formatting and photos (when a line number was followed by an invisible space).
• Fixed tall handwriting images becoming blurry when pasted. Tall images now keep their width when saved.
```

### 1.1.21 제출 순서 — 빌드 138 (2026-11-01 준비 · 제출 · **같은 날 거둠 — 1.1.22 에 합쳐 낸다**, 사용자 — *1.1.21 심사 제출 취소하고 바로 1.1.22로 제출 준비하자*)

> 287 줄바꿈 고치기 · 289 마크다운으로 내보낸 폴더 가져오기 · 290 찾기 NFC (빌드 136 — 0 ~ 10 확인 끝) · 291 옮길 때 사진 같이 · 292 휴지통 지운 폴더 (빌드 137 — 0 ~ 11 확인 끝) · 293 설정 · 진단 재구성 (빌드 138).
> **1.1.20 (빌드 135) 은 내지 않는다** — 287 이 1.1.21 에 들었다. 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로.
> 새로운 기능에 **다른 앱 이름을 쓰지 않았다** (CLAUDE.md §6) — *다른 노트 앱이 마크다운으로 내보낸 폴더*.

1. 빌드 138 확인 목록(`docs/71-build-138.md`) 끝 → App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.21` → **빌드** 칸에서 **138** (`1.1.21 (138)`)
2. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 여섯 줄 (`docs/store/1.1.21-새로운-기능.txt` · 478자 / 4000)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — §1-영어 여섯 줄 (907자 / 4000) → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. ✅ 제출 (2026-11-01 사용자 — *1.1.21 심사 제출 완료.*) — `main` 병합 (= 1.1.21) → 승인 · 배포 기다림

### 1.1.19 제출 순서 — 빌드 134 (2026-10-29 — 0 ~ 10 확인 끝 · 사용자 — *나머지는 모두 확인 완료.*)

> 286 찾기 칸을 언제 어디서나 (찾기 시트 · 아이패드 붙박이 칸 — `docs/67-build-134.md`). 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로. 프로모션 텍스트는 11-02 에 홍보 주 글로 간다 (심사와 따로).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.19` → **빌드** 칸에서 **134** (`1.1.19 (134)`)
2. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 세 줄 (`docs/store/1.1.19-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — §1-영어 세 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. ✅ 제출 (2026-10-29 사용자 — *1.1.19 심사 제출 완료.*) → ✅ 승인 · 배포 (2026-10-30 사용자 — *1.1.19 심사 및 배포 완료.*) — `main` 병합 (= 1.1.19)

### 1.1.18 제출 순서 — 빌드 133 (2026-10-26 — 1 ~ 16 확인 끝 · 1.1.17 (빌드 124) 은 내지 않았다)

> 278 ~ 285 번호 목록 두루 점검 (빌드 124 ~ 133). 그림 · 설명 · 키워드 · 부제 · 메모(Notes)는 1.1.16 그대로. 프로모션 텍스트는 11-02 에 홍보 주 글로 간다 (심사와 따로).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.18` → **빌드** 칸에서 **133** (`1.1.18 (133)`). 1.1.17 판을 만들어 두었으면 그 판의 버전 번호를 `1.1.18` 로 고치고 빌드만 133 으로
2. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 다섯 줄 (`docs/store/1.1.18-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — §1-영어 다섯 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. ✅ 제출 (2026-10-26 사용자 — *1.1.18 심사 제출 완료.*) → ✅ 승인 · 배포 (2026-10-26 사용자 — *심사 결과 승인 및 배포 완료.*) — `main` 병합 (= 1.1.18)

### 1.1.16 제출 순서 — 빌드 123 (2026-10-25 사용자 — *빌드123 확인 완료* · *1.1.16 제출 준비하자*)

> 규모 묶음 둘째 274 · 275 (안 받은 노트 모두 받기 · 옛 본문 버리기 · 보는 폴더와 최근 것부터 색인). 그림 · 설명 · 키워드 · 부제 · 프로모션 텍스트 · 메모(Notes)는 1.1.15 그대로.
> 프로모션 텍스트는 11-02 에 홍보 주 글로 갈고 12-01 에 되돌린다 (`docs/promo/launch-kit.md` §0) — 이번 제출과 따로다 (심사 없이 바뀐다).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.16` → **빌드** 칸에서 **123** (`1.1.16 (123)`)
2. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 세 줄 (`docs/store/1.1.16-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — §1-영어 세 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출하면 세션에 알린다 — `main` 병합

### 1.1.15 제출 순서 — 빌드 122 (2026-10-24 — 빌드 122 *0-10번 확인 완료*)

> 규모 묶음 268 ~ 273 · 276 (노트가 늘어도). 그림 · 설명 · 키워드 · 부제 · 프로모션 텍스트 · 메모(Notes)는 1.1.14 그대로.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.15` → **빌드** 칸에서 **122** (`1.1.15 (122)`)
2. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 다섯 줄 (`docs/store/1.1.15-새로운-기능.txt`)
3. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — §1-영어 다섯 줄 → **저장**
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
5. 제출하면 세션에 알린다 — `main` 병합

### 1.1.14 제출 순서 — 빌드 121 (2026-10-23 사용자 — *1.1.14 때문에 버전 순서가 꼬여서 그러는데 1.1.14로 해서 버전을 다시 맞추자*)

> 1.1.13 (빌드 116) 심사를 사용자가 거두었고, 그 뒤 빌드 117 · 118 이 판 1.1.14 로 올라가 판 순서가 꼬였다 → **1.1.13 은 내지 않고 건너뛴다** (1.1.9 와 같이). 263 · 264 · 265 · 266 · 267 을 모두 담아 **1.1.14 (빌드 121)** 로 낸다.
> 그림 · 설명 · 키워드 · 부제 · 프로모션 텍스트는 1.1.12 그대로.

1. App Store Connect → 앱 → 거둔 **1.1.13** 화면 (*개발자가 거부함*) → 맨 위 **버전 번호** 칸을 `1.1.14` 로 고친다 (안 고쳐지면 **iOS 앱 +** → `1.1.14` 로 새로 만들고 1.1.13 은 그대로 둔다)
2. **빌드** 칸 — 116 이 있으면 빼기(⊖)로 뺀 뒤 **+** 로 **121** 을 고른다 (`1.1.14 (121)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 세 줄 (`docs/store/1.1.14-새로운-기능.txt`)
4. 오른쪽 위 언어 **English (U.S.)** → *What’s New* — §1-영어 세 줄 → **저장**
5. **메모(Notes)** — `docs/13-review-reply.md` 맨 아래 *메모(Notes) 칸 글* 로 **갈아 붙인다** (답장에만 맞는 말을 뺀 것 · 3,510자)
6. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
7. 제출하면 세션에 알린다 — `main` 병합

### 1.1.13 제출 순서 (2026-10-23 사용자 — *1.1.12 승인 배포 완료라서 지금 바로 1.1.13 심사 올리자*) — 빌드 116 · 사용자가 거둠

> 263 · 264 — 1.1.12 의 폴더 화면 찾기 칸에서 연 노트가 *읽기 모드로 열기* 를 켠 사람에게 편집기로 멈췄다 (링크가 안 눌림). 고친 판을 바로 낸다.
> 그림 · 설명 · 키워드 · 부제 · 프로모션 텍스트는 1.1.12 그대로.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.13`
2. **빌드** 칸에서 **116** 을 고른다 (`1.1.13 (116)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.13-새로운-기능.txt`)
4. **앱 심사 정보 → 메모(Notes)** — `docs/13-review-reply.md` 의 답장 본문(`Hello App Review team,` 부터 울타리 끝까지)을 **통째로 갈아 붙인다** (2026-10-22 문서 점검 — 옛 글의 *네트워크 요청 없음* 이 처리방침과 어긋난다 · 3,967자 / 4,000)
5. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) → **저장**
6. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
7. 제출하면 세션에 알린다 — `main` 병합

### 1.1.12 제출 순서 (2026-10-22 사용자 — *1.1.12 제출 준비하자*)

> 260 폴더 화면 맨 위 찾기 칸 · 261 빈 칸이면 최근 고친 노트 10개. **아이패드 5번 그림(찾기)만 간다** — 1.1.11 까지의 그림은 찾기 칸이 가운데 칸에 있다.
> 아이폰 그림은 그대로 — 아이폰 노트 목록의 찾기 칸은 그대로다 (안내 글만 바뀌었고 그림에는 찾는 말이 들어 있어 안 보인다).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.12`
2. **빌드** 칸에서 **115** 를 고른다 (`1.1.12 (115)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.12-새로운-기능.txt`)
4. 한국어 칸 **설명** — §1 *설명* 울타리 **전체**를 갈아 붙인다 (찾기 문단에 한 줄 더함: *폴더 화면의 찾기 칸을 누르면 …*)
5. **아이패드 그림 5번 갈기** — 미리보기 및 스크린샷 → 아이패드 13인치 줄 → 다섯째 장(*두 글자부터 찾기*)을 지우고 새 `ipad-5-search.png` 를 같은 자리에 (그림 묶음 `slow-margin-1.1.12-ipad-search.zip` — 2026-10-22 대화에 보냄 · 찾기 칸 · 결과가 왼쪽 폴더 칸에 있는 것을 눈으로 봤다 · 원본 `docs/store/screenshots/{ko,en}/ipad-5-search.png`). 다른 넷은 그대로
6. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* · *Description* (§1-영어 — Description 은 한 문장 더함) · 아이패드 5번 그림 (영어) → **저장**
7. 부제 · 키워드 · 프로모션 텍스트 · 아이폰 그림 · 미리보기 영상은 1.1.11 그대로
8. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
9. 제출하면 세션에 알린다 — `main` 병합

### 1.1.11 제출 순서 (2026-10-20 사용자 — *빌드해서 체크리스트 주고 심사 제출까지 같이 준비하자*)

> 258 큰 폴더에서 파일을 끝까지 센다 · 259 오래 걸리는 일에 진행 표시 · **250 아이폰 대형 칸 둘 갈기** (아래 절 — 이번 판에서 한다). 그림 묶음 `slow-margin-1.1.11-store.zip` (빌드 113 때 대화에 보냄).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.11`
2. **빌드** 칸에서 확인이 끝난 빌드를 고른다 (`1.1.11 (114)` — 확인 중에 다시 올리면 그 번호)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.11-새로운-기능.txt`)
4. **아이폰 대형 칸 둘 갈기** — 바로 아래 절의 1 ~ 3 (Face ID 줄 · Dynamic Island 줄 · 다른 줄)
5. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) · 아래 절의 4 (영어 줄들) → **저장**
6. 설명 · 부제 · 키워드 · 프로모션 텍스트 · 아이패드 그림 · 중형 칸은 1.1.10 그대로
7. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
8. 제출하면 세션에 알린다 — `main` 병합. 출시 뒤 에어의 앱 스토어에서 새 그림이면 **250 닫힘**

### ✅ 아이폰 대형 칸 둘 갈기 — 1.1.11 에서 했다 · 250 닫힘 (2026-10-20) — 앞으로 그림을 갈 때도 줄을 **모두** 펼쳐 본다

> 1.1.10 출시 뒤에도 **아이폰 17 에어 · 한국어** 앱 스토어에 9월의 **어두운 쓰기 화면**.
> **2026-10-20 사용자 화면 (미디어 관리)** — 아이폰 줄이 둘이다: **Dynamic Island 지원 iPhone (대형 디스플레이)** (6.9" · 접혀 있었다) ·
> **Face ID 지원 iPhone (대형 디스플레이)** (6.5"). **옛 그림은 Face ID 줄에 있다** — 흐린 영상 하나 · 어두운 *주간 계획* 쓰기 화면 · 어두운 파일 앱 화면.
> 1.1.8 때 *대형 디스플레이* 를 갈았다고 적었는데 **Dynamic Island 쪽 줄이었고 Face ID 줄은 그대로**였던 것으로 본다. Dynamic Island 줄이 비어 있으면
> 앱 스토어가 Face ID 줄(6.5")의 그림을 줄여 쓴다 — 그래서 에어에 옛 그림이 보였다. 세션은 처음에 *6.9" 칸* 이라고 짐작했다 — 화면을 보고 고쳤다.

새 판 화면 → 미리보기 및 스크린샷 → **모든 크기 보기**(미디어 관리) 에서:

1. **Face ID 지원 iPhone (대형 디스플레이)** 줄 — 옛 그림을 **모두 지운다** (영상 · 어두운 화면 둘 · 그 오른쪽에 더 있으면 그것까지)
   → `docs/store/screenshots/ko/6.5/` 다섯 장(1242 × 2688)을 1 → 5 차례로 · 앱 미리보기 자리에 `docs/store/preview/slow-margin-preview-ko.mp4`
2. **Dynamic Island 지원 iPhone (대형 디스플레이)** 줄 — 펼쳐 본다. 비었거나 옛 그림이면 `docs/store/screenshots/ko/6.9/` 다섯 장(1320 × 2868) · 같은 영상
   (이미 새 그림 다섯 장이면 그대로)
3. 그 아래 다른 아이폰 줄(중형 등)도 펼쳐 옛 그림(어두운 화면)이 있으면 지운다 — 비워 두면 큰 줄의 것을 줄여 쓴다
4. 오른쪽 위 언어 → **English (U.S.)** → 같은 줄들을 본다 — 옛 그림이면 `en/6.5/` · `en/6.9/` · `slow-margin-preview-en.mp4`
5. 줄마다 첫 장이 **글귀 얹은 새 그림**(*그냥 쓰면 마크다운*)인지 눈으로 본다
6. 출시 뒤 에어의 앱 스토어에서 본다 — 새 그림이면 **250 닫힘**

### 1.1.10 제출 순서 (2026-10-19 사용자 — *1.1.10 제출 준비하자*)

> 251 새 아이콘 · 252 지도 장소 붙여넣기 · 253~257 큰 폴더 속도. **1.1.9 는 내지 않고 건너뛴다** — 빌드 108~111 의 것이 모두 빌드 112 에 들었다.
> 홍보 주(11-02) 전에 나와야 새 기능을 글에 넣을 수 있다.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.10`
2. **빌드** 칸에서 **112** 를 고른다 (`1.1.10 (112)`) — 108 ~ 111 은 고르지 않는다
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.10-새로운-기능.txt`)
4. 한국어 칸 **설명** — §1 *설명* 울타리 **전체**를 갈아 붙인다 (두 줄 더함: *지도 앱에서 복사한 장소는 …* · *제목은 초성으로도 …*)
5. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* · *Description* (§1-영어 — Description 은 한 문장 더함) → **저장**
6. 스크린샷 · 미리보기 영상 · 부제 · 키워드 · 프로모션 텍스트는 1.1.8 그대로 (따라온다). **앱 아이콘은 빌드에 들어 있어** 스토어 아이콘도 함께 바뀐다
7. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
8. 제출하면 세션에 알린다 — 작업 브랜치를 `main` 에 병합한다 (CLAUDE.md §5)

### 1.1.8 제출 순서 (2026-10-17 사용자 — *1.1.8 심사 제출 준비하자*)

> 249 고정된 노트 정렬 + **250 아이폰 칸 모두 갈기**. 그림은 묶음 파일 `slow-margin-1.1.8-store.zip` (대화에 보낸 것 — 원본 `docs/store/screenshots/` · `docs/store/preview/`).

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.8`
2. **빌드** 칸에서 **107** 을 고른다 (`1.1.8 (107)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.8-새로운-기능.txt`)
4. **아이폰 칸 모두 갈기 (한국어)** — 아래 *⚠️ 아이폰 칸 모두 갈기* 그대로:
   - 기기 탭 줄을 **오른쪽 끝까지 밀어** 탭을 하나씩 연다
   - **대형 디스플레이** 탭: 옛 석 장 **모두 지우기** → 묶음의 `한국어/1 아이폰 대형 디스플레이` 다섯 장을 1 → 5 · 미리보기 영상 `slow-margin-preview-ko.mp4`
   - **중형 디스플레이** 탭: 다섯 장을 **모두 지우고** 묶음의 `한국어/2 아이폰 중형 디스플레이` 다섯 장을 1 → 5 (영상은 이미 있다 — 그대로)
   - **iPhone Duo** 탭: 옛 그림이 있으면 지운다 (칸에 적힌 크기가 맞으면 대형 것을 넣어도 된다)
   - **아이패드 13"** 탭: 다섯 장을 묶음의 `한국어/3 아이패드 13in` 으로 갈아 끼운다 (목록 미리보기 줄의 `**` 가 사라진 새 화면)
5. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) → 4 를 `English/` 폴더로 똑같이 → **저장**
   — **2026-10-17 사용자: 영어 그림은 그대로 두었다** (*스크린샷은 한글만 잘못되고 영어 버전은 잘 나와서*). 영어 칸은 처음부터 6.1" 칸뿐이라 옛 6.5" 석 장이 없었다.
   영어 *What’s New* 만 넣는다. (영어 아이패드 · 아이폰 그림은 1.1.4 때 것 — 목록 미리보기 줄에 `**` 가 보일 수 있다. 갈고 싶으면 다음 판에 묶음의 `English/` 로)
6. 칸마다 **첫 장이 글귀 얹은 새 그림**인지 · 1 → 5 차례인지 눈으로 본다
7. 부제 · 키워드 · 프로모션 텍스트는 그대로
8. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
9. 출시 뒤 큰 아이폰에서 앱 스토어 *미리 보기* 를 다시 본다 — 새 그림이면 **250 닫힘**

### ⚠️ 아이폰 칸 모두 갈기 — 다음 판 제출 때 꼭 (250 · 2026-10-16 사용자)

> 앱 스토어 *미리 보기* 에 **9월의 옛 아이폰 스크린샷**(어두운 쓰기 화면 · 파일 앱)이 보였다. 1.1.4 때 콘솔이 보여 준 **6.1" 칸만** 갈았고,
> 9-24 에 올린 **6.5" 칸의 석 장**이 그대로 남아 큰 아이폰에는 그것이 보였다. 아이패드는 칸이 하나라 최신이 보인다.

> **2026-10-16 사용자 콘솔 화면** — *제품 페이지 정보* 의 미리보기 · 스크린샷 칸 위에 **기기 탭**이 줄지어 있다: **Dynamic Island 지원 iPhone (중형 디스플레이)** (여기에 새 영상 1 · 새 그림 5 가 이미 있다) · **iPhone Duo** · …
> 탭 줄은 **옆으로 밀어야** 나머지가 보인다. 옛 석 장은 보이지 않는 탭(**대형 디스플레이** 쪽으로 짐작 — 6.5" · 6.9")에 남아 있을 것이다.

1. 새 판의 **iOS 앱** 화면 → *제품 페이지 정보* → 미리보기 · 스크린샷 칸 위의 **기기 탭 줄을 오른쪽 끝까지 민다** — 탭마다 하나씩 연다
   (또는 **모든 크기 보기** · View All Sizes · 미디어 관리자)
2. **대형 디스플레이 탭 · 6.5" 칸**(1242 × 2688): 옛 석 장을 **모두 지우고** `docs/store/screenshots/ko/6.5/` 의 다섯 장을 1 → 5 차례로. 앱 미리보기 자리에 `docs/store/preview/slow-margin-preview-ko.mp4`
3. **중형 디스플레이 탭 · 6.1" 칸**(1206 × 2622): `docs/store/screenshots/ko/` 의 다섯 장 (242 이후 화면으로 다시 찍은 것으로 갈아 끼운다) · 미리보기 영상은 이미 있다.
   **차례도 본다** — 2026-10-16 화면에서는 *글은 내 파일로 남습니다* 가 *그냥 쓰면 마크다운* 앞에 있었다 (1 → 5 가 맞다 · 끌어서 바꾼다)
3-1. **iPhone Duo 탭** — 무엇을 받는지(크기) 칸에 적힌 숫자를 보고, 옛 그림이 있으면 지운다. 비워 두면 다른 칸의 것을 줄여 쓴다
4. 다른 아이폰 칸(6.9" · 6.3" 등)에 **옛 그림이 남아 있으면 지운다** — 비워 두면 큰 칸의 것을 줄여 쓴다
5. 오른쪽 위 언어 메뉴 → **English (U.S.)** → 같은 화면에서 2 ~ 4 를 영어로 (`docs/store/screenshots/en/6.5/` · `en/` · `slow-margin-preview-en.mp4`)
6. 저장 뒤 칸마다 첫 장이 **글귀 얹은 새 그림**(*그냥 쓰면 마크다운*)인지 눈으로 본다

### 1.1.7 제출 순서 (2026-10-15 — 빌드 106 *0-5번 확인 완료*)

> 인앱 이벤트의 바로 가기(필수 칸)를 채우려고 낸 판이다 (248) — 홍보 일정 때문에 §6 간격의 예외.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.7`
2. **빌드** 칸에서 **106** 을 고른다 (`1.1.7 (106)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.7-새로운-기능.txt`)
4. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) → **저장**
5. 부제 · 키워드 · 스크린샷 · 미리보기 영상은 1.1.6 그대로 (따라온다)
6. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**
7. 1.1.7 이 나오면 — 저장해 둔 인앱 이벤트의 **바로 가기** 에 `slowmargin://event` → **이벤트 심사 제출** (`docs/promo/launch-kit.md` §3)

### 1.1.6 제출 순서 (2026-10-13 사용자 — *1.1.6 심사 제출 준비하자*)

> 1.1.5 가 오늘 나갔는데 바로 내는 까닭 — 실제 기능 넷이 있고(§6 *실제로 바뀐 것만*), 홍보 주(11-02) 전에 출시되어야 초성 검색까지 알릴 수 있다.
> §6 의 *1~2주에 한 번* 간격보다 이르다 — 이번 한 번의 예외로 적어 둔다.

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.6`
2. **빌드** 칸에서 **105** 를 고른다 (`1.1.6 (105)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.6-새로운-기능.txt`)
4. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) → **저장**
5. 부제 · 키워드 · 스크린샷 · 미리보기 영상은 1.1.5 그대로 (따라온다)
6. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**

### 1.1.5 제출 순서 (2026-10-12 사용자 — *심사 준비하자*)

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.5`
2. **빌드** 칸에서 **104** 를 고른다 (`1.1.5 (104)` — 103 은 동영상이 사진 자리에 들어가던 판이라 쓰지 않는다)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.5-새로운-기능.txt`)
4. 한국어 **아이폰 6.1"** 칸 → 스크린샷 위 **앱 미리보기** 자리에 `docs/store/preview/slow-margin-preview-ko.mp4` 를 올린다
   (886 × 1920 · 29.1초 · 30fps · 소리 칸 있음). 대표 그림(포스터 프레임)은 기본값 그대로 두거나, 쓰기 화면이 보이는 앞쪽을 고른다
5. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) → **아이폰 6.1"** 칸 앱 미리보기에 `docs/store/preview/slow-margin-preview-en.mp4` (886 × 1920 · 26.5초) → **저장**
   — 영상은 올린 뒤 애플이 처리하느라 몇 분 *처리 중* 으로 보일 수 있다. 처리 중이어도 제출할 수 있다
6. 부제 · 키워드 · 스크린샷은 1.1.4 그대로 (따라온다)
7. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**

### 1.1.4 제출 순서 (2026-10-11 사용자 — *착수 하자*)

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.4`
2. **빌드** 칸에서 **102** 를 고른다 (`1.1.4 (102)`)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리 (`docs/store/1.1.4-새로운-기능.txt`)
4. 한국어 **부제** · **키워드** — §1 의 새 값 (안 A · 부제 22/30 · 키워드 95/100)
5. **스크린샷 갈기** — 아이폰 **6.1"** 칸 (2026-10-11 칸 크기가 바뀌었다 — 1206 × 2622) · 아이패드 13" 칸의 것을 **모두 지우고** `docs/store/screenshots/ko/` 의 다섯 장을 1 → 5 차례로 (아이패드는 이번에 **세로**)
6. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New* (§1-영어) · **Keywords** (97/100) · 스크린샷(아이폰 6.1" · 아이패드 13" 칸에 `docs/store/screenshots/en/` 다섯 장씩) → **저장**
7. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**

### 1.1.3 제출 순서 (2026-10-11 사용자 — *기존 버전을 1.1.3으로 업하자* · *1.1.3을 심사에 낼 수 있게 준비하자*)

판을 **1.1.3** 으로 올렸다 — 테스트플라이트에서 빌드 96 · 97(`1.1.3`)을 쓰던 기기는 판이 낮은 98 · 99(`1.1.2`)를 **저절로 받지 않는다**.
1.1.2 는 출시되지 않았으므로(심사를 거둠) 그 내용을 그대로 1.1.3 으로 낸다. 1.1.2 라는 판은 스토어에 나가지 않는다.

1. App Store Connect → 앱 → 왼쪽 **iOS 앱** 의 `1.1.2` (거둔 것) → 맨 위 **버전** 칸의 `1.1.2` 를 `1.1.3` 으로 고쳐 **저장**
   (아직 출시 안 된 판은 번호를 고칠 수 있다. 칸이 잠겨 있으면 알려 준다 — 그때는 다른 길을 찾는다)
2. **빌드** 칸에서 95 를 빼고 **101** 을 고른다 (`1.1.3 (101)` — 98 · 99 는 `1.1.2` 라 목록에 안 나온다 · 100 은 유튜브 제목 대신 채널 이름이 들어와 101 로 고침)
3. 한국어 칸 *이 버전의 새로운 기능* — §6 아래 울타리를 **새 글로 바꿔** 붙인다 (`docs/store/1.1.3-새로운-기능.txt` 와 같다 · 241 덧붙이기 · 238 가름선 두 줄이 늘었다)
4. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New in This Version* 도 아래 영어 울타리를 **새 글로 바꿔** 붙인다 → **저장**
5. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**

### 1.1.1 제출 순서 (2026-10-09 사용자 — *묶음 2까지 묶어서 한번에 출시*)

1. App Store Connect → 앱 → **iOS 앱 +** → 버전 `1.1.1` — 한국어 · 영어 칸과 스크린샷은 1.1 에서 따라온다
2. 한국어 칸: *이 버전의 새로운 기능* 에 §6 아래 울타리를 붙인다 · **빌드** 칸에서 **94** 를 고른다
   (빌드 94 확인 끝 — 아이패드 키보드 11~13 까지, 2026-10-09 사용자)
3. 오른쪽 위 언어 메뉴 → **English (U.S.)** → *What’s New in This Version* 에 아래 영어 울타리를 붙인다 → **저장**. 다른 영어 칸은 그대로
4. 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출**

### Name

```
Slow Margin
```

### Subtitle

```
Markdown notes kept as files
```

### Promotional Text

```
Your writing lives as Markdown files in your own iCloud folder, not inside the app. Delete the app or switch apps, and your notes stay right where they are.
```

### Keywords

쉼표 뒤에 빈칸을 넣지 않는다 — 빈칸도 글자로 센다. 이름에 든 말(slow · margin)은 넣지 않는다 — 이름은 이미 검색된다.

```
md,journal,diary,writing,editor,plaintext,icloud,checklist,tags,memo,links,wiki,offline,backlinks
```

### Description

```
Your writing stays as files.

Slow Margin opens the Markdown (.md) files in your iCloud folder and lets you read and edit them directly. Nothing is tucked away inside the app, so your notes are still there if you delete the app, move to another app, or come back years from now.

The same files show up in the Files app and on your Mac. If you already keep a folder of Markdown notes, just open it.

— Write without fighting the syntax

Only the line with the cursor shows its Markdown. Everything else looks the way it reads, so there’s no switching between edit and preview.

The toolbar above the keyboard has bold, italic, strikethrough, links, quotes, tables, and indent. Press Return in a list and the next item follows; use Tab to indent and outdent. The calendar button inserts the current date and time on its own line.

Turn it on in Settings, and the app opens straight to the note you were last on. Note Info in the ··· menu shows characters, words, paragraphs, tasks, and reading time.

In Read mode, tap a checkbox to check it off. It’s saved to the note file without switching to editing.

— Photos and attachments stay with your notes

Photos from your library or camera go into an assets folder next to the note, with a link in the text. You can attach documents like PDFs too, and tap to open them.

— Link your notes

Type [[ and pick a note by title. If the title doesn’t exist yet, a new note is created and linked. Files keep standard Markdown links only.

At the bottom of Read mode you’ll find the notes that link to the one you’re reading. Tap to jump there.

There’s also a place that gathers every link that doesn’t open.

— Paste, and it fits

Paste a web address and it becomes a link. Copy a table and it becomes a Markdown table. Paste a list onto lines you’ve already numbered, and the numbers won’t double up. Paste a place copied from a map app and it becomes one line: the place name as a link, then the address.

— Send from other apps

Choose Slow Margin in another app’s share menu to send text, web links, or photos. Open the app and they arrive as new notes in your Inbox folder.

— Bring your notes over

Import a folder that another notes app exported as Markdown from Settings → Folders. Notes land side by side in one folder, photos go into its assets folder, and links are updated to match. The folder you picked is left as it was.

— What you've been writing about

Note Map on the folder screen shows, as bars, the words and phrases you used most in notes edited over the last 4 weeks, 3 months, or year.
Tap a word to see the words that appear with it in a small map, and the notes that contain it.

— Search

Search titles and text at once, starting from two characters.

Tap the search field on the folders screen and your ten most recently edited notes show up first. In Read mode, tap a #tag to find every note with that tag. Find in Note highlights every match in the current note and steps through them; while editing, it can replace too.

— Deleted, not gone

Deleted notes and folders move to a trash inside your folder, and you can restore them from Settings. Deleting for good asks once more.

— No account

No sign-up. No server. No ads or tracking. Your writing lives only on your device and in your iCloud, and not even the developer can see it.

— iPhone and iPad

One app for both. On iPad, folders, notes, and the editor sit side by side. With an external keyboard you can move between notes and format text; every shortcut is listed under Settings → Help → Shortcuts.
```

> **영어 판의 받은 글 폴더 이름은 `Inbox`** (ADR-0009) — 설명의 *Inbox folder* 와 같다. 한국어 기기와 함께 써서 `받은 글` 이 이미 있으면 그리로 간다 —
> 설명에는 적지 않는다 (드문 경우를 설명에 넣으면 더 헷갈린다).

### Privacy Policy URL · Support URL (English)

```
https://helpnara.github.io/MD_Management/en/privacy/
```

> **영어 쪽** (219 · `docs/privacy.en.md` → `Tools/site/build.py` → `/en/privacy/`). 두 쪽은 맨 위에서 서로를 가리킨다.
> ✅ **열리는 것을 확인했다** (2026-10-07 사용자 — 빌드 89 사이트 할 일). 처리방침 URL 은 언어마다 따로 넣을 수 있다.

### What’s New in This Version

> **1.1.38** — 아래 한국어 *이 버전의 새로운 기능* 과 같은 것을 말한다. 지난 판의 글은 `docs/store/<판>-새로운-기능.txt` 끝.

```
• Pressing Return on a ninth item that has sub-items now keeps those sub-items nested under the new tenth item.
• Removing the number or bullet from an item that has sub-items now moves the sub-items out one level and renumbers them correctly.
• Removing the number from the first item of a list that doesn't start at 1 now keeps the items below it as a list.
```

---

## 2. 설문 답

| 칸 | 답 | 근거 |
|---|---|---|
| 카테고리 (기본) | **생산성** | |
| 카테고리 (보조) | 안 고름 | 억지로 채우지 않는다 |
| 연령 등급 | **4+** — 모든 항목 *없음* | 사용자가 쓴 글만 보여 준다 |
| 가격 | **무료** | |
| 판매 지역 | **대한민국** 하나로 시작해도 되고 전체도 된다 | 한국어 · 영어 칸이 있다 (1.1 부터) |
| 저작권 | `2026 helpnara` 꼴 | |

### ⚠️ 개인정보 설문 — **여기가 제일 조심할 곳**

**처리방침과 한 글자도 어긋나면 안 된다.** `docs/privacy.md` 는 *어떤 개인정보도 수집하지
않습니다* 라고 말한다. 그러니 설문도 **데이터를 수집하지 않음**이어야 한다.

| 물음 | 답 |
|---|---|
| 이 앱이 데이터를 수집합니까 | **아니요** |

**정말 아닌지 코드로 따져 보면:**

- 서버가 없다. 앱의 접속은 공유로 받은 웹 주소의 제목을 가져오는 한 번뿐이고 아무것도 보내거나 남기지 않는다 (240 · `docs/privacy.md`)
- 분석 · 광고 식별자를 안 쓴다
- iCloud 동기화는 **애플이** 하고, 개발자는 그 내용을 못 본다 — 애플 기준으로도
  **개발자가 수집하는 것이 아니다**
- 사진 · 문서 권한은 **사용자가 고른 것만** 읽고 폴더 안에 둔다. 밖으로 안 보낸다

---

## 3. 심사 메모

```
이 앱은 서버를 쓰지 않습니다. 모든 글은 사용자의 iCloud Drive 폴더에 마크다운 파일로
저장됩니다. 계정이나 로그인이 없으므로 심사용 계정이 필요하지 않습니다.

처음 실행하면 앱 전용 iCloud 폴더가 만들어지고 견본 노트가 한 개 들어갑니다. 바로 열어
보실 수 있습니다. 설정에서 다른 폴더를 고를 수도 있습니다.

주요 기능:
- 마크다운 파일을 그대로 열어 읽고 고칩니다. 커서가 있는 줄만 원문으로 보입니다.
- 사진과 문서를 노트 옆 assets 폴더에 넣고 본문에 링크합니다.
- 노트 제목으로 다른 노트를 찾아 링크합니다.
- 폴더 화면 맨 위 찾기 칸에서 모든 노트의 본문과 제목을 찾습니다.
```

> **기능 목록을 넣어 둔 까닭.** 메모 앱은 *기능이 너무 단순하다*(4.2)로 걸리는 일이 있다.
> 무엇을 하는 앱인지 심사자가 한눈에 보게 적어 둔다.

### 두 주장을 코드로 확인했다 (2026-09-24)

심사자는 이 글을 **그대로 따라 한다.** 그래서 적어 둔 것이 맞는지 봤다.

| 메모가 말하는 것 | 코드 | 맞나 |
|---|---|---|
| 앱 전용 iCloud 폴더가 만들어진다 | `FolderSource.iCloudDocuments()` 가 컨테이너의 `Documents` 를 만든다 | ✅ |
| 견본 노트가 **한 개** 들어간다 | `seedIfNeeded` 가 `첫 노트.md` 하나를 쓴다. 이미 쓰던 폴더에는 안 넣는다 | ✅ |

### ✅ 아이클라우드가 없는 심사 기기 — 메모 한 문장으로 막았다 (2026-09-24)

`iCloudDocuments` 가 `nil` 이면 **기기 안 폴더**로 물러난다. 그 길에는
`seedIfNeeded` 가 없다 — **빈 목록**이 뜬다. 심사자 기기에 iCloud Drive 가 꺼져 있으면
*앱이 아무것도 안 한다* 로 읽힐 수 있다 (2.1).

**고치는 길 둘.**

| | 값 |
|---|---|
| 심사 메모에 **한 문장**을 더한다 | 지금 할 수 있다. 붙여넣기 한 번 |
| 기기 안 폴더에도 첫 노트를 둔다 | 빌드가 한 바퀴 더 든다. **S8 을 되감는다** |

**메모에 한 문장을 더하는 쪽**이 값이 맞다. ✅ **붙였다** (2026-09-24 사용자).
아래가 심사 메모 끝에 붙은 글이다:

```
기기에 iCloud Drive 가 꺼져 있으면 앱은 기기 안 폴더를 쓰고 목록이 비어 있습니다.
오른쪽 위 연필 단추로 새 노트를 만들거나, 설정에서 다른 폴더를 고르시면 됩니다.
```

---

## 4. 순서

| | 할 일 | 상태 |
|---|---|---|
| 1 | 스크린샷을 찍는다 (`docs/11-store-screenshots.md`) | ✅ 2026-09-24 |
| 2 | 처리방침 주소가 열린다 | ✅ 2026-09-24 (A16) |
| 3 | App Store Connect → 앱 → **1.0 준비 중** 버전 만들기 | ✅ 2026-09-24 |
| 4 | 위 §1 값을 붙여넣는다 | ✅ 2026-09-24 |
| 5 | 스크린샷을 올린다 — **아이폰 1242 × 2688 석 장 · 아이패드 2752 × 2064 넉 장** | ✅ 2026-09-24 |
| 6 | §2 설문에 답한다 | ✅ 2026-09-24 |
| 7 | **빌드 56** 을 고른다 — 골라 둔 것을 **바꾼다** (162~169 가 든 빌드) | ✅ 2026-09-26 |
| 8 | §3 심사 메모를 붙여넣는다 | ✅ 2026-09-24 |
| 9 | 지원 메일을 넣는다 | ✅ 2026-09-24 |
| 10 | **제출** | ✅ **2026-09-26** — 빌드 56 (사용자: *빌드 번호만 변경해서 제출할게*) |

**제출했다 (2026-09-26 · 빌드 56).** 이제 심사를 기다린다 — 아래 §5.

### 붙여넣기 전에 한 번

```
python3 Tools/store/count.py
```

다섯 칸이 다 `OK` 인지 본다. **글자 수를 문서에 적어 두지 않는 까닭**이 여기 있다 —
적어 두면 글을 고칠 때마다 숫자가 갈린다.

---

## 5. 제출 뒤에 할 것

| 날 | 일 |
|---|---|
| 2026-11-09 | ✅ **1.1.25 (빌드 151) 승인 · 배포** (사용자 — *1.1.25 심사 승인 및 배포 완료.*). 둘째 묶음 · 설명 두 문장. `main` = 1.1.25 |
| 2026-11-07 | ✅ **1.1.25 (빌드 151) 제출** (사용자 — *1.1.25 심사 제출 완료.*). 둘째 묶음 304 · 314 · 310 · 303 · 311 · 315 · 설명 두 문장 (노트 안에서 찾기 · 노트 정보). `main` 병합 (= 1.1.25) |
| 2026-11-07 | ✅ **1.1.24 (빌드 150) 승인 · 배포** (사용자 — *1.1.24 심사 및 배포 완료.*). 편의성 첫 묶음 · 설명 보강. `main` = 1.1.24 |
| 2026-11-07 | ✅ **1.1.24 (빌드 150) 제출** (사용자 — *1.1.24 심사 제출 완료.*). 301 태그 찾기 · 302 마지막 노트로 · 305 목록 차례 · 308 날짜 · 시각 · 309 외장 자판 · 313 단축키 화면 · **설명 보강** (옮겨 오기 · 지워도 돌아옵니다 · 태그 · 마지막 노트 · 외장 자판). `main` 병합 (= 1.1.24) |
| 2026-11-04 | ✅ **1.1.23 (빌드 147) 승인 · 배포** (사용자 — *1.1.23 심사 및 배포 완료*). 300 문서 첨부 창 |
| 2026-11-04 | ✅ **1.1.23 (빌드 147) 제출** (사용자 — *1.1.23 심사 제출 완료*). 300 문서 첨부 창 — 늘 지금 노트의 폴더에서 · 자판 먼저 내림. `main` 병합 (= 1.1.23) |
| 2026-11-01 | ✅ **1.1.22 (빌드 145) 승인 · 배포** (사용자 — *1.1.22 심사 및 배포 완료.*). 287 · 289 ~ 299 — 1.1.21 몫과 합친 판 |
| 2026-11-01 | ✅ **1.1.22 (빌드 145) 제출** (사용자 — *1.1.22 심사 제출 완료. main 병합하자.*). 287 · 289 ~ 299 — 두 판 몫 열두 줄. `main` 병합 (= 1.1.22) |
| 2026-11-01 | **1.1.21 (빌드 138) 심사 거둠 → 1.1.22 (빌드 145) 로 낸다** (사용자 — *1.1.21 심사 제출 취소하고 바로 1.1.22로 제출 준비하자*) — 새로운 기능은 두 판을 합쳐 열두 줄 · 1.1.21 은 건너뛴 판 |
| 2026-11-01 | ✅ **1.1.21 (빌드 138) 제출** (사용자 — *1.1.21 심사 제출 완료.*). 287 줄바꿈 고치기 · 289 마크다운으로 내보낸 폴더 가져오기 · 290 찾기 NFC · 291 옮길 때 사진 같이 · 292 휴지통 지운 폴더 · 293 설정 정리 — 새로운 기능 여섯 줄 (한 · 영) · 자동 출시 · `main` 병합. 1.1.20 은 내지 않음 |
| 2026-10-30 | ✅ **1.1.19 (빌드 134) 승인 · 배포** (사용자 — *1.1.19 심사 및 배포 완료.*). 286 찾기 칸을 언제 어디서나 |
| 2026-10-29 | ✅ **1.1.19 (빌드 134) 제출** (사용자 — *1.1.19 심사 제출 완료.*). 286 찾기 칸을 언제 어디서나 — 새로운 기능 세 줄 (한 · 영) · 자동 출시 · `main` 병합 |
| 2026-10-26 | ✅ **1.1.18 (빌드 133) 승인 · 배포** (사용자 — *심사 결과 승인 및 배포 완료.*). 번호 목록 두루 점검 278 ~ 285 — 제출 당일 승인 |
| 2026-10-26 | ✅ **1.1.18 (빌드 133) 제출** (사용자 — *1.1.18 심사 제출 완료.*). 번호 목록 두루 점검 278 ~ 285 — 새로운 기능 다섯 줄 (한 · 영) · 자동 출시 · `main` 병합. 1.1.17 은 내지 않았다 |
| 2026-10-25 | ✅ **1.1.16 (빌드 123) 승인 · 배포** (사용자 — *1.1.16 심사 배포 완료.*). 274 · 275 안 받은 노트 · 첫 색인 |
| 2026-10-25 | ✅ **1.1.16 (빌드 123) 제출** (사용자 — *1.1.16 심사 제출 완료*). 규모 묶음 둘째 274 · 275 — 새로운 기능 세 줄 · 자동 출시 · `main` 병합 |
| 2026-10-25 | ✅ **1.1.15 (빌드 122) 승인 · 배포** (사용자 — *1.1.15 승인 배포 완료*). 규모 묶음 268 ~ 273 · 276 |
| 2026-10-24 | ✅ **1.1.15 (빌드 122) 제출** (사용자 — *1.1.15 심사 제출 완료*). 규모 묶음 268 ~ 273 · 276 — 새로운 기능 다섯 줄 · 자동 출시 · `main` 병합 |
| 2026-10-24 | ✅ **앱 스토어 아이패드 5번 그림(찾기)이 새 모습** — 찾기 칸 · 결과가 왼쪽 폴더 칸 (사용자 확인 · 1.1.12 에서 간 그림) |
| 2026-10-24 | ✅ **1.1.14 (빌드 121) 승인 · 배포** (사용자 — *1.1.14 심사 승인 및 배포 완료*). 263 ~ 267 · 1.1.13 은 건너뛰었다 |
| 2026-10-23 | ✅ **1.1.14 (빌드 121) 제출** (사용자 — *빌드121 체크리스트 확인 완료. 심사제출 완료.*). 263 ~ 267 — 새로운 기능 세 줄 · 메모(Notes) 칸 글 · 자동 출시 · `main` 병합 |
| 2026-10-23 | **1.1.13 은 건너뛴다** (사용자 — *1.1.14로 해서 버전을 다시 맞추자*) — 263 ~ 267 을 **1.1.14 (빌드 121)** 로 낸다 |
| 2026-10-23 | **1.1.13 (빌드 116) 심사 거둠** (사용자 — *1.1.13 심사를 취소했으니*) |
| 2026-10-23 | ✅ **1.1.13 (빌드 116) 제출** (사용자 — *1.1.13 심사 제출 완료*). 263 · 264 — 새로운 기능 두 줄 · 메모(Notes) 칸 갈아 붙임 · 자동 출시 · `main` 병합 |
| 2026-10-23 | ✅ **1.1.12 (빌드 115) 승인 · 배포** (사용자 — *1.1.12 승인 배포 완료*). 260 · 261. 264 가 들어 있어 1.1.13 을 바로 낸다 |
| 2026-10-22 | ✅ **1.1.12 (빌드 115) 제출** (사용자 — *1.1.12 심사 제출 완료*). 260 · 261 — 새로운 기능 세 줄 · 설명 한 줄(한국어 · 영어) · **아이패드 5번 그림(찾기) 갈기** (한국어 · 영어) · 자동 출시 · `main` 병합 |
| 2026-10-20 | ✅ **250 닫힘** — 아이폰 17 에어의 앱 스토어 *미리 보기* 가 새 그림 (사용자) |
| 2026-10-20 | ✅ **1.1.11 (빌드 114) 승인 · 배포** (사용자 — *1.1.11 심사 및 배포 완료*). 258 · 259 · 250 아이폰 대형 칸 갈기. 250 은 에어의 앱 스토어에서 새 그림을 보면 닫는다 |
| 2026-10-20 | ✅ **1.1.11 (빌드 114) 제출** (사용자 — *1.1.11 심사 제출 완료*). 새로운 기능 두 줄 · **250 아이폰 대형 칸 둘 갈기** (Face ID 줄 · Dynamic Island 줄) · 자동 출시 · `main` 병합 |
| 2026-10-20 | ✅ **1.1.10 (빌드 112) 승인 · 배포** (사용자 — *1.1.10 심사 및 배포 완료*). 251 새 아이콘 · 252 지도 장소 · 253~257 속도. 1.1.9 는 건너뛰었다 |
| 2026-10-19 | ✅ **1.1.10 (빌드 112) 제출** (사용자 — *1.1.10 심사 제출 완료*). 새로운 기능 세 줄 · 설명 두 줄(한국어) · 한 문장(영어) · 자동 출시 · `main` 병합 |
| 2026-10-18 | ✅ **250 닫힘** — 컴퓨터 브라우저(apps.apple.com)에는 새 아이폰 그림 (사용자). 아이폰 앱 스토어는 아직 옛 그림 — 기기에 남은 예전 쪽. **스토어 그림이 바뀌었는지는 브라우저로 본다** |
| 2026-10-17 | ✅ **1.1.8 (빌드 107) 승인 · 배포** (사용자 — *1.1.8 심사 배포 완료*). 250 은 큰 아이폰에서 앱 스토어 *미리 보기* 확인 뒤 닫는다 |
| 2026-10-17 | ✅ **1.1.8 (빌드 107) 제출** (사용자 — *1.1.8 심사 제출했어*). 새로운 기능 한 줄 · 한국어 아이폰 칸(대형 · 중형 · Duo) · 아이패드 그림 갈기 · 영어 그림은 그대로 · 자동 출시 |
| 2026-10-17 | **1.1.8 (빌드 107) 준비** (사용자 — *1.1.8 심사 제출 준비하자*). 249 · 새로운 기능 한 줄 · 250 아이폰 칸 모두 갈기(묶음 파일) · `main` 병합 |
| 2026-10-15 | ✅ **1.1.7 (빌드 106) 승인 · 배포** (사용자 — *심사 배포 완료*). 다음은 인앱 이벤트 바로 가기 `slowmargin://event` 를 넣고 이벤트 심사 |
| 2026-10-15 | ✅ **1.1.7 (빌드 106) 제출** (사용자 — *1.1.7 심사 제출 했어*). 새로운 기능 한 줄 · 자동 출시. 나오면 인앱 이벤트 바로 가기 `slowmargin://event` 를 넣고 이벤트 심사 |
| 2026-10-15 | **1.1.7 (빌드 106) 준비** (빌드 106 *0-5번 확인 완료*). 248 앱 주소 `slowmargin://` · 새로운 기능 한 줄 · `main` 병합 |
| 2026-10-14 | ✅ **1.1.6 (빌드 105) 승인 · 배포** (사용자 — *심사 배포 완료*) |
| 2026-10-13 | ✅ **1.1.6 (빌드 105) 제출** (사용자 — *심사 제출 했어*). 새로운 기능 네 줄 · 자동 출시 |
| 2026-10-13 | **1.1.6 (빌드 105) 준비** (사용자 — *1.1.6 심사 제출 준비하자*). 새로운 기능 네 줄(한국어 · 영어) · `main` 병합 |
| 2026-10-13 | ✅ **1.1.5 (빌드 104) 승인 · 배포** (사용자 — *1.1.5 심사 완료됐고 배포도 완료했어*). 다음은 1.1.6 (빌드 105 — 244 ~ 247) |
| 2026-10-12 | ✅ **1.1.5 (빌드 104) 제출** (사용자 — *1.1.5 심사 제출 완료했어*). 새로운 기능 세 줄 · 미리보기 영상 둘(한국어 · 영어, 아이폰 6.1" 칸) · 자동 출시 |
| 2026-10-12 | **1.1.5 (빌드 104) 준비** (사용자 — *심사 준비하자*). 새로운 기능 세 줄(한국어 · 영어) · 미리보기 영상 둘(한국어 29.1초 · 영어 26.5초, 아이폰 6.1" 칸) · `main` 병합 |
| 2026-10-12 | ✅ **1.1.4 (빌드 102) 승인 · 배포** (사용자 — *1.1.4 심사 완료됐고 배포도 완료했어*). 다음은 1.1.5 (빌드 104) |
| 2026-10-12 | ✅ **1.1.4 (빌드 102) 제출** (사용자 — *심사 제출 완료했어*). 부제 · 키워드 안 A · 스크린샷 스무 장(한국어 아이폰 칸이 6.1" 로 바뀌어 1206 × 2622 로 맞춤). 자동 출시 · 단계적 출시 끔 |
| 2026-10-11 | **1.1.4 (빌드 102) 준비** (사용자 — *0-2번 확인 완료*). 평가 부탁 · 새로운 기능 한 줄 · 부제 · 키워드 안 A · 스크린샷 스무 장 (글귀 · 한국어 아이패드 세로로). `main` 병합 |
| 2026-10-11 | ✅ **1.1.3 (빌드 101) 승인 · 배포** (사용자 — *심사 완료됐고 배포도 완료했어*). 출시된 판 = 1.1.3 |
| 2026-10-11 | ✅ **1.1.3 (빌드 101) 제출** (사용자 — *제출 완료했어*). 거둔 1.1.2 를 1.1.3 으로 고쳐 냈다. 자동 출시 · 단계적 출시 끔 |
| 2026-10-11 | **1.1.3 (빌드 101) 심사 준비** (사용자 — *0-11번 모두 확인 완료* · *심사 준비하자*). 240 유튜브 제목(공식 제목 창구) · 241 고정한 노트에 덧붙이기 · 238 가름선을 더했다 · 새로운 기능 두 줄 · 처리방침 한 줄. `main` 병합 |
| 2026-10-11 | **판을 1.1.3 으로 올림** (사용자 — *테스트플라이트에서 판이 낮아 자동 업데이트가 안 된다 · 1.1.3으로 업하자*). 스토어의 거둔 1.1.2 를 1.1.3 으로 고쳐 빌드 101 로 낸다 (100 은 유튜브 제목 자리에 채널 이름 — 공식 제목 창구로 고침 · 처리방침 한 줄) |
| 2026-10-11 | **1.1.2 심사 거둠 → 빌드 100 으로 다시 낸다** (99 에서 유튜브 공유 제목이 안 들어와 고침) (사용자 — *기존에 심사 제출한 것은 취소했으니 다시 1.1.2에 빌드 번호만 바꿔서 제출*). 237 코드 상자 복사 · 크게 보기 · 239 줄바꿈 · 240 공유로 받은 주소의 제목을 더했다 · **처리방침 한 줄** (제목을 가져오려고 그 주소에 한 번 접속) |
| 2026-10-11 | ✅ **1.1.2 (빌드 95) 제출** (사용자 — *심사 제출했어*). 자동 출시 · 단계적 출시 끔 |
| 2026-10-11 | **1.1.2 (빌드 95) 준비** — 235 · 236 알림 띠 (빌드 95 · 0~6 확인). 새로운 기능 글 `docs/store/1.1.2-새로운-기능.txt`. `main` 병합 |
| 2026-10-09 | ✅ **1.1.1 (빌드 94) 승인 · 배포** (사용자 — *심사 완료. 배포 완료.*). 출시된 판 = 1.1.1 |
| 2026-10-09 | ✅ **1.1.1 (빌드 94) 제출** (사용자 — *1.1.1 심사 제출 완료*). 자동 출시 · 단계적 출시 끔 |
| 2026-10-09 | **1.1.1 (빌드 94) 준비** — 전수 조사 묶음 1 (빌드 93 · 0~10 확인) + 묶음 2 (빌드 94 · 1~9 · 11~13 확인). 새로운 기능 글 `docs/store/1.1.1-새로운-기능.txt` (한국어 · 영어). `main` 병합 |
| 2026-10-07 | ✅ **1.0.7 (빌드 84) 승인** (사용자 — *1.0.7은 심사가 완료되었어*). 216 · 217 · 스토어 설명 보강(새 기능 셋). `main` 병합 (차이 없음 확인) |
| 2026-10-04 | ✅ **1.0.6 (빌드 81) 승인 · 배포** (사용자 — *1.0.6 배포되었어*). 출시된 판 = 1.0.6. 다음 판에서 스토어 설명에 새 기능 셋을 더한다 (위 §설명) |
| 2026-10-03 | ✅ **1.0.6 (빌드 81) 제출** (사용자 — *1.0.6 제출 완료*). 1.0.5 는 따로 내지 않고 합쳤다 (210~215 + 200 · 201 · 206~209). `main` 병합 (차이 없음 확인). **스토어 설명 보강(공유 메뉴 · 읽기 화면 체크상자 · 이 노트를 가리키는 노트)은 다음 판에** (사용자 — *누락된 추가 기능 설명은 다음 버전할때 포함시키자*) |
| 2026-10-03 | ✅ **1.0.4 (빌드 73) 승인** (사용자 — *1.0.4는 심사 승인 완료되었어*). 자동 출시. 1.0.5 는 209 까지 넣어 **빌드 77** 로 낸다 (사용자 — *1.0.5에 모두 포함시켜서 준비하자*) |
| 2026-10-03 | **1.0.5 (빌드 76) 준비 끝** — 200 · 201 · 206 · 207 · 208 (사용자 — *1-8번 · 9-10번 · 11 · 12 · 13 확인 완료*). 새로운 기능 글 `docs/store/1.0.5-새로운-기능.txt`. **1.0.4 가 승인 · 출시된 뒤** 낸다 · 그때 `main` 병합. 209 는 다음 묶음 |
| 2026-10-02 | ✅ **1.0.4 (빌드 73) 제출** (사용자 — *제출할게*). 1.0.3 승인 당일이지만 확인이 끝난 묶음이라 바로 냈다 (사용자 판단). 자동 출시 · 단계적 출시 끔. `main` 병합 |
| 2026-10-02 | **1.0.4 (빌드 73) 준비 끝** — 197 · 198 · 202 (스크롤 막대) · 203 (폴더 안의 폴더) · 204 (폴더 옮기기) · 205 (폴더 줄 끝의 수). 빌드 72 · 73 (사용자 — *1-11번 확인 완료*). 새로운 기능 글 갱신. `main` 병합은 **제출할 때** |
| 2026-10-02 | ✅ **1.0.3 (빌드 68) 승인** (사용자 — *1.0.3 승인되었어*). 자동 출시. **1.0.4 는 바로 내지 않고 모아서 낸다** (사용자 — *1.0.4는 모아서 올리자*, 위 *얼마나 자주 내나*). `main` = 1.0.3 그대로 |
| 2026-10-02 | **1.0.4 (빌드 71) 준비** — 197 · 198 (쓰기 화면을 마크다운 표준에 맞춤). 빌드 69 · 70 · 71 (사용자 — *1-5번 확인 완료*). 새로운 기능 글 `docs/store/1.0.4-새로운-기능.txt`. **1.0.3 이 승인 · 출시된 뒤** 새 버전으로 낸다 · 그때 `main` 병합 |
| 2026-09-30 | ✅ **1.0.2 (빌드 66) 승인 · 출시** (사용자 — *1.0.2는 승인되고 출시됐어*). 1.0.3 은 그 뒤에 새 버전으로 냈다 |
| 2026-09-30 | ✅ **1.0.3 (빌드 68) 제출** (사용자 — *제출 완료 했어*). 자동 출시 · 단계적 출시 끔 |
| 2026-09-30 | **1.0.3 (빌드 68) 준비** — 191~196 (인용 · 글자 인용 파랑 · 번호 다시 매기기 · 목록 단추). 빌드 67 · 68 (사용자 — *1-12 확인 완료*). 새로운 기능 글 `docs/store/1.0.3-새로운-기능.txt` · `main` 병합. **1.0.2 가 아직 심사 중이면 새 버전을 못 만든다** — 1.0.2 승인 · 출시 뒤에 낸다 |
| 2026-09-30 | **1.0.2 (빌드 66) 준비** — 180~190 (크래시 전수조사 묶음 + 한글 들여쓰기 190). 빌드 60~66 일곱 번 (같은 자리 여섯 번 — 08-feedback 190). 새로운 기능 글 `docs/store/1.0.2-새로운-기능.txt` · `main` 병합 |
| 2026-09-29 | ✅ **1.0.1 승인 · 출시** (사용자 — *심사가 완료되고 업데이트되었어*). 자동 출시 |
| 2026-09-28 | ✅ **1.0.1 (빌드 59) 제출** — 상태 *심사 대기 중* (사용자). 자동 출시 · 단계적 출시 끔 |
| 2026-09-28 | **1.0.1 (빌드 59) 준비** — 새로운 기능 글 · 빌드 59 · **자동 출시 · 단계적 출시 끔** → 상태 *심사 준비됨*. *심사 준비됨* 은 **아직 제출 전**이다 — 앱 심사 화면에서 **심사에 제출**을 눌러 *심사 대기 중* 이 되어야 애플에 간다 |
| 2026-09-28 | ✅ **앱 스토어에서 받았다** (사용자) — 검색에 뜨고 설치된다. 24시간을 기다리지 않았다 |
| 2026-09-28 | ✅ **출시** — 개발자 출시 대기 → 사용자가 **이 버전 출시** → *배포 준비됨*. 앱 스토어 검색에 뜨기까지 최대 24시간 |
| 2026-09-28 | ✅ **승인** — 애플 메일 *Review of your 느린 여백 (iOS) submission is complete* · *Welcome to the App Store* (1.0 for iOS · 한국 시각 19:57). 반려 없이 2.1 정보 요청 한 번으로 끝났다. 공개까지 최대 24시간 |
| 2026-09-27 | **답장 · 녹화 보냄** (사용자 — *이미 영상하고 모두 제출했고 심사 대기중*). 다시 심사를 기다린다 |
| 2026-09-27 | **2.1 Information Needed** — 반려가 아니라 정보 요청 (*limited App Review history*). 실기기 녹화 + 여섯 물음. **새 빌드 없이** 답장 · Notes 칸 · 녹화로 답한다 → `docs/13-review-reply.md` |
| 2026-09-26 | **심사 접수** — 애플 메일 *We've received your app for review* (빌드 56). 안내: 50% 가 24시간, 90% 가 48시간 안에 끝난다. 고치려고 **심사에서 빼면 48시간이 다시 시작**된다 — 급하지 않은 것은 빼지 않고 다음 판에 싣는다 |

- ☑ 심사 결과를 기다린다 — **승인 2026-09-28.** 반려되면 **사유를 그대로 여기 적는다** — 다음에 같은 자리에
  안 걸리게
- ☑ 통과하면 `docs/roadmap.md` 의 *지금 어디까지* 를 갱신하고, 안정화 표에 날짜를 채운다 — S1~S12 모두 날짜가 있다 (2026-10-11 다시 봄)
- ☑ **TestFlight 는 그대로 둔다** — 다음 판을 만들 때 다시 쓴다 (1.0.1 부터 판마다 그대로 쓰고 있다)

---

## 6. 업데이트 판 내기 — 매번 이 순서 (2026-09-28 사용자 요청으로 정리)

> 1.0 이 나간 뒤의 판(1.0.1 · 1.0.2 · 1.1 …)은 모두 이 길로 간다. **첫 제출과 다른 점**: 스크린샷 · 설명 · 설문 ·
> 처리방침은 **지난 판에서 그대로 따라온다** — 바꿀 것만 바꾼다. 새로 적는 칸은 *이 버전의 새로운 기능*(한국어)과 *What’s New*(영어) 둘이다. 설명 · 그림을 갈 때는 그 판의 제출 순서에 적는다.

| 단계 | 누가 | 무엇 |
|---|---|---|
| **1. 모으기** | 사용자 → 세션 | 쓰다가 찾은 것을 번호로 쌓는다 (`08-feedback.md`). 5개 내외면 세션이 *착수할까요?* |
| **2. 만들기** | 세션 | *착수하자* → 코드 · 정답표 · CI 초록. **버전 번호**를 `project.yml` 의 `MARKETING_VERSION` 에서 올린다 (아래 규칙) |
| **3. TestFlight** | 세션 | `testflight.yml` 을 돌린다. **빌드 번호 = 그 실행 번호** (57, 58 …). 언제 뜨는지는 `docs/06-ci.md` §1 을 본다 |
| **4. 확인** | 사용자 | TestFlight 앱에서 설치 — **앱 스토어판 위에 덮어쓴다. 노트는 iCloud 폴더에 그대로.** 확인 목록 1~n → *확인 완료* |
| 4′. 고칠 것 | 세션 | 걸리면 같은 버전으로 다시 올린다 (빌드 58 · 59 …). **심사에 내기 전까지는 버전을 안 올린다** |
| **5. 새로운 기능 글** | 세션 → 사용자 | 세션이 초안을 쓰고 `Tools/store/count.py` 로 센다 (한도 4000자). 다른 앱 이름 · 없는 기능 금지 (CLAUDE.md §6) |
| **6. 제출** | 사용자 | App Store Connect → 앱 → **iOS 앱** 옆 **+** → 버전 번호(예 `1.0.1`) → *이 버전의 새로운 기능* 붙이기 → **빌드** 칸에서 확인한 빌드 고르기 → 오른쪽 위 언어 **English (U.S.)** → *What’s New* → 저장 → 출시 방식 **자동** · 단계적 출시 끔 · 평점 요약 초기화 고르지 않음 → **심사에 제출** → 세션에 알린다 (`main` 병합, CLAUDE.md §5) |
| **7. 심사** | 애플 | 업데이트는 보통 **하루 안팎.** 결과는 메일. 반려면 사유를 §5 처럼 여기 적고 대응 |
| **8. 출시** | 사용자 | **수동 출시**를 골랐으면 *개발자 출시 대기* → **이 버전 출시** (1.0 때와 같다). 자동을 골랐으면 승인 즉시 |
| **9. 받기** | 사용자 | 앱 스토어 → 프로필 → 업데이트 (자동 업데이트가 켜져 있으면 저절로). TestFlight 판을 쓰던 기기도 여기서 정식판으로 돌아온다 |
| **10. 다음 판 준비** | 세션 | 승인된 버전은 **닫힌다** — 같은 번호로는 TestFlight 에 더 못 올린다. 다음 착수 때 버전을 또 올린다 |

**버전 번호 규칙.** 지금은 `1.1.x` 로 올린다 (1.1.12). 눈에 띄는 기능 묶음이면 `1.2`. 빌드 번호는 신경 쓰지 않는다 — CI 가 매긴다.

**빌드를 고를 때 암호화 질문**이 나오면: `ITSAppUsesNonExemptEncryption = false` 를 이미 넣어 두어 보통은 안 묻는다.
물으면 *암호화 안 씀* (서버가 없고 접속은 iOS 의 HTTPS 뿐이다).

**출시 방식 — 업데이트는 자동을 권한다** (2026-09-28 사용자 질문으로 정리).

| 고를 것 | 뜻 | 언제 |
|---|---|---|
| **이 버전 자동 출시** (권함) | 승인되는 순간 나간다 | 고침이 든 판 — 기다릴 까닭이 없다. 이미 TestFlight 에서 확인했다 |
| 이 버전 수동 출시 | 승인 뒤 *개발자 출시 대기* — 내가 **이 버전 출시**를 눌러야 나간다 (1.0 이 이랬다) | 블로그 · 소식과 **나가는 시각을 맞추고** 싶을 때 |
| 날짜 지정 자동 출시 | 정한 날짜 **이후** 승인되면 그때 나간다 | 날짜가 정해진 행사가 있을 때. 심사가 늦으면 그 날짜를 넘긴다 |

**단계적 출시**(7일에 걸쳐 자동 업데이트를 늘리는 것)는 **끈다** — 쓰는 사람이 적은 지금은 이득이 없고, 고친 판이 늦게 퍼진다.

**얼마나 자주 내나 (2026-10-02 사용자 결정 — *너무 자주 업데이트해서 심사하는데 불이익이 생길 수도 있어?*).**
자주 낸다고 심사에서 불이익을 받지는 않는다 — 애플은 횟수를 제한하지 않고 판마다 따로 본다 (공개된 관행 기준, 문서를 다시 확인한 것은 아니다).
실제 비용은 따로 있다:

| 비용 | 어떻게 다루나 |
|---|---|
| 판마다 심사를 기다린다 (보통 하루 안팎). 앞 판이 심사 중이면 다음 판을 못 낸다 | **고치고 확인하는 일은 TestFlight 에서**, 앱 스토어에는 확인이 끝난 묶음만 낸다 |
| 심사 중인 판을 빼면 기다림이 처음부터 다시 시작된다 | 급하지 않은 것은 빼지 않고 **다음 판에** 싣는다 |
| 내용 없는 판이 잦으면 심사에서 물어볼 수 있다 | *새로운 기능* 글은 **실제로 바뀐 것만** 적는다 (CLAUDE.md §6) |
| 업데이트 알림이 잦다 | 앱 스토어 판은 **1~2주에 한 번** 정도로 모은다 |
| 평점 | 새 판을 낼 때 **평점 요약 초기화를 고르지 않는다** |

**예외 — 바로 낸다:** 자료가 사라지거나 저장이 안 되는 문제, 앱이 꺼지는 문제 (CLAUDE.md §3 과 같은 예외).
1.0 → 1.0.4 를 일주일에 다섯 판 낸 것은 출시 직후라 자연스러웠다. 이제부터는 위 간격으로 간다.

### 이 버전의 새로운 기능

> **1.1.38** (2026-12-20 — 361 새 폴더 화면). 글은 `docs/store/1.1.38-새로운-기능.txt` · 영어 `docs/store/1.1.38-whats-new-en.txt` (지난 판은 `docs/store/<판>-새로운-기능.txt`).
> 판이 바뀌면 이 울타리 안만 갈아 끼운다 — `Tools/store/count.py` 가 센다. 영어 칸은 §1-영어 의 *What’s New*.
> 앱이 **실제로 하는 일**만 적었다 (CLAUDE.md §6).

```
• 하위 항목이 있는 아홉째 항목에서 엔터를 치면 하위 항목이 새 10번 항목 아래에 그대로 남습니다.
• 하위 항목이 있는 항목의 번호나 글머리표를 지우면 하위 항목이 한 단계 밖으로 나오고 번호가 맞게 다시 매겨집니다.
• 1이 아닌 번호로 시작하는 목록에서 첫 항목의 번호를 지워도 아래 항목들이 목록으로 남습니다.
```

