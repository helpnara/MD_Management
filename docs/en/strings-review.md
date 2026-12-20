# 영문판 화면 문구 — 검토 표 (219)

> `python3 Tools/l10n/build.py` 가 만든다 — **이 파일을 고치지 말고** `Tools/l10n/en.json` 을 고친다.
> 2026-10-07 사용자 결정: 세션이 쓰고 사용자가 읽고 고친다. `❓` 는 아직 번역이 없는 문구.
> `%lld` · `%@` 는 앱이 숫자 · 이름을 끼워 넣는 자리다 (`↵` 는 줄바꿈).

## 앱

| 한국어 | English |
|---|---|
|  |  |
| ↵↵다른 폴더의 노트에 이 폴더 안을 가리키는 링크가 %lld개 있습니다. %@ 그 링크는 열리지 않습니다. | ↵↵Links from notes in other folders that point inside this folder: %lld. %@ these links will stop working. |
| ↵↵다른 폴더의 노트에 이 폴더 안을 가리키는 링크가 %lld개 있습니다. 이름을 바꾸면서 함께 고칩니다. | one: ↵↵%lld link from notes in other folders points inside this folder. It will be updated to match the new name. / other: ↵↵%lld links from notes in other folders point inside this folder. They will be updated to match the new name. |
|  다른 폴더의 노트에서 이 폴더 안을 가리키는 링크 %lld개도 함께 고칩니다. | one:  %lld link from notes in other folders that points inside this folder will also be updated. / other:  %lld links from notes in other folders that point inside this folder will also be updated. |
| %.2f초 | %.2fs |
| %.2f초 (읽기 %.2f · 그리기 %.2f · 가리키는 노트 %.2f) | %.2fs (read %.2f · render %.2f · linking notes %.2f) |
| %@ (맨 위) | %@ (Top Level) |
| %@ (충돌 %@) | %@ (Conflict %@) |
| %@ · %@ | %@ · %@ |
| %@ · %@ 함께 든 노트 %lld개 | Notes with %1$@ and %2$@: %3$lld |
| %@ — 새 노트 | %@ — New Note |
| %@ 거르기 풀기 | Clear Filter: %@ |
| %@ 과 그 노트만 쓰던 첨부를 완전히 지웁니다. 되돌릴 수 없습니다. 지우려면 %@ 라고 입력하세요. | Permanently deletes %@ and any attachments used only by that note. This can't be undone. To delete, type %@. |
| %@ 노트 %lld개 | %1$@, %2$lld notes |
| %@ 에 새 폴더를 만들고 %@ 을 그 안으로 옮깁니다. 폴더는 두 단계까지라 맨 위나 맨 위 폴더 안에만 만듭니다. 같은 이름이 있으면 뒤에 번호를 붙입니다. | Creates a new folder in %1$@ and moves %2$@ into it. Folders go two levels deep, so you can create one only at the top or inside a top-level folder. If the name is taken, a number is added. |
| %@ 에 새 폴더를 만듭니다. 폴더는 두 단계까지라 맨 위나 맨 위 폴더 안에만 만듭니다. 같은 이름이 있으면 뒤에 번호를 붙입니다. | Creates a new folder in %@. Folders go two levels deep, so you can create one only at the top or inside a top-level folder. If the name is taken, a number is added. |
| %@ 을 폴더 안 .trash 로 옮깁니다. 설정 → 휴지통에서 되돌릴 수 있습니다. | Moves %@ to the hidden .trash folder. You can restore it from Settings → Trash. |
| %@ 을 휴지통으로 옮길까요? | Move %@ to Trash? |
| %@ 의 새 이름입니다. 확장자는 안 적어도 됩니다. | Enter a new name for %@. You don't need to include the extension. |
| %@ 켜짐 | %@, On |
| %@ 폴더를 되돌렸습니다 — 노트 %lld개 · 첨부 %lld개. | Restored the %@ folder — notes: %lld · attachments: %lld. |
| %@ 폴더에서 %lld개를 되돌리지 못했습니다. 휴지통에 남아 있습니다. | Couldn't restore %2$lld items from the %1$@ folder. They're still in the Trash. |
| %@ 폴더와 안의 노트 %lld개를 폴더 안 .trash 로 옮깁니다. 안의 폴더도 함께 갑니다. 설정 → 휴지통에서 노트를 되돌리면 폴더도 다시 생깁니다.%@ | Moves the folder %@ and the notes inside it (%lld) to the hidden .trash folder, along with any folders inside. Restoring a note from Settings → Trash brings its folder back.%@ |
| %@ 폴더의 노트 %lld개와 첨부를 완전히 지웁니다. 다른 노트가 쓰는 첨부는 남깁니다. 되돌릴 수 없습니다. 지우려면 %@ 라고 입력하세요. | Permanently deletes the %1$@ folder's notes (%2$lld) and attachments. Attachments other notes use are kept. This can't be undone. To delete, type %3$@. |
| %@ 폴더의 새 이름입니다. 안의 노트는 그대로 따라갑니다.%@ | Enter a new name for the folder %@. The notes inside move with it.%@ |
| %@, 노트 %lld개 | %1$@, %2$lld notes |
| %@, 노트 %lld개, 새로 나옴 | %1$@, %2$lld notes, new |
| %@, 노트 %lld개, 앞 기간보다 늘어남 | %1$@, %2$lld notes, up from the previous period |
| %@, 함께 든 노트 %lld개 | %1$@, together in %2$lld notes |
| %lld | %lld |
| %lld개 | %lld |
| %lld개 · %@ | %lld · %@ |
| %lld개 · 거기까지만 셌습니다 | %lld · counted up to here only |
| %lld개 · 안 받은 노트가 많아 내려받지 않음 | %lld · not downloading (too many notes not yet downloaded) |
| %lld개는 아직 받는 중입니다. iCloud 가 이어서 받습니다. | %lld are still downloading. iCloud will keep going. |
| %lld개를 내렸습니다. %lld개는 아직 iCloud 에 다 올라가지 않아 못 내렸습니다 — 조금 뒤 다시 누르세요. | Removed %1$lld. %2$lld haven’t finished uploading to iCloud yet, so they stayed. Try again in a moment. |
| %lld개를 이 기기에서 내렸습니다. iCloud 에는 그대로 있습니다. | Removed %lld from this device. They’re still in iCloud. |
| %lld개를 찾을 수 없어 빼고 보냅니다. | one: %lld attachment couldn’t be found and will be left out. / other: %lld attachments couldn’t be found and will be left out. |
| %lld자 | one: %lld character / other: %lld characters |
| %lld째 줄 | Line %lld |
| (빈 파일) | (Empty File) |
| **%@** 을 옮깁니다. 지금 있는 폴더는 고를 수 없습니다. | Moving **%@**. The folder it's in now can't be chosen. |
| **%@** 폴더를 안의 노트 · 폴더와 함께 옮깁니다. 같은 이름이 있으면 뒤에 번호를 붙입니다. 노트 안의 링크는 새 자리에 맞게 고칩니다. | Moves the folder **%@** with all its notes and folders. If the name is taken, a number is added. Links inside the notes are updated for the new location. |
| **Slow Margin 폴더 안의 파일이면 그 노트가 바로 열립니다.** 폴더 밖의 파일이면 가져올지 묻습니다. | **Files inside the Slow Margin folder open right away.** For files outside it, you'll be asked whether to import them. |
| **···** 의 **노트 정보**(⌘⇧I)에 글자 · 낱말 · 문단 · 할 일 · 읽는 시간이 있습니다. 마크다운 표시는 세지 않고 보이는 글만 셉니다. | **Note Info** in the **···** menu (⌘⇧I) shows characters, words, paragraphs, tasks, and reading time. Markdown markup isn’t counted — only the text you see. |
| **···** 의 **머리글로 건너뛰기**(⌘⇧O)에 이 노트의 머리글(`#` 으로 시작하는 줄)이 단계별로 보입니다. 누르면 읽기 · 쓰기 화면 모두 그 자리로 갑니다. | **Jump to Heading** in **···** (⌘⇧O) lists this note's headings (lines starting with `#`) by level. Tap one to go there, in both reading and writing. |
| **공유** → 목록에서 **느린 여백** 을 고릅니다. | Tap **Share**, then choose **Slow Margin**. |
| **넣기 → 문서 첨부** 창이 열 때마다 같은 폴더에서 열려 위 폴더로 못 나가고, 제목 옆 **⌄** 에 **최근 삭제된 항목** 하나만 보이면 아이폰이 지운 폴더를 마지막 자리로 기억한 것입니다. **파일** 앱 → **둘러보기** → **최근 삭제된 항목** 에서 그 폴더를 **복구**하거나 **삭제**하면 풀립니다. | If **Insert → Attach Document** keeps opening in the same folder, you can't go up to other folders, and the **⌄** next to the title shows only **Recently Deleted**, your iPhone remembered a deleted folder as its last location. In the **Files** app, go to **Browse → Recently Deleted** and **Recover** or **Delete** that folder to fix it. |
| **단축어** 앱에 **새 노트** 와 **마지막 노트 열기** 가 저절로 들어 있습니다. 단축어를 만들어 홈 화면 · 동작 버튼 · Siri 로 부를 수 있습니다. 새 노트는 지금 보는 폴더에(앱이 꺼져 있었으면 그 앱이 처음 여는 폴더에) 만들어지고, 마지막 노트 열기는 설정과 상관없이 마지막으로 보던 노트를 엽니다. | The **Shortcuts** app already includes **New Note** and **Open Last Note**. Make a shortcut to run them from the Home Screen, the Action button, or Siri. New Note is created in the folder you are viewing (or the folder the app opens first, if it was closed); Open Last Note opens the note you viewed last, whatever the setting. |
| **되돌리기**는 원래 있던 폴더로 돌려놓습니다. 줄을 왼쪽으로 밀면 **영구 삭제**할 수 있습니다. 영구 삭제는 되돌릴 수 없어 확인 문구를 입력해야 합니다. 노트를 영구 삭제하면 **그 노트만 쓰던 첨부**도 함께 지워집니다. | **Restore** puts a note back in its original folder. Swipe left on a row to **delete it permanently**. Because this can't be undone, you'll be asked to type a confirmation word. Permanently deleting a note also deletes **any attachments used only by that note**. |
| **비우기**를 하면 첨부도 모두 지워집니다. | **Empty** also deletes all attachments. |
| **이미 마크다운을 모아 둔 폴더**를 그대로 열 수 있습니다. 내보낸 폴더 가져오기는 같은 이름의 새 폴더로 들여옵니다. 자세한 것은 아래 **사용법**에 있습니다. | You can open **a folder where you already keep Markdown** as it is. Importing an exported folder brings it in as a new folder with the same name. See **Guide** below for details. |
| **첫 줄을 파일명으로**는 앱에서 고친 노트의 파일 이름을 첫 줄 제목에 맞춥니다 — 파일 이름을 바꾸는 유일한 설정이라 켤 때 한 번 더 묻습니다. 공유는 첨부가 없으면 `.md` 하나, 있으면 `.zip` 하나로 보냅니다. | **First Line as File Name** renames notes you edit in the app to match their first-line title — it's the only setting that renames files, so it asks once when you turn it on. Sharing sends one `.md` file, or one `.zip` if there are attachments. |
| . 되돌리기로 무를 수 있습니다. | . You can undo this. |
| 1년 | 1 Year |
| 3개월 | 3 Months |
| 4주 | 4 Weeks |
| CP949 (예전 한글 윈도) | CP949 (legacy Korean Windows) |
| [마크다운 갈래]↵ | [Markdown]↵ |
| [첨부]↵ | [Attachments]↵ |
| [평문]↵ | [Plain text]↵ |
| `규모 시험` 폴더에 노트를 만듭니다 (어느 것이든 합쳐 약 20MB — 1,000 · 3,000 개는 작은 노트). **iCloud 가 그만큼을 올립니다** — 데이터와 시간이 듭니다. 이미 있으면 뒤에 이어 붙입니다. 만든 뒤 위의 `목록 읽기` · `마지막 갱신` · `마지막 열기` · `마지막 검색` 을 보면 규모에서 어디가 느린지 잴 수 있습니다. **이 기기에서 내리기**는 노트를 iCloud 에만 남깁니다 — 새 기기처럼 안 받은 노트가 많을 때를 볼 수 있습니다 (다 올라간 뒤에만 내려집니다). 지우기는 휴지통으로 갑니다. | Creates notes in a `Scale Test` folder (about 20MB in total either way — the 1,000 and 3,000 options use small notes). **iCloud uploads all of it** — it costs data and time. If the folder already exists, new notes are appended. Afterwards, `List read`, `Last refresh`, `Last open` and `Last search` above show where the app slows down at scale. **Remove from This Device** keeps the notes only in iCloud, so you can see what happens when many notes aren’t downloaded yet (only notes that have finished uploading can be removed). Deleting moves it to the trash. |
| `규모 시험` 폴더에 약 20MB 를 만듭니다. iCloud 가 그만큼을 올립니다 — 데이터와 시간이 듭니다. 지울 때는 휴지통으로 갑니다. | Creates about 20 MB in a folder named `규모 시험`. iCloud will upload all of it, which uses data and takes time. Deleting moves it to the Trash. |
| `첨부 시험.md` 와 `assets` 의 사진 둘을 만들고 **읽기 모드로 엽니다.** 사진 셋이 다 보이면 첨부가 제대로 도는 것입니다. 만든 파일은 언제든 지우셔도 됩니다. | Creates `첨부 시험.md` and two photos in `assets`, then **opens it in reading mode.** If all three photos show, attachments work. You can delete the files any time. |
| `큰 노트 시험.md` 를 300줄 · 20KB 안팎으로 만들고 **편집기로 엽니다.** 커서를 위아래로 훑어 지연이나 튐이 없으면 통과입니다. 만든 파일은 언제든 지우셔도 됩니다. | Creates `큰 노트 시험.md` with about 300 lines (20 KB) and **opens it in the editor.** Move the cursor up and down — if nothing lags or jumps, it passes. You can delete the file any time. |
| `파일` 앱에서 `.md` 파일을 **길게 누릅니다**. | In the Files app, **touch and hold** a `.md` file. |
| `파일` 앱에서 열기 | Open in the Files App |
| fallback.untitled | Untitled |
| iCloud 가 다른 기기의 글을 따로 두었습니다. %lld개를 (충돌 …) 사본으로 꺼냈습니다. | one: iCloud kept a separate version from another device. It was saved as %lld (conflict …) copy. / other: iCloud kept separate versions from other devices. They were saved as %lld (conflict …) copies. |
| iCloud 를 잡았나 | iCloud Available |
| iCloud 에서 받는 중이라 아직 저장하지 않았습니다. 잠시 뒤 다시 저장합니다. | This note is still downloading from iCloud, so it hasn't been saved yet. It will be saved shortly. |
| iCloud 에서 받는 중입니다 | Downloading from iCloud… |
| iCloud 에서 받는 중입니다. 다 받은 뒤에 공유할 수 있습니다. | Downloading from iCloud. You can share it once the download finishes. |
| iCloud 에서 아직 받지 않은 노트가 있어 셀 수 없습니다. 그 노트가 쓰는 첨부일 수 있습니다. 노트를 모두 받은 뒤 다시 열어 주세요. | Some notes haven't downloaded from iCloud yet, so attachments can't be counted — they may be used by those notes. Open this again once all notes have downloaded. |
| iCloud 폴더 다시 찾기 | Look for iCloud Folder Again |
| iCloud 폴더로 옮겨 탔습니다. 그 전에 이 기기 안에 만든 노트 %lld개는 그대로 있습니다 — 파일 앱의 나의 iPhone 에서 찾을 수 있습니다. | one: Switched to the iCloud folder. %lld note made on this device before that is still there — find it in the Files app under On My iPhone. / other: Switched to the iCloud folder. %lld notes made on this device before that are still there — find them in the Files app under On My iPhone. |
| iCloud 폴더를 쓰지 못하고 있습니다 | Can't Access the iCloud Folder |
| iCloud 폴더를 쓰지 못하고 있습니다 · 눌러서 보기 | Can't access the iCloud folder · Tap for details |
| iOS 가 주는 것 | Provided by iOS |
| iOS 에는 **확장자마다 기본 앱을 정하는 설정이 없습니다.** `설정 → 앱 → 기본 앱` 은 브라우저 · 메일 · 메시지 같은 것만 다룹니다. 앱이 스스로를 기본으로 만드는 방법도 없습니다.↵↵느린 여백 은 자기가 마크다운을 다룰 수 있다고 iOS 에 알려 둡니다. 그래서 **공유** 와 **다음으로 열기** 목록에 뜹니다. `파일` 앱이 `다음으로 열기` 를 보여 준다면 거기서도 고를 수 있습니다.↵↵평소 쓰는 노트는 **Slow Margin 폴더 안**에 두시는 편이 낫습니다. 그 안의 파일은 앱이 그대로 고치고 저장합니다. | iOS **doesn't let you choose a default app for each file type.** Settings → Apps → Default Apps only covers things like browsers, mail and messaging, and apps can't set themselves as the default.↵↵Slow Margin tells iOS that it can open Markdown, so it appears in the **Share** and **Open In** lists. If the Files app offers Open In, you can choose it there too.↵↵For everyday notes, it's best to keep them **inside the Slow Margin folder**, where the app edits and saves files in place. |
| table.header | Header |
| 가져오기 | Import |
| 가져오면 **복사본**이 내 폴더에 생깁니다. 원본은 그대로 둡니다. 같은 이름이 있으면 뒤에 번호를 붙입니다. | Importing adds a **copy** to your folder and leaves the original as is. If the name is taken, a number is added. |
| 가져오지 못했습니다: %@ | Couldn't import: %@ |
| 가져올까요? | Import This File? |
| 갈래 | Types |
| 같이 옮길 첨부를 세는 중 | Counting attachments to move along |
| 거르기 풀기 | Clear Filter |
| 걸린 시간 · 경로 | Timings · Path |
| 검색 색인을 만드는 중 | Building the search index |
| 결과 | Result |
| 겹친 번호를 지웠습니다 | Removed duplicate numbering |
| 겹침이 너무 깊은 글이라 글자 그대로 보여 줍니다. | This note is nested too deeply to format, so it’s shown as plain text. |
| 고른 폴더 | Chosen folder |
| 고른 폴더가 휴지통에 가거나 사라져 기본 iCloud 폴더로 돌아왔습니다. 설정 → 폴더에서 다시 고를 수 있습니다. | The chosen folder was moved to the Trash or disappeared, so the app went back to the default iCloud folder. You can choose again in Settings → Folder. |
| 고른 폴더를 더는 열 수 없어 %@ 폴더로 돌아왔습니다. 설정 → 폴더에서 다시 고를 수 있습니다. | The chosen folder can no longer be opened, so the app switched back to: %@. You can choose again in Settings → Folder. |
| 고른 폴더를 쓰고 있습니다. 돌아가기를 눌러도 파일은 지워지지 않습니다 — 앱이 보는 곳만 바뀝니다. | You're using a folder you chose. Going back doesn't delete any files — only where the app looks changes. |
| 고른 폴더에 노트(.md · .txt)가 없습니다. 압축 파일이면 파일 앱에서 먼저 눌러 풀어 주세요. | The chosen folder has no notes (.md · .txt). If it's a zip file, tap it in the Files app first to unzip it. |
| 고정 | Pin |
| 고정 해제 | Unpin |
| 고정된 노트 | Pinned Notes |
| 고정됨 | Pinned |
| 고치고 옮기기 | Update and Move |
| 고친 때 | Modified |
| 공유 | Share |
| 공유로 받은 것 %lld개는 새 노트로, %lld개는 고른 노트 끝에 넣었습니다. | Added shared items: %lld as new notes, %lld to the end of the chosen note. |
| 공유로 받은 것 %lld개를 %@ 노트 끝에 덧붙였습니다. | Added shared items to the end of %2$@ (%1$lld). |
| 공유로 받은 것 %lld개를 고른 노트 끝에 덧붙였습니다. | Added shared items to the end of the chosen notes (%lld). |
| 공유로 받은 것을 넣는 중 | Adding shared items |
| 공유로 받은 글 %lld개를 %@ 폴더에 새 노트로 넣었습니다. | Added shared items to the %2$@ folder as new notes (%1$lld). |
| 공유로 받은 글 %lld개를 넣지 못했습니다. 다음에 앱을 열 때 다시 넣습니다. | one: Couldn't add %lld shared item. The app will try again next time it opens. / other: Couldn't add %lld shared items. The app will try again next time it opens. |
| 공유할 때 링크된 노트도 넣기 | Include Linked Notes When Sharing |
| 공유할 파일을 만들지 못했습니다: %@ | Couldn't create the file to share: %@ |
| 공유할 파일을 묶는 중 | Packing files to share |
| 구절 — 자주 붙여 쓰는 말 | Phrases — Words You Often Write Together |
| 굵게 | Bold |
| 굵게 · 기울임 · 링크는 고른 글자를 감싸고, 고른 것이 없으면 표시만 넣습니다. 날짜 · 시각은 커서 자리에 제 줄로 들어갑니다. | Bold, Italic and Link wrap the selected text, or insert just the markers when nothing is selected. Date & Time goes in on its own line at the cursor. |
| 굵게 · 제목 같은 마크다운 표시와 링크 주소는 세지 않고, 읽는 사람이 보는 글만 셉니다. 읽는 시간은 공백을 뺀 500자에 1분으로 셉니다. | Markdown markup such as bold or headings and link addresses aren’t counted — only the text a reader sees. Reading time assumes 500 characters per minute, not counting spaces. |
| 규모 시험 | Scale Test |
| 규모 시험 노트를 기기에서 내리는 중 | Removing scale test notes from this device |
| 규모 시험 노트를 만드는 중 | Creating scale test notes |
| 규모 시험 노트를 이 기기에서 내리기 | Remove Scale Test Notes from This Device |
| 규모 시험 자료를 만들지 못했습니다: %@ | Couldn't create the scale test data: %@ |
| 규모 시험 폴더 지우기 | Delete Scale Test Folder |
| 규모 시험 폴더를 지우지 못했습니다: %@ | Couldn't delete the scale test folder: %@ |
| 규모 시험 폴더를 휴지통으로 옮겼습니다. 설정 → 휴지통에서 영구히 지울 수 있습니다. | Moved the scale test folder to the Trash. You can delete it permanently from Settings → Trash. |
| 규모 시험 폴더를 휴지통으로 옮기는 중 | Moving the scale test folder to Trash |
| 그 폴더를 열지 못했습니다: %@ | Couldn't open that folder: %@ |
| 그냥 옮기기 | Just Move |
| 그래도 보내기 | Send Anyway |
| 글 | Text |
| 글 안에서 `[[` 를 치고 제목을 이어 치면 노트 목록이 뜹니다. 고르면 그 노트로 가는 링크가 들어갑니다. 읽기 화면에서 그 링크를 누르면 그 노트로 갑니다. | Type `[[` in your text and keep typing a title to see a list of notes. Pick one to insert a link to it. In reading mode, tapping the link takes you to that note. |
| 글 안의 `#태그` 는 색이 붙고, 읽기 화면에서 누르면 그 태그가 든 노트를 찾습니다. 찾기 칸에 `#태그` 를 쳐도 같습니다. | A `#tag` in your text is colored, and tapping it in Read mode finds every note with that tag. Typing `#tag` in the search field does the same. |
| 글 칸이면 어느 앱에서나 같은 글쇠입니다. 아이패드는 화면 맨 위를 아래로 쓸어내려 메뉴 막대를 열면 **노트** · **글쓰기** 메뉴에 단축키가 함께 적혀 있습니다. | These work in any text field, in any app. On iPad, swipe down from the top of the screen to open the menu bar — the **Notes** and **Writing** menus list each shortcut. |
| 글머리표 | Bulleted List |
| 글쓰기 | Writing |
| 글을 고르고 편집 도구 띠의 **형광펜** 단추를 누르면 바탕이 칠해집니다. 파일에는 `==글==` 로 적힙니다. 이 꼴을 읽는 다른 앱에서도 칠해져 보이지만, 못 읽는 앱에서는 `==` 가 글자 그대로 보입니다. 다시 누르면 지워집니다. | Select text and tap **Highlight** on the formatting bar to shade it. The file stores it as `==text==`. Other apps that read this form show it shaded too; apps that don't show the `==` as plain characters. Tap again to remove it. |
| 글자 (공백 빼고) | Characters (No Spaces) |
| 글자 (공백 포함) | Characters (With Spaces) |
| 금고 파일 | Files in folder |
| 기간 | Period |
| 기간을 늘려 보세요. | Try a longer period. |
| 기록 | Notes |
| 기본 iCloud 폴더로 돌아가기 | Back to Default iCloud Folder |
| 기울임 | Italic |
| 끝낸 일 | Done |
| 날짜 · 시각 | Date & Time |
| 낱말 | Words |
| 내려받지 않은 노트 %lld개는 빠졌습니다 | %lld notes not yet downloaded are left out |
| 내어쓰기 | Decrease Indent |
| 넣기 | Insert |
| 노트 | Notes |
| 노트 %lld개 | one: %lld note / other: %lld notes |
| 노트 %lld개 · 첨부 %lld개 | Notes: %lld · Attachments: %lld |
| 노트 %lld개 · 첨부 %lld개를 %@ 폴더로 가져왔습니다. 고른 폴더는 그대로 있습니다. | Imported notes: %lld · attachments: %lld into the %@ folder. The chosen folder is unchanged. |
| 노트 %lld개 · 첨부 %lld개를 가져왔고, 가져오지 못한 것이 있습니다: %@ | Imported notes: %lld · attachments: %lld. Some items couldn't be imported: %@ |
| 노트 %lld개 만들기 (작은 노트 · 약 20MB) | Create %lld notes (small notes · about 20MB) |
| 노트 %lld개는 그 사이 바뀌어 고치지 못했습니다 | one: %lld note had changed in the meantime and couldn't be updated / other: %lld notes had changed in the meantime and couldn't be updated |
| 노트 %lld개를 만들까요? | Create %lld notes? |
| 노트 %lld개에서 | From %lld notes |
| 노트 300개 만들기 (약 20MB) | Create 300 Notes (about 20 MB) |
| 노트 목록 차례 | Note List Order |
| 노트 안에서 찾기 | Find in Note |
| 노트 옮기기 | Moving Notes |
| 노트 잇기 | Linking Notes |
| 노트 정보 | Note Info |
| 노트 줄을 왼쪽으로 밀어 **이동**(아이패드는 폴더로 끌어다 놓기). 폴더 안을 가리키는 링크가 있으면 묻습니다 — **고치고 옮기기**는 이 노트만 쓰는 사진을 새 폴더로 함께 옮기고 링크를 맞춥니다. **그냥 옮기기**는 본문도 파일도 그대로 둡니다. | Swipe a note row left and tap **Move** (on iPad, drag it onto a folder). If the note links to files in its folder, you're asked: **Update and Move** moves the photos only this note uses into the new folder and updates the links; **Just Move** leaves both the text and the files as they are. |
| 노트 지도 | Note Map |
| 노트 지도를 만들 수 없습니다 | Can't Build the Note Map |
| 노트가 쌓이면 자주 쓴 말이 여기에 보입니다. | As your notes grow, the words you use often will appear here. |
| 노트가 없습니다 | No Notes |
| 노트를 가져오는 중 | Importing notes |
| 노트를 고르세요 | Select a Note |
| 노트를 만들지 못했습니다: %@ | Couldn't create the note: %@ |
| 노트를 열 때 읽기 모드로 | Open Notes in Reading Mode |
| 노트를 옮기는 중 | Moving the note |
| 노트를 읽어 세는 중입니다 | Counting notes… |
| 누르면 번호와 글머리표를 바꿉니다. 길게 누르면 모양을 고릅니다 | Tap to switch between numbered and bulleted. Touch and hold to choose a style. |
| 누르면 이 알림을 닫습니다 | Dismisses this notice |
| 눌러서 미리 보고, 줄을 왼쪽으로 밀어 **휴지통으로** 옮깁니다. 파일 이름이 어느 노트에든 적혀 있으면 쓰는 것으로 보고 여기 넣지 않습니다. | Tap to preview. Swipe left on a row to move it **to the Trash**. Files whose names appear in any note are considered in use and aren't listed. |
| 느린 여백 %@ (%@) | Slow Margin %1$@ (%2$@) |
| 느린 여백 을 열고 마지막으로 보던 노트를 엽니다. | Opens Slow Margin and opens the note you viewed last. |
| 느린 여백 을 열고 지금 폴더에 새 노트를 만듭니다. | Opens Slow Margin and creates a new note in the current folder. |
| 다른 곳에서 옮겨 온 글에 보이지 않는 줄바꿈 · 빈칸 글자가 있으면 붙여 넣을 때 저절로 고칩니다. 이미 들어온 노트는 오른쪽 위 **···** 메뉴의 **줄바꿈 고치기**로 고칩니다 — 고칠 글자가 있을 때만 보입니다. 제목과 목록이 제 모양으로 섭니다. | Text brought in from elsewhere can contain hidden line-break and space characters; pasting fixes them automatically. For notes already in your folder, choose **Fix Line Breaks** from the **···** menu at the top right — it appears only when there's something to fix. Headings and lists then show up as they should. |
| 다른 기기에서 고친 노트입니다. 내 글은 %@ 로 나란히 저장했습니다. | This note was changed on another device. Your version was saved alongside it as %@. |
| 다른 노트 앱이 노트마다 폴더 하나(노트 + 첨부 폴더)로 내보낸 것을 설정 → 폴더에서 **같은 이름의 새 폴더**로 들여옵니다 — 노트는 한 폴더에 나란히, 사진은 그 안 `assets` 로, 링크는 새 자리에 맞춰. 압축 파일이면 `파일` 앱에서 먼저 눌러 풀어 주세요. 고른 폴더는 그대로 남습니다. | When another notes app exports one folder per note (the note plus an attachments folder), Settings → Folder brings it in as **a new folder with the same name** — notes side by side in one folder, photos in its `assets` folder, links updated. If it's a zip file, tap it in the Files app first to unzip it. The chosen folder stays as it is. |
| 다른 노트가 쓰는 첨부 %lld개는 남겼습니다. 되돌리면 그 노트에서 다시 보입니다. | one: Kept %lld attachment that another note uses. Restore it and it shows in that note again. / other: Kept %lld attachments that other notes use. Restore them and they show in those notes again. |
| 다른 폴더 고르기 | Choose Another Folder |
| 다른 폴더로 옮기기 | Move to Another Folder |
| 다음 · 이전 찾은 곳 | Next · Previous Match |
| 다음 노트 | Next Note |
| 다음 찾은 곳 | Next Match |
| 단축어 | Shortcuts |
| 단축키 | Shortcuts |
| 닫기 | Close |
| 더 보기 | More |
| 더 보기 (%lld줄) | Show More (%lld Lines) |
| 덧붙일 노트를 찾지 못해 공유로 받은 글 %lld개를 %@ 폴더에 새 노트로 넣었습니다. | Couldn’t find the note to add to, so shared items went into the %2$@ folder as new notes (%1$lld). |
| 도움 | Help |
| 되돌리기 | Restore |
| 되돌리는 중 | Restoring |
| 되돌리지 못했습니다: %@ | Couldn't restore: %@ |
| 되살리기 | Restore |
| 두 말이 함께 든 노트만 | Only Notes with Both Words |
| 두드러진 순 | Standout |
| 둘러보기 자료입니다 · 실제 파일이 아닙니다 | Sample notes · Not your files |
| 들여쓰기 | Increase Indent |
| 띠 시험 | Banner Test |
| 링크 | Link |
| 링크 %lld개를 %@ 고쳤습니다 | Links updated %2$@: %1$lld |
| 링크 %lld개를 이 노트에서 열리도록 고쳤습니다 | one: Updated %lld link so it opens from this note / other: Updated %lld links so they open from this note |
| 링크 · 사진 | Links · Photos |
| 링크 살펴보기 | Review Links |
| 링크가 가리키는 노트가 폴더에 없습니다: %@ | The note this link points to isn't in the folder: %@ |
| 링크를 고칠까요? | Update Links? |
| 마지막 갱신 | Last Index Update |
| 마지막 검색 | Last Search Time |
| 마지막 노트 열기 | Open Last Note |
| 마지막 붙여넣기 | Last Paste |
| 마지막 열기 | Last open |
| 마지막 오류 | Last error |
| 마크다운으로 내보낸 폴더 가져오기 | Import an Exported Markdown Folder |
| 만드는 중 %lld / %lld | Creating %lld of %lld… |
| 만들 곳 | Location |
| 만들고 옮기기 | Create and Move |
| 만들기 | Create |
| 많이 쓴 순 | Most Used |
| 말을 누르면 그 말이 가운데로 옵니다. 길게 누르면 두 말이 함께 든 노트만 봅니다. | Tap a word to move it to the center. Touch and hold to see only notes that contain both words. |
| 맨 위 | Top Level |
| 머리글로 건너뛰기 | Jump to Heading |
| 모두 고르기 | Select All |
| 모두 휴지통으로 | Move All to Trash |
| 모든 노트에서 찾기 | Search All Notes |
| 모든 사진 · 파일을 어느 노트든 가리키고 있습니다. | Every photo and file is linked from at least one note. |
| 목록 모양 | List Style |
| 목록 읽기 | List Load Time |
| 목록 해제 | Remove List |
| 문단 | Paragraphs |
| 문서 | Document |
| 문서 첨부 | Attach Document |
| 문서 첨부 창이 한 폴더에 갇힐 때 | When the Attach Document window is stuck in one folder |
| 문제 | Issues |
| 문제를 알릴 때 이것을 붙여 주세요. 글과 사진은 담기지 않습니다 — 폴더 종류 · 파일 수 · 판 번호뿐입니다. | Include this when reporting a problem. It doesn't contain your writing or photos — only the folder type, file counts and app version. |
| 미리보기 | Preview |
| 바꾸기 | Rename |
| 받는 중 | Downloading |
| 받은 글 | Inbox |
| 받은 글 %@ | Shared %@ |
| 번호 | Numbered List |
| 보이지 않는 줄바꿈 · 빈칸 글자 %lld개를 고쳤습니다 | one: Fixed %lld hidden line break or space character / other: Fixed %lld hidden line break and space characters |
| 복사 | Copy |
| 복사했습니다 | Copied |
| 붙여넣기가 이상하게 바뀌었을 때 이것을 복사해 보내 주세요. **붙여넣은 글이 그대로 담깁니다** — 앱을 끄면 사라집니다. | If a paste came out wrong, copy this and send it to us. **It contains the pasted text as is** — it's cleared when you quit the app. |
| 붙여넣은 서식 복사 | Copy Pasted Formatting |
| 붙여넣은 첨부 %lld개를 저장하지 못했습니다. | one: Couldn't save %lld pasted attachment. / other: Couldn't save %lld pasted attachments. |
| 비우기 | Empty |
| 사람 — 참고 | People — For Reference |
| 사용법 | Guide |
| 사진 %lld장을 넣지 못했습니다 | one: Couldn't add %lld photo / other: Couldn't add %lld photos |
| 사진 · 첨부 | Photos · Attachments |
| 사진 · 파일 %lld개를 노트 옆 assets 폴더에 넣었습니다 | one: Saved %lld photo or file to the assets folder next to the note / other: Saved %lld photos and files to the assets folder next to the note |
| 사진을 넣는 중 | Adding photos |
| 사진을 저장하는 사이 다른 노트로 넘어가 본문에는 넣지 않았습니다. 사진은 %@ 옆 assets 폴더에 있습니다. | You moved to another note while the photos were being saved, so they were not added to the text. The photos are in the assets folder next to %@. |
| 사진첩에서 | Photo Library |
| 살펴보기 | Review |
| 상태 | Status |
| 새 노트 | New Note |
| 새 노트 이름을 오늘 날짜로 | Name New Notes with Today’s Date |
| 새 노트를 만들지 못했습니다.  | Couldn't create a new note.  |
| 새 이름에 맞게 | to match the new name |
| 새 자리에 맞게 | to match the new location |
| 새 폴더 | New Folder |
| 새 폴더 만들고 옮기기 | New Folder and Move |
| 새로 | New |
| 새로 옴 | New |
| 색인 다시 만들기 | Rebuild Index |
| 색인 크기 | Index Size |
| 색인된 노트 | Indexed Notes |
| 색인은 캐시입니다. 검색이 이상하면 다시 만드세요 — 파일은 건드리지 않습니다. 쓰는 곳 · 폴더 이름 · 판은 설정 화면에 있습니다. | The index is a cache. If search misbehaves, rebuild it — your files are never touched. Storage, folder name and version are on the Settings screen. |
| 색인을 만드는 중입니다 | Building the index… |
| 색인이 아직 준비되지 않았습니다. 잠시 뒤 다시 열어 보세요. | The search index isn't ready yet. Try again in a moment. |
| 서식 글 길이 | Formatted Text Length |
| 서식을 마크다운으로 바꿨습니다. 되돌리기로 무를 수 있습니다. | Converted the formatting to Markdown. You can undo this. |
| 설정 | Settings |
| 설정 → 휴지통에서 되돌릴 수 있습니다. | You can restore it from Settings → Trash. |
| 설정 앱 → 맨 위 이름 → iCloud → **iCloud Drive** 가 켜져 있는지 보세요. 켜져 있는데도 이러면 앱을 지웠다 다시 설치해 보세요. | In the Settings app, tap your name → iCloud and make sure **iCloud Drive** is on. If it's on and this still happens, try deleting and reinstalling the app. |
| 숨긴 말 | Hidden Words |
| 숨긴 말 %lld개 | Hidden Words: %lld |
| 숨긴 말은 이 폴더 안의 숨김 파일에 적혀 다른 기기에도 따라갑니다. 노트 글은 바뀌지 않습니다. | Hidden words are saved in a hidden file in this folder and follow you to your other devices. Your notes aren't changed. |
| 숨긴 말이 없습니다 | No Hidden Words |
| 숨김 파일 %lld개는 휴지통에 같은 이름이 있어 옮기지 못했습니다. 폴더는 지우지 않고 두었습니다. | %lld hidden files couldn't be moved because the trash already has items with the same names. The folder was left in place. |
| 시험 그림을 만들지 못했습니다 | Couldn't create the test image |
| 시험 도구 | Test Tools |
| 시험 도구를 보이고 있습니다 — 다섯 번 더 누르면 감춥니다 | Test tools are shown — tap five more times to hide them |
| 시험 파일을 만들지 못했습니다: %@ | Couldn't create the test files: %@ |
| 시험용 안내 띠입니다. 눌러서 지우세요. | This is a test banner. Tap to dismiss. |
| 실행 취소 · 다시 실행 | Undo · Redo |
| 쓰기 | Edit |
| 쓰기 → 읽기 | Write → Read |
| 쓰기 화면 | While Editing |
| 쓰는 곳 | Storage |
| 쓰는 중 | Saving… |
| 쓸 수 있는 단축키는 설정 → 도움 → **단축키**에 모두 있습니다. 아이패드는 화면 맨 위의 메뉴 막대에서 **노트** · **글쓰기** 메뉴를 열어도 보입니다. | Every available shortcut is listed under Settings → Help → **Shortcuts**. On iPad, you can also see them in the **Notes** and **Writing** menus of the menu bar at the top of the screen. |
| 아니오 | No |
| 아직 받지 않은 노트 %lld개 모두 받기 | Download All %lld Notes Not on This Device |
| 아직 받지 않은 노트 %lld개는 확인하지 못했습니다 | one: Couldn't check %lld note that hasn't been downloaded yet / other: Couldn't check %lld notes that haven't been downloaded yet |
| 아직 받지 않은 노트를 받는 중 | Downloading notes not yet on this device |
| 아직 안 받음 | Not downloaded |
| 아직 이 기기로 받지 않은 노트 %lld개는 제목으로만 찾았습니다. | %lld notes not yet downloaded to this device were matched by title only. |
| 아직 키워드가 될 만한 말이 없습니다 | No Keywords Yet |
| 안 쓰는 첨부 | Unused Attachments |
| 안 쓰는 첨부가 없습니다 | No Unused Attachments |
| 안 쓰는 첨부를 휴지통으로 옮기는 중 | Moving unused attachments to Trash |
| 안 열리는 링크 %lld개 | one: %lld broken link / other: %lld broken links |
| 안 열리는 링크 찾기 | Find Broken Links |
| 안 열리는 링크가 없습니다 | No Broken Links |
| 안내 띠 띄워 보기 | Show Test Banner |
| 안에 폴더 만들기 | New Folder Inside |
| 알 수 없음 | Unknown |
| 앞 기간 · 다른 노트보다 이 기간에 두드러진 말이 위로 옵니다. 숫자는 노트 수입니다. | Words that stand out in this period, compared with the previous period and your other notes, come first. Numbers are note counts. |
| 앱을 열면 마지막 노트로 | Open the Last Note |
| 앱이 스스로 잰 값입니다. 규모 시험을 만든 뒤 여기서 어디가 느린지 봅니다. | Measured by the app itself. After creating a scale test, look here to see what's slow. |
| 앱이 쓰는 폴더는 가져올 수 없습니다. 내보낸 폴더를 골라 주세요. | You can't import the folder the app is using. Choose the exported folder. |
| 약 %lld분 | one: About %lld minute / other: About %lld minutes |
| 어느 폴더 안으로 | Move Folder Into |
| 어느 폴더로 | Move to Folder |
| 어디서나 | Anywhere |
| 없음 | None |
| 없음 — LIKE 만 | None — LIKE only |
| 없음(LIKE 만) | None (LIKE only) |
| 영구 삭제 | Delete Permanently |
| 영구 삭제하는 중 | Deleting permanently |
| 영구 삭제하지 못했습니다: %@ | Couldn't delete permanently: %@ |
| 예 | Yes |
| 오려 두기 · 복사 · 붙여넣기 | Cut · Copy · Paste |
| 오른쪽 위 **···** 의 **노트 안에서 찾기**(외장 자판 ⌘⇧F)는 지금 노트에서 낱말을 찾아 모두 칠하고 하나씩 오갑니다. 쓰기 화면에서는 찾기 막대에서 **바꾸기**도 됩니다. 모든 노트에서 찾기로 고른 노트는 그 낱말이 채워진 채 열립니다. | **Find in Note** in the **···** menu at the top right (⌘⇧F on an external keyboard) highlights every match in the current note and steps through them. While editing, the find bar can **replace** too. A note you open from a search opens with that word already in the find bar. |
| 옮겨 넣을 폴더가 없습니다. 먼저 폴더 화면 위의 새 폴더 단추로 담을 폴더를 만드세요. | There's no folder to move it into. First create one with the New Folder button at the top of the folder list. |
| 옮기지 못했습니다: %@ | Couldn't move: %@ |
| 왔던 노트 | Previous Note |
| 외장 자판 | External Keyboard |
| 위 도구 줄의 책 단추로 읽기와 편집을 오갑니다. 설정의 **노트를 열 때 읽기 모드로**를 켜면 노트를 고를 때마다 읽기 모드로 시작합니다. 새 노트를 만들 때는 그대로 편집 모드입니다. | The book button in the top toolbar switches between reading and editing. Turn on **Open Notes in Reading Mode** in Settings to start in reading mode whenever you pick a note. New notes still open in editing mode. |
| 이 기간에 고친 노트가 없습니다 | No Notes Edited in This Period |
| 이 기기 | On this device |
| 이 노트 | This note |
| 이 노트를 가리키는 노트 | Notes Linking Here |
| 이 노트에는 머리글이 없습니다. 줄 앞에 `#` 과 빈칸을 두면 머리글이 됩니다. | This note has no headings. Start a line with `#` and a space to make it a heading. |
| 이 노트에는 이미 깨진 글자가 있습니다. 파일이 그렇게 저장돼 있어 앱이 되살릴 수 없습니다. | This note already contains corrupted characters. They're saved that way in the file, so the app can't recover them. |
| 이 노트에는 폴더 안을 가리키는 링크가 %lld개 있습니다. **고치고 옮기기** 는 링크를 새 자리에 맞춥니다. 링크가 가리키는 파일은 제자리에 둡니다 — 이 노트만 쓰는 사진이 없습니다. **그냥 옮기기** 를 고르면 본문은 한 글자도 안 건드립니다. | one: This note has %lld link to files in the folder. **Update and Move** updates it for the new location. The linked files stay where they are — no photos are used only by this note. Choose **Just Move** to leave the text exactly as it is. / other: This note has %lld links to files in the folder. **Update and Move** updates them for the new location. The linked files stay where they are — no photos are used only by this note. Choose **Just Move** to leave the text exactly as it is. |
| 이 노트에는 폴더 안을 가리키는 링크가 %lld개 있습니다. **고치고 옮기기** 는 이 노트만 쓰는 사진 · 첨부 %lld개를 새 폴더로 함께 옮기고 링크를 새 자리에 맞춥니다. 다른 노트도 쓰는 것은 제자리에 두고 링크만 고칩니다. **그냥 옮기기** 를 고르면 본문도 파일도 그대로입니다. | Links in this note to files in the folder: %lld. **Update and Move** moves the photos and attachments only this note uses (%lld) into the new folder along with it, and updates the links. Files other notes also use stay where they are; only the links are updated. Choose **Just Move** to leave both the text and the files as they are. |
| 이 노트의 링크가 모두 제 파일을 가리킵니다. | Every link in this note points to a file that exists. |
| 이 링크가 가리키는 파일이 폴더에 없습니다.↵%@↵↵링크의 경로는 노트가 있는 폴더 기준입니다. | The file this link points to isn't in the folder.↵%@↵↵Link paths are relative to the note's folder. |
| 이 말 숨기기 | Hide This Word |
| 이 말이 든 노트 %lld개 | Notes with This Word: %lld |
| 이 파일은 **Slow Margin 폴더 밖**에 있습니다. | This file is **outside the Slow Margin folder**. |
| 이 파일의 글자 인코딩을 알아보지 못했습니다. UTF-8 로 저장한 뒤 다시 열어 주세요. | Couldn't detect this file's text encoding. Save it as UTF-8 and open it again. |
| 이 폴더 안에 새 폴더 | New Folder in This Folder |
| 이 폴더에 마크다운 파일이 없습니다. | This folder has no Markdown files. |
| 이동 | Move |
| 이름 | Name |
| 이름 바꾸기 | Rename |
| 이름 없는 머리글 | Untitled heading |
| 이름순 | By Name |
| 이름을 바꾸지 못했습니다: %@ | Couldn't rename: %@ |
| 이름의 일부를 적어 보세요. | Type part of the name. |
| 이미 마크다운을 모아 둔 폴더를 그대로 열 수 있습니다. 점으로 시작하는 숨김 폴더는 목록에 보이지 않습니다. 고른 폴더는 다른 앱과 같이 쓰는 곳이므로 **첫 줄을 파일명으로**를 끄는 편이 안전합니다. 앱을 지워도 그 폴더는 그대로 남고, 기본 폴더로 돌아가도 파일은 지워지지 않습니다. | You can open a folder where you already keep Markdown as it is. Hidden folders starting with a dot aren't listed. A chosen folder is shared with other apps, so it's safer to turn off **First Line as File Name**. The folder stays even if you delete the app, and going back to the default folder doesn't delete any files. |
| 이미 있는 파일 연결 | Link an Existing File |
| 이전 노트 | Previous Note |
| 이전 찾은 곳 | Previous Match |
| 인용 | Quote |
| 읽기 | Read |
| 읽기 → 쓰기 | Read → Write |
| 읽기 모드 | Reading Mode |
| 읽기와 쓰기 오가기 | Switch Between Read and Edit |
| 읽는 시간 | Reading Time |
| 임시 폴더 | Temporary folder |
| 있음 | Yes |
| 자리 | Location |
| 자음으로 찾기 | Search by consonants |
| 저장 실패 | Save Failed |
| 저장됨 | Saved |
| 저장하지 못했습니다: %@ | Couldn't save: %@ |
| 전체 노트 %lld개 | one: %lld note in total / other: %lld notes in total |
| 접기 | Collapse |
| 정리 | Cleanup |
| 제목과 본문을 찾습니다. tag:태그 · path:폴더 로 좁힐 수 있습니다. | Searches titles and text. Narrow it with tag:name or path:folder. |
| 제목대로 이름을 바꾸지 못했습니다: %@ | Couldn't rename to match the title: %@ |
| 제목만 색인 | Title-Only Index |
| 제목에서 찾음 | Found in title |
| 제목을 따라 파일 이름이 바뀝니다 | File Names Will Follow Titles |
| 주석 | Comment |
| 주석 · {n}줄 | Comment · {n} lines |
| 주소를 링크로 만들었습니다. 되돌리기로 무를 수 있습니다. | Turned the URL into a link. You can undo this. |
| 줄 | Lines |
| 줄바꿈 고치기 | Fix Line Breaks |
| 줄바꿈 끄기 | Turn Off Line Wrap |
| 줄바꿈 켜기 | Turn On Line Wrap |
| 줄의 처음 · 끝으로 | Start · End of Line |
| 지금 목록에 없는 노트입니다 — **%@** 의 파일 | This note isn't in the current list — it's a file in **%@** |
| 지금 쓰는 곳은 **이 기기 안**입니다. `파일` 앱의 iCloud Drive 에는 폴더가 생기지 않고, 다른 기기와도 안 맞춰집니다. | Your notes are stored **on this device**. No folder appears in iCloud Drive in the Files app, and nothing syncs with your other devices. |
| 지도 장소를 링크로 만들었습니다. 되돌리기로 무를 수 있습니다. | Turned the map places into links. You can undo this. |
| 지우기 | Delete |
| 지우면 | If you delete it, |
| 지우지 못했습니다: %@ | Couldn't delete: %@ |
| 지운 노트가 여기에 모입니다. | Deleted notes appear here. |
| 지운 노트는 폴더 안 `.trash` 로 갑니다. `파일` 앱은 숨김 폴더를 보여 주지 않으므로 설정 → 정리 → **휴지통**에서 봅니다. 폴더째 지운 것은 폴더 줄로 묶여 한 번에 되돌립니다. 노트를 지우면 그 노트만 쓰던 사진도 같이 갑니다. 영구 삭제는 확인 문구를 입력해야 합니다. **안 쓰는 첨부**는 본문에서 사진 줄을 지워도 남은 파일입니다 — 모아 보고 휴지통으로 보냅니다. | Deleted notes go to `.trash` inside your folder. The Files app doesn't show hidden folders, so look in Settings → Cleanup → **Trash**. A folder you deleted whole appears as one row and restores in one step. Deleting a note also moves the photos only it used. Permanent deletion requires typing a confirmation. **Unused attachments** are files left behind after you remove a photo line from a note — review them and send them to the Trash. |
| 지운 노트는 폴더 안 `.trash` 에 있다가 휴지통에서 되돌립니다. **안 쓰는 첨부**는 어느 노트도 가리키지 않는 사진 · 파일입니다. | Deleted notes sit in `.trash` inside your folder until you restore them from the Trash. **Unused attachments** are photos and files that no note links to. |
| 지운 폴더 | Deleted Folders |
| 지울까요? | Delete? |
| 진단 | Diagnostics |
| 진단 정보 복사 | Copy Diagnostic Info |
| 차례 | Order |
| 찾기 | Search |
| 찾기 창 닫기 | Close Search |
| 찾기 칸에 `ㅎㅇㄹ` 처럼 한글 자음만 두 개 이상 치면 제목과 본문에서 그 첫소리로 된 말을 찾습니다(**회의록**). 본문은 한 낱말 안에서만 이어 봅니다. 제목이 맞은 노트가 먼저 보입니다. | Type two or more Korean consonants only, like `ㅎㅇㄹ`, in the search field to find words in titles and text whose syllables start with those consonants (**회의록**). In the text, consonants are matched within a single word. Notes whose titles match come first. |
| 찾기(⌘F)는 모든 노트에서, 노트 안에서 찾기(⌘⇧F)는 지금 노트에서 찾습니다. 쓰기 화면에서는 찾기 막대에서 바꾸기도 됩니다. 이전 · 다음 노트는 지금 보는 폴더의 목록 차례를 따릅니다. ⌘↑ ⌘↓ 는 글의 처음 · 끝으로 갑니다. | Search (⌘F) looks through all notes; Find in Note (⌘⇧F) looks in the current note, and while editing it can replace too. Previous and Next Note follow the order of the list in the current folder. ⌘↑ and ⌘↓ jump to the start and end of the text. |
| 찾는 말 지우기 | Clear Search |
| 찾는 파일이 없습니다 | No Matching Files |
| 찾은 노트가 많아 %lld개까지만 보여 줍니다. 낱말을 더 넣어 좁혀 보세요. | Showing the first %lld matches. Add more words to narrow it down. |
| 찾을 수 없는 첨부가 있습니다 | Some Attachments Are Missing |
| 찾을 수 없습니다 | Not found |
| 첨부 | Attachment |
| 첨부 %lld개 · %@ | Attachments: %lld · %@ |
| 첨부 %lld개를 노트와 함께 옮겼습니다. | one: Moved %lld attachment along with the note. / other: Moved %lld attachments along with the note. |
| 첨부 %lld개를 옮기지 못했습니다. | one: Couldn't move %lld attachment. / other: Couldn't move %lld attachments. |
| 첨부 %lld개를 휴지통으로 옮길까요? | one: Move %lld Attachment to Trash? / other: Move %lld Attachments to Trash? |
| 첨부 시험 | Attachment Test |
| 첨부 시험 파일 만들기 | Create Attachment Test Files |
| 첨부가 폴더에 없습니다: %@ | Attachment isn't in the folder: %@ |
| 첨부를 되돌리지 못했습니다: %@ | Couldn't restore the attachment: %@ |
| 첨부를 복사하는 사이 다른 노트로 넘어가 본문에는 넣지 않았습니다. 파일은 %@ 옆 assets 폴더에 있습니다. | You moved to another note while the attachments were being copied, so they were not added to the text. The files are in the assets folder next to %@. |
| 첨부하지 못했습니다: %@↵파일 앱에서 그 파일을 길게 눌러 복제한 뒤 사본을 넣어 보세요. | Couldn't attach: %@↵In the Files app, touch and hold the file, choose Duplicate, then attach the copy. |
| 첫 줄을 파일명으로 | First Line as File Name |
| 체크상자 | Checklist |
| 최근 고친 노트 | Recently Edited |
| 최근 고친 순 | Recently Edited |
| 최근 일 | Recent Events |
| 최근 일 지우기 | Clear Recent Events |
| 충돌 · 저장 실패 · 다른 기기의 변경이 여기 쌓입니다. 빨간 띠가 떴는데 이유를 모르겠으면 이것을 복사해 보내 주세요. **복사 단추는 접혀 있어도 갖고 있는 전부를 복사합니다.** | Conflicts, save failures and changes from other devices are logged here. If a red banner appeared and you're not sure why, copy this and send it to us. **The copy button copies everything, even when the list is collapsed.** |
| 취소 | Cancel |
| 취소선 | Strikethrough |
| 카메라로 찍기 | Take Photo |
| 켜기 | Turn On |
| 켜면 앱에서 고친 노트의 **첫 줄 `# 제목`**을 파일 이름이 따라갑니다. 제목 줄을 벗어날 때 한 번 바뀝니다. 열어 보기만 한 노트의 이름은 바꾸지 않습니다. 다른 앱에서 이 노트를 링크해 두었다면 이름이 바뀔 때 그 링크가 끊길 수 있습니다. | When on, the file name of a note you edit in the app follows its **first line `# Title`**. It changes once, when you leave the title line. Notes you only open aren't renamed. If another app links to this note, that link may break when the name changes. |
| 켜면 앱에서 고친 노트의 이름이 첫 줄 제목을 따라 바뀝니다. 다른 앱에서 이 노트를 가리키는 링크가 있으면 끊길 수 있습니다. | Notes you edit in the app will be renamed to match their first-line title. Links to them from other apps may break. |
| 코드 | Code |
| 코드를 복사했습니다. | Copied the code. |
| 크게 보기 | Expand |
| 크기 | Size |
| 큰 노트 만들기 (300줄) | Create Large Note (300 Lines) |
| 큰 노트 시험 | Large Note Test |
| 큰 노트를 만들지 못했습니다: %@ | Couldn't create the large note: %@ |
| 키보드 내리기 | Hide Keyboard |
| 태그 | Tags |
| 파일 | File |
| 파일 이름 | File Name |
| 파일을 넣는 중 | Adding files |
| 파일을 읽지 못했습니다: %@ | Couldn't read the file: %@ |
| 펼치기 | Expand |
| 폴더 | Folders |
| 폴더 %lld개 | one: %lld folder / other: %lld folders |
| 폴더 밖을 가리킵니다 | Points outside the folder |
| 폴더 이름 | Folder Name |
| 폴더 이름 바꾸기 | Rename Folder |
| 폴더 이름을 바꾸고 링크를 고치는 중 | Renaming the folder and fixing links |
| 폴더 이름을 바꾸지 못했습니다: %@ | Couldn't rename the folder: %@ |
| 폴더 줄의 **되돌리기**는 안의 노트와 첨부를 모두 원래 폴더로 돌려놓습니다. 줄을 누르면 안의 것이 보입니다. | **Restore** on a folder row puts all its notes and attachments back in their original folder. Tap the row to see what's inside. |
| 폴더 화면 위의 **노트 지도** 단추를 누르면 4주 · 3개월 · 1년 동안 고친 노트에 자주 쓴 말이 막대로 보입니다. 자주 붙여 쓰는 두 낱말(**독서 모임** 같은 구절)도 함께 셉니다. 차례는 **많이 쓴 순** 과 **두드러진 순**(앞 기간 · 다른 노트보다 이 기간에 두드러진 말) 중에서 고릅니다. **↑** 는 앞 기간보다 늘어난 말, **새로** 는 앞 기간에 없던 말입니다. 말을 누르면 함께 자주 나온 말과 그 말이 든 노트가 보이고, 노트를 누르면 그 말을 찾은 채 열립니다. 말을 길게 눌러 **숨기기** 할 수 있습니다. 이름과 직함(○○ 책임 같은)은 맨 아래 **사람** 구역에 참고로 따로 모입니다. 진행 · 완료 · 검토 같은 말은 주제가 아니라 상태라서 목록에 세우지 않고, 말을 누른 화면 맨 위 **함께 쓴 상태** 에 노트 수로 보입니다. | Tap **Note Map** at the top of the folder screen to see, as bars, the words you used most in notes edited over the last 4 weeks, 3 months, or year. Two-word phrases you often write together (like **book club**) are counted too. Sort by **Most Used** or **Standout** (words that stand out in this period compared with the previous period and your other notes). **↑** marks words that rose from the previous period, and **New** marks words that weren't there before. Tap a word to see the words that often appear with it and the notes that contain it; tap a note to open it with that word found. Touch and hold a word to **hide** it. Names with titles (like Manager Kim) are gathered separately at the bottom in **People**, for reference. Words like in progress, done, or review describe status rather than topics, so they aren't listed; instead they appear with note counts under **Status Words Used With It** at the top of a word's page. |
| 폴더는 첨부할 수 없습니다: %@ | Folders can't be attached: %@ |
| 폴더를 가리키는 링크를 세는 중 | Counting links to this folder |
| 폴더를 고르지 못했습니다: %@ | Couldn't choose the folder: %@ |
| 폴더를 되돌리는 중 | Restoring folder |
| 폴더를 만들지 못했습니다: %@ | Couldn't create the folder: %@ |
| 폴더를 옮기고 링크를 고치는 중 | Moving the folder and fixing links |
| 폴더를 옮기지 못했습니다: %@ | Couldn't move the folder: %@ |
| 폴더를 읽는 중 | Reading the folder |
| 폴더를 지우지 못했습니다: %@ | Couldn't delete the folder: %@ |
| 폴더를 지울까요? | Delete Folder? |
| 폴더를 휴지통으로 옮기는 중 | Moving the folder to Trash |
| 표 넣기 | Insert Table |
| 하위 폴더 | Subfolders |
| 한 낱말씩 | One Word at a Time |
| 할 일 | Tasks |
| 함께 %lld | Together %lld |
| 함께 나온 말 | Words That Appear Together |
| 함께 쓴 상태 | Status Words Used With It |
| 형광펜 | Highlight |
| 화면 아래 **빨간 띠**를 띄웁니다. 편집 도구 띠와 겹치지 않는지, 큰 글씨에서 잘리지 않는지 볼 때 씁니다. 띠를 누르면 사라집니다. | Shows a **red banner** at the bottom of the screen, to check that it doesn't overlap the formatting bar or get cut off with large text. Tap the banner to dismiss it. |
| 확인 | OK |
| 확인 문구 | Confirmation Word |
| 확인 문구가 다릅니다. %@ 라고 그대로 입력해야 지웁니다. | That doesn't match. Type %@ exactly to delete. |
| 휴지통 | Trash |
| 휴지통 · 안 쓰는 첨부 | Trash · Unused Attachments |
| 휴지통으로 | Move to Trash |
| 휴지통으로 옮기는 중 | Moving to Trash |
| 휴지통을 비우는 중 | Emptying Trash |
| 휴지통을 읽는 중 | Reading Trash |
| 휴지통의 노트 %lld개와 첨부 %lld개를 완전히 지웁니다. 되돌릴 수 없습니다. 지우려면 %@ 라고 입력하세요. | Permanently deletes everything in the Trash (notes: %lld, attachments: %lld). This can't be undone. To delete, type %@. |
| 휴지통이 비었습니다 | Trash Is Empty |

## 공유 메뉴 (확장)

| 한국어 | English |
|---|---|
| 고정한 노트 | Pinned Notes |
| 글 | Text |
| 넣을 곳 | Save to |
| 노트를 고정해 두면 여기서 그 노트에 덧붙일 수 있습니다. | Pin a note to add to it from here. |
| 느린 여백에 보내기 | Send to Slow Margin |
| 보내기 | Send |
| 보내지 못했습니다. 잠시 뒤 다시 해 주세요. | Couldn't send. Please try again in a moment. |
| 사진 %lld장 | one: %lld photo / other: %lld photos |
| 새 노트 | New Note |
| 앱을 열면 고른 노트의 맨 끝에 한 줄로 덧붙입니다. | When you open the app, it’s added as a new line at the end of the chosen note. |
| 앱을 열면 받은 글 폴더에 새 노트로 들어갑니다. | When you open the app, it's added as a new note in the Inbox folder. |
| 주소 | Link |
| 최근 고친 노트 | Recently Edited |
| 취소 | Cancel |
