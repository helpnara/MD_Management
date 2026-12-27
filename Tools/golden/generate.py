#!/usr/bin/env python3
"""기댓값을 파이썬으로 **독립 계산**해 JSON 으로 적는다.

왜 있나
-------
원격 세션(리눅스)에는 Swift 툴체인이 없다. 컴파일 못 하는 환경에서 테스트 기댓값을
손으로 적으면 **테스트가 버그를 승인한다**. 그래서 마크다운 파싱은 다른 구현
(`markdown-it-py`)으로, 머리말은 진짜 YAML 파서(`PyYAML`)로, 경로 해석과 공유 묶음은
설계서를 보고 파이썬으로 다시 구현해 대조한다.

  python3 Tools/golden/generate.py          # 기댓값을 다시 만든다
  python3 Tools/golden/generate.py --check  # 커밋된 것과 다르면 실패한다 (CI)

이 스크립트가 만드는 파일을 Swift 테스트(`GoldenTests.swift`)가 그대로 읽는다.
"""

from __future__ import annotations

import argparse
import html as html_lib
import json
import math
import pathlib
import re
import sys
import unicodedata
import urllib.parse

try:
    from markdown_it import MarkdownIt
    from mdit_py_plugins.tasklists import tasklists_plugin
    import cmarkgfm
    import yaml
except ImportError:  # pragma: no cover
    sys.exit("먼저 설치하세요: pip install -r Tools/golden/requirements.txt")

ROOT = pathlib.Path(__file__).resolve().parents[2]
FIXTURES = ROOT / "Tools" / "golden" / "fixtures"
CASES = ROOT / "Tools" / "golden" / "cases.json"
STYLE_CASES = ROOT / "Tools" / "golden" / "style-cases.json"
INDENT_CASES = ROOT / "Tools" / "golden" / "indent-cases.json"
DEPTH_CASES = ROOT / "Tools" / "golden" / "depth-cases.json"
RENUMBER_CASES = ROOT / "Tools" / "golden" / "renumber-cases.json"
LINK_CASES = ROOT / "Tools" / "golden" / "relative-link-cases.json"
TAG_CASES = ROOT / "Tools" / "golden" / "tag-cases.json"
REBASE_CASES = ROOT / "Tools" / "golden" / "rebase-cases.json"
PIN_CASES = ROOT / "Tools" / "golden" / "pin-cases.json"
FORMAT_CASES = ROOT / "Tools" / "golden" / "format-cases.json"
ENTER_CASES = ROOT / "Tools" / "golden" / "enter-cases.json"
BACKSPACE_CASES = ROOT / "Tools" / "golden" / "backspace-cases.json"
LINEBREAK_CASES = ROOT / "Tools" / "golden" / "linebreak-cases.json"
NOTES_EXPORT_CASES = ROOT / "Tools" / "golden" / "notes-export-cases.json"
LINK_TRIGGER_CASES = ROOT / "Tools" / "golden" / "link-trigger-cases.json"
OUTLINE_CASES = ROOT / "Tools" / "golden" / "outline-cases.json"
SPAN_CASES = ROOT / "Tools" / "golden" / "span-cases.json"
ADOPT_CASES = ROOT / "Tools" / "golden" / "adopt-cases.json"
PASTE_CASES = ROOT / "Tools" / "golden" / "paste-cases.json"
BROKEN_CASES = ROOT / "Tools" / "golden" / "broken-link-cases.json"
WRAP_CASES = ROOT / "Tools" / "golden" / "wrap-link-cases.json"
HANGING_CASES = ROOT / "Tools" / "golden" / "hanging-cases.json"
COUNT_CASES = ROOT / "Tools" / "golden" / "count-cases.json"
PASTE_CONVERT_CASES = ROOT / "Tools" / "golden" / "paste-convert-cases.json"
LINE_MAP_CASES = ROOT / "Tools" / "golden" / "line-map-cases.json"
HEADING_CASES = ROOT / "Tools" / "golden" / "heading-cases.json"
ATTACHMENT_CASES = ROOT / "Tools" / "golden" / "attachment-cases.json"
MOVE_ATTACHMENT_CASES = ROOT / "Tools" / "golden" / "move-attachment-cases.json"
TRASH_GROUP_CASES = ROOT / "Tools" / "golden" / "trash-group-cases.json"
IMAGE_FIT_CASES = ROOT / "Tools" / "golden" / "image-fit-cases.json"
# 315 — 노트 통계 (Swift `NoteStats`). 셈은 `note_stats.py` (쌍둥이).
NOTE_STATS_CASES = ROOT / "Tools" / "golden" / "note-stats-cases.json"
# 329 · 330 — 노트 지도 (Swift `NoteMap`). 셈은 `note_map.py` (쌍둥이).
NOTE_MAP_CASES = ROOT / "Tools" / "golden" / "note-map-cases.json"
RETARGET_CASES = ROOT / "Tools" / "golden" / "retarget-cases.json"
NESTING_CASES = ROOT / "Tools" / "golden" / "nesting-cases.json"
EMPHASIS_CASES = ROOT / "Tools" / "golden" / "emphasis-cases.json"
CONTEXT_CASES = ROOT / "Tools" / "golden" / "context-cases.json"
FOLDER_TREE_CASES = ROOT / "Tools" / "golden" / "folder-tree-cases.json"
SCROLL_GAUGE_CASES = ROOT / "Tools" / "golden" / "scroll-gauge-cases.json"
HTML_MARKDOWN_CASES = ROOT / "Tools" / "golden" / "html-markdown-cases.json"
RESTYLE_CASES = ROOT / "Tools" / "golden" / "restyle-cases.json"
SHARE_CASES = ROOT / "Tools" / "golden" / "share-cases.json"
OUT = ROOT / "Packages" / "Core" / "Tests" / "CoreTests" / "Golden" / "expected.json"

NOTE_EXTS = {"md", "markdown", "txt"}
# 295 — 웹뷰가 `<img>` 로 그릴 수 있는 사진 (Swift `Paths.isImageFile` 과 같은 목록). 아닌 첨부는 파일 카드.
IMAGE_EXTS = {"jpg", "jpeg", "png", "gif", "webp", "heic", "heif", "bmp", "tif", "tiff", "svg", "avif"}
MARKDOWN_EXTS = {"md", "markdown"}


# ── 심판 둘 — markdown-it 과 cmark-gfm ────────────────────────────────────────
#
# **앱의 읽기 모드는 swift-markdown 으로 그린다.** swift-markdown 은 cmark-gfm 을
# 감싼 것이라, 여기서 cmark-gfm 에게 물으면 **앱이 볼 모습**에 가장 가깝다.
# markdown-it 은 다른 사람이 따로 구현한 것이라 둘이 어긋나면 그 자리가 수상하다.
# 빌드 43 에서 목록이 겹치지 않은 일을 찾을 때, 둘이 **같은 답**을 준 덕분에 파서가
# 아니라 **우리 셈**이 틀렸음을 빨리 알 수 있었다.


def cmark_html(text: str) -> str:
    """cmark-gfm 이 읽은 대로 (앱의 읽기 모드와 같은 계열)."""
    return cmarkgfm.github_flavored_markdown_to_html(text)


def nesting_count(text: str) -> int:
    """목록 태그가 몇 겹인가 — **두 심판이 같은 수를 말해야** 한다."""
    counts = []
    for html in (make_parser().render(text), cmark_html(text)):
        counts.append(html.count("<ol") + html.count("<ul"))
    if counts[0] != counts[1]:
        raise SystemExit(
            f"::error::심판 둘이 갈린다 — markdown-it {counts[0]} · cmark-gfm {counts[1]}:\n{text}")
    return counts[0]


# ── 링크 뽑기 — markdown-it-py 로 (swift-markdown 과 다른 구현) ────────────────

def make_parser() -> MarkdownIt:
    """CommonMark + 표.

    `swift-markdown` 은 cmark-gfm 이라 표를 기본으로 읽는다. linkify(맨 URL 을
    링크로 바꾸는 것)는 양쪽 다 안 하므로 켜지 않는다.

    `strikethrough_single_tilde` — cmark-gfm 은 `~하나~` 도 취소선으로 읽는데
    markdown-it 의 기본값은 `~~둘~~` 만 읽는다. 앱의 읽기 모드가 cmark-gfm 이므로
    심판도 그쪽에 맞춘다 (빌드 29 · 3번).
    """
    return MarkdownIt("commonmark", {"strikethrough_single_tilde": True}).enable(
        ["table", "strikethrough"])


def extract_links(text: str) -> list[dict]:
    """머리말을 뗀 본문에서 이미지와 링크를 나온 순서대로."""
    _, body = split_front_matter(text)
    md = make_parser()
    found: list[dict] = []

    def walk(tokens):
        for token in tokens:
            if token.type == "inline" and token.children:
                walk(token.children)
            elif token.type == "link_open":
                href = token.attrGet("href") or ""
                if href:
                    found.append({"destination": href, "kind": "link"})
            elif token.type == "image":
                src = token.attrGet("src") or ""
                if src:
                    found.append({"destination": src, "kind": "image"})

    walk(md.parse(body))
    return found


# ── 머리말 — PyYAML 로 ────────────────────────────────────────────────────────

def split_front_matter(text: str) -> tuple[str | None, str]:
    source = text[1:] if text.startswith("﻿") else text
    lines = source.split("\n")
    if not lines or lines[0].strip() != "---":
        return None, text
    for i in range(1, len(lines)):
        if lines[i].strip() in ("---", "..."):
            return "\n".join(lines[1:i]), "\n".join(lines[i + 1:])
    return None, text


def parse_front_matter(text: str) -> dict | None:
    raw, _ = split_front_matter(text)
    if raw is None:
        return None
    try:
        data = yaml.safe_load(raw) or {}
    except yaml.YAMLError:
        data = {}
    if not isinstance(data, dict):
        data = {}

    title = data.get("title")
    created = data.get("created", data.get("date"))
    tags = data.get("tags", [])
    if isinstance(tags, str):
        tags = tags.split()
    if not isinstance(tags, list):
        tags = []

    def text_of(value):
        if value is None:
            return None
        return nfc(str(value).strip()) or None

    return {
        "title": text_of(title),
        "tags": [nfc(str(t).strip()) for t in tags if str(t).strip()],
        "created": text_of(created),
    }


def strip_heading_marker(line: str) -> str:
    """`# 제목` · `### 제목` 에서 마커를 뗀다. 마커가 없으면 그대로."""
    hashes = 0
    for ch in line:
        if ch == "#":
            hashes += 1
        else:
            break
    if 1 <= hashes <= 6:
        after = line[hashes:]
        # `#태그` 는 제목이 아니다 — 마커 뒤에 빈칸이 있어야 한다 (CommonMark).
        if after == "" or after[0] == " ":
            line = after.rstrip("#")
    return line.strip()


def title_line(lines: list[str]):
    """제목이 되는 줄 (번호 · 글). 첫 줄 셈과 이름 바꾸기가 **같은 줄**을 본다 (327)."""
    comments = [r == "comment" for r in context_roles(lines)] if any("<!--" in l for l in lines) else [False] * len(lines)
    for index, line in enumerate(lines):
        if comments[index]:
            continue
        stripped = strip_heading_marker(line.strip())
        if not stripped:
            continue
        if not any(ch.isalpha() or ch.isdigit() for ch in stripped):
            continue
        return index, stripped
    return None


def first_line(text: str) -> str | None:
    """**첫 줄이 곧 제목이다** (T6). `#` 은 있어도 없어도 된다.

    글자가 한 자도 없는 줄(`---` 수평선 · 장식)은 건너뛴다 — 사람이 파일명으로
    삼고 싶은 줄이 아니다. **HTML 주석(`<!-- … -->`) 안의 줄도 건너뛴다** (327).
    """
    _, body = split_front_matter(text)
    found = title_line(body.split("\n"))
    return found[1] if found else None


def title_source_line(text: str) -> int | None:
    """347 — **제목 줄의 원문 줄 번호** (머리말 포함, 0 부터). 읽기 화면 블록의 `data-line` · 편집기 줄 번호와 같은 셈이다.
    도구 줄 제목을 이 줄이 화면 위로 밀려난 뒤에만 보인다. 머리말 줄 수 + 본문 안의 제목 줄 번호 (Swift `titleSourceLine`)."""
    raw, body = split_front_matter(text)
    head = "" if raw is None else text[:len(text) - len(body)]
    found = title_line(body.split("\n"))
    return None if found is None else head.count("\n") + found[0]


def safe_file_name(raw: str, fallback: str = "제목 없음") -> str:
    """제목 → 파일 이름 (Swift `Paths.safeFileName`). 첫 줄을 따라 이름을 바꿀 때(54)와 *겹치나*(347)가 같이 쓴다."""
    out = ""
    for ch in nfc(raw):
        if ch in '/\\:*?"<>|':
            out += "-"
        elif ch in "\n\r\x0b\x0c\x85\u2028\u2029" or ord(ch) < 0x20:
            out += " "
        else:
            out += ch
    out = out.strip(" .")
    while "  " in out:
        out = out.replace("  ", " ")
    if not out or all(c in "-_ ." for c in out):
        return fallback
    while len(out.encode("utf-8")) > 200:
        out = out[:-1]
    return out


def base_name(file_name: str) -> str:
    """확장자를 뗀 이름 (Swift `Paths.baseName`) — 도구 줄에 찍히는 노트 이름."""
    name = nfc(file_name.split("/")[-1])
    dot = name.rfind(".")
    return name[:dot] if dot > 0 else name


def repeated_title_line(text: str, file_name: str) -> int | None:
    """347 — **도구 줄 제목(파일 이름)이 본문에 되풀이되는 줄.** 첫 줄을 파일 이름으로 바꾼 것(`safe_file_name`)이
    파일 이름과 같을 때만 그 줄 번호. 이름을 첫 줄에 맞추는 기능(54 · `followTitle`)과 **같은 잣대**다.
    빌드 167 — 머리말 `title:` 을 먼저 보는 목록 제목으로 견줬더니, 머리말에 다른 `title:` 이 있는 노트(주석이 위에 있는 노트들)에서
    *겹치지 않음* 이 나와 제목이 두 번 보였다. 도구 줄에 찍히는 것은 파일 이름이다 (Swift `repeatedTitleLine(of:fileName:)`)."""
    line = title_source_line(text)
    first = first_line(text)
    if line is None or first is None:
        return None
    wanted = safe_file_name(first, "")
    if not wanted or wanted != base_name(file_name):
        return None
    return line


def replacing_first_line(text: str, title: str) -> str | None:
    """이름을 바꾸면 첫 줄이 따라간다 (54 반대) — Swift `FrontMatterParser.replacingFirstLine`.
    **`first_line` 이 읽은 그 줄**을 바꾼다 (327 — 예전에는 빈 줄 아닌 첫 줄을 덮어 `<!--` 를 지울 수 있었다)."""
    raw, body = split_front_matter(text)
    if raw is None:
        head, rest = "", text
    else:
        head, rest = text[:len(text) - len(body)], body
    lines = rest.split("\n")
    found = title_line(lines)
    if found is None:
        return None
    index = found[0]
    old = lines[index]
    indent = old[:len(old) - len(old.lstrip(" \t"))]
    after_indent = old[len(indent):]
    marker = after_indent[:len(after_indent) - len(after_indent.lstrip("#"))]
    after = after_indent[len(marker):]
    keeps = 1 <= len(marker) <= 6 and (after == "" or after[0] == " ")
    lines[index] = f"{indent}{marker} {title}" if keeps else f"{indent}{title}"
    return head + "\n".join(lines)


def note_title(text: str, file_name: str) -> str:
    matter = parse_front_matter(text)
    if matter and matter["title"]:
        return matter["title"]
    first = first_line(text)
    if first:
        return first
    name = nfc(file_name)
    dot = name.rfind(".")
    return name[:dot] if dot > 0 else name


# ── 경로 해석 — 설계서 §7.3 을 보고 다시 구현 ────────────────────────────────

def nfc(text: str) -> str:
    return unicodedata.normalize("NFC", text)


def has_scheme(text: str) -> bool:
    if not text or not text[0].isascii() or not text[0].isalpha():
        return False
    for ch in text[1:]:
        if ch == ":":
            return True
        if ch.isascii() and (ch.isalnum() or ch in "+-."):
            continue
        return False
    return False


def directory_of(path: str) -> str:
    path = nfc(path)
    slash = path.rfind("/")
    return path[:slash] if slash >= 0 else ""


def join(base: str, relative: str):
    stack = [p for p in nfc(base).split("/") if p]
    for part in [p for p in nfc(relative).split("/") if p]:
        if part == ".":
            continue
        if part == "..":
            if not stack:
                return None
            stack.pop()
            continue
        stack.append(part)
    return "/".join(stack) if stack else None


def resolve(raw: str, note_path: str) -> dict:
    text = raw.strip()
    if len(text) >= 2 and text.startswith("<") and text.endswith(">"):
        text = text[1:-1]
    if not text:
        return {"kind": "empty", "value": ""}
    if has_scheme(text):
        return {"kind": "external", "value": text}
    if text.startswith("#"):
        return {"kind": "empty", "value": ""}
    text = split_anchor(text)[0]   # 297 — 이름에 든 # 은 남긴다
    if not text:
        return {"kind": "empty", "value": ""}

    decoded = nfc(urllib.parse.unquote(text))
    if decoded.startswith("/"):
        return {"kind": "absolute", "value": decoded}
    joined = join(directory_of(note_path), decoded)
    if joined is None:
        return {"kind": "outside", "value": decoded}
    return {"kind": "relative", "value": joined}


def file_extension(path: str) -> str:
    name = path.rsplit("/", 1)[-1]
    dot = name.rfind(".")
    return name[dot + 1:].lower() if dot > 0 else ""


# 297 — 링크 주소의 `#` 을 가를 때 파일 이름의 끝으로 보는 확장자 (Swift `Paths.knownExtensions`).
KNOWN_EXTS = NOTE_EXTS | {"jpg", "jpeg", "png", "gif", "webp", "heic", "heif", "bmp", "tif", "tiff", "svg", "avif",
                          "pdf", "mov", "mp4", "m4a", "mp3", "wav", "zip", "docx", "xlsx", "pptx", "hwp", "hwpx", "csv", "json", "html"}


def split_anchor(text: str) -> tuple:
    """`#` 자리를 왼쪽부터 보며 그 앞까지가 아는 확장자로 끝나는 첫 자리에서만 앵커로 뗀다 (Swift `Paths.splitAnchor`)."""
    start = 0
    while True:
        hash_at = text.find("#", start)
        if hash_at < 0:
            return text, ""
        before = text[:hash_at]
        if file_extension(before) in KNOWN_EXTS:
            return before, text[hash_at:]
        start = hash_at + 1


# ── 뷰어 HTML — 설계서 §7.3 · ADR-0004 를 보고 다시 구현 ────────────────────

# `CharacterSet.urlPathAllowed` 와 같은 집합이다. Swift 의 encode(path:) 와 맞춰야 한다.
PATH_SAFE = "/-._~!$&'()*+,;=:@"


def asset_url(path: str) -> str:
    return "yb://note/" + urllib.parse.quote(nfc(path), safe=PATH_SAFE)


def html_facts(note_path: str, text: str, existing: set[str]) -> dict:
    """뷰어가 내놓아야 하는 **구조**를 markdown-it 으로 따로 센다.

    HTML 문자열을 통째로 견주지 않는 이유: 두 구현의 줄바꿈 · 속성 순서 같은
    껍데기 차이가 진짜 차이를 덮는다. 세는 것은 뜻이 있는 것들뿐이다.
    """
    _, body = split_front_matter(text)
    tokens = make_parser().parse(body)

    headings: list[int] = []
    list_items = 0
    tables = 0
    code_blocks = 0
    for token in tokens:
        if token.type == "heading_open":
            headings.append(int(token.tag[1:]))
        elif token.type == "list_item_open":
            list_items += 1
        elif token.type == "table_open":
            tables += 1
        elif token.type in ("fence", "code_block"):
            code_blocks += 1

    # 작업 목록(`- [ ]`)은 CommonMark 가 아니라 GFM 확장이다. markdown-it 의
    # commonmark 프리셋은 안 읽으므로 줄로 직접 센다.
    checked = unchecked = 0
    for line in body.split("\n"):
        stripped = line.lstrip()
        for prefix in ("- ", "* ", "+ "):
            if stripped.startswith(prefix):
                rest = stripped[len(prefix):]
                if rest.startswith("[ ] "):
                    unchecked += 1
                elif rest[:4].lower() == "[x] ":
                    checked += 1
                break

    image_srcs: list[str] = []
    file_cards: list[dict] = []
    missing: list[str] = []
    seen: set[str] = set()

    def miss(raw: str):
        if raw not in seen:
            seen.add(raw)
            missing.append(raw)

    for link in extract_links(text):
        target = resolve(link["destination"], note_path)
        kind, value = target["kind"], target["value"]
        if link["kind"] == "image":
            if kind == "empty":
                continue
            if kind == "relative" and value in existing:
                if file_extension(value) in IMAGE_EXTS:
                    image_srcs.append(asset_url(value))
                else:
                    # 295 — 사진이 아닌 첨부는 파일 카드. PDF 는 첫 쪽 그림이 붙는다.
                    file_cards.append({"path": value, "thumb": file_extension(value) == "pdf"})
            else:
                # 외부 이미지도 안 보인다 — CSP 가 네트워크를 막는다.
                miss(link["destination"])
        else:
            if kind == "relative" and value not in existing:
                miss(link["destination"])
            elif kind == "outside":
                miss(link["destination"])

    return {
        "headings": headings,
        "listItems": list_items,
        "checkboxes": {"checked": checked, "unchecked": unchecked},
        "tables": tables,
        "codeBlocks": code_blocks,
        "imageSrcs": image_srcs,
        "fileCards": file_cards,
        "missing": missing,
        "missingDecoded": [nfc(urllib.parse.unquote(m)) for m in missing],
    }


# ── 공유 묶음 — 설계서 §7.6 을 보고 다시 구현 ────────────────────────────────

def share_plan(note_path: str, text: str, existing: set[str], follow: bool) -> dict:
    note = nfc(note_path)
    includes = [note]
    seen = {note}
    missing: list[str] = []
    missing_seen: set[str] = set()

    for link in extract_links(text):
        target = resolve(link["destination"], note)
        kind = target["kind"]
        if kind in ("empty", "external", "absolute"):
            continue
        if kind == "outside":
            if link["destination"] not in missing_seen:
                missing_seen.add(link["destination"])
                missing.append(link["destination"])
            continue
        path = target["value"]
        if path in seen:
            continue
        if file_extension(path) in MARKDOWN_EXTS and not follow:
            continue
        if path in existing:
            seen.add(path)
            includes.append(path)
        elif link["destination"] not in missing_seen:
            missing_seen.add(link["destination"])
            missing.append(link["destination"])

    return {
        "mode": "zip" if len(includes) > 1 else "mdOnly",
        "includes": includes,
        # 원문에 적힌 그대로. 사용자에게 "어느 링크가 없는지" 를 보여 줄 때 쓴다.
        "missing": missing,
        # **Swift 테스트가 견주는 것은 이쪽이다.** markdown-it 은 링크 목적지를
        # 퍼센트 인코딩해서 주고 swift-markdown 은 원문 그대로 준다. 두 구현이
        # 다른 것은 인코딩뿐이므로, 디코딩한 값으로 견줘야 진짜 차이만 잡힌다.
        "missingDecoded": [nfc(urllib.parse.unquote(m)) for m in missing],
    }


# ── 라이브 편집기 — 한 줄의 모습 (ADR-0005 L1) ──────────────────────────────

BLOCK_OF_TOKEN = {
    "blockquote_open": "quote",
    "bullet_list_open": "listItem",
    "ordered_list_open": "orderedItem",
    "fence": "codeBlock",
    "code_block": "codeBlock",
    "hr": "thematicBreak",
    "paragraph_open": None,
}

SPAN_OF_OPEN = {
    "strong_open": "strong",
    "em_open": "emphasis",
    "s_open": "strikethrough",
    "link_open": "link",
}
SPAN_CLOSE = {"strong_close", "em_close", "s_close", "link_close"}


def inline_spans(children) -> list[dict]:
    """겹친 것까지 **여는 태그 순서로** 준다.

    바깥 구간의 글자에는 안쪽 마커가 그대로 들어간다 — Swift 쪽 `StyleSpan` 이
    원문을 잘라 주기 때문이다. 그래서 여닫는 토큰의 `markup` 을 도로 붙여 쌓는다.
    """
    out: list[dict] = []
    stack: list[dict] = []

    def emit(text: str) -> None:
        for record in stack:
            record["text"] += text

    for token in children or []:
        kind = token.type
        if kind in SPAN_OF_OPEN:
            opening = "[" if kind == "link_open" else token.markup
            emit(opening)
            record = {"token": SPAN_OF_OPEN[kind], "text": "",
                      "_href": token.attrGet("href") or ""}
            out.append(record)
            stack.append(record)
        elif kind in SPAN_CLOSE:
            record = stack.pop()
            emit("](" + record["_href"] + ")" if kind == "link_close" else token.markup)
        elif kind == "code_inline":
            emit(token.markup + token.content + token.markup)
            out.append({"token": "inlineCode", "text": token.content})
        elif kind == "image":
            emit("![" + token.content + "](" + (token.attrGet("src") or "") + ")")
            out.append({"token": "image", "text": token.content})
        else:
            emit(token.content)

    return [{"token": record["token"], "text": record["text"]} for record in out]


def strip_checkbox(content: str) -> str:
    """`- [ ] 우유` 의 `[ ] ` 를 뗀다.

    작업 목록은 GFM 확장이고 commonmark 프리셋은 안 읽는다 (`html_facts` 도 같은
    이유로 줄을 직접 센다). 편집기는 체크박스를 마커로 먹으므로 여기서도 뗀다.
    """
    for mark in ("[ ]", "[x]", "[X]"):
        if content.startswith(mark):
            return content[len(mark):].lstrip(" ")
    return content


def list_marker_width(line: str) -> int | None:
    """줄 첫머리의 목록 마커가 몇 칸인가 (앞 빈칸 제외). 목록이 아니면 `None`."""
    rest = line.lstrip(" \t")
    if rest[:2] in ("- ", "* ", "+ "):
        return 2
    digits = ""
    for ch in rest:
        if ch in "0123456789":
            digits += ch
        else:
            break
    if digits and len(digits) <= 9 and rest[len(digits):len(digits) + 2] in (". ", ") "):
        return len(digits) + 2
    return None


def indent_width(line: str) -> int:
    return sum(4 if ch == "\t" else 1 for ch in line[:len(line) - len(line.lstrip(" \t"))])


def marker_mask(line: str, positions) -> str:
    """마커 자리를 `·` 로 가린 문자열. 파이썬 문자 단위다 — 사례에 BMP 밖 글자를 안 둔다."""
    out = list(line)
    for i in positions:
        out[i] = "·"
    return "".join(out)


# ── 강조를 여닫는 자리 (197) ────────────────────────────────────────────────────
#
# CommonMark 는 `**` 가 **문장부호 곁**에 붙으면 반대쪽이 빈칸이나 문장부호여야 열고 닫는다 — `**개인 기록(영어)**로`
# 의 닫는 `**` 는 앞이 `)` 뒤가 `로` 라 닫히지 않는다. 읽기 화면은 그대로 `**` 를 글자로 남기는데 편집기는 *빈칸만
# 아니면* 닫아 굵게 칠했다 (사용자 · 2026-10-01 캡처). **표준을 따른다** (사용자 — *기본에 충실*): 편집기를 읽기에 맞춘다.
# 편집기 기댓값은 `styleCases`(markdown-it), 읽기 기댓값은 여기(cmark-gfm · markdown-it 둘이 같은 수를 말해야 한다).

def emphasis_counts(html: str) -> dict:
    return {"strong": html.count("<strong>"), "em": html.count("<em>"),
            "del": html.count("<del>") + html.count("<s>")}


# ── 형광펜 `==글==` (343) ──────────────────────────────────────────────────────
#
# 표준 마크다운에는 없다 — 여러 마크다운 앱이 읽는 확장이다(markdown-it 의 형광펜 확장 등). 그 확장은 **취소선 `~~` 의
# 규칙을 글자만 `=` 로 바꿔 옮긴 것**이다(둘 이상 · 홀수면 하나는 글자 · 왼쪽 · 오른쪽 기댐). 그래서 심판은 따로 짜지 않고
# **`=` 를 `~` 로 바꿔 markdown-it 의 취소선(물결 둘만)에게 묻는다** — 나오는 `<s>` 가 곧 형광펜이다.
# 바꾸기가 뜻을 흐리지 않게: 원문에 `~` 가 있으면 안 되고, `=` 만 있는 줄(밑줄 제목)은 `~~~` 울타리가 되므로 안 된다.

def mark_html(text: str) -> str:
    if "~" in text:
        raise SystemExit(f"::error::형광펜 심판 — 원문에 물결이 있으면 못 견준다: {text!r}")
    if any(re.fullmatch(r"\s*=+\s*", line) for line in text.split("\n")):
        raise SystemExit(f"::error::형광펜 심판 — = 만 있는 줄은 못 견준다: {text!r}")
    return MarkdownIt("commonmark").enable(["strikethrough"]).render(text.replace("=", "~"))


def mark_count(text: str) -> int:
    return mark_html(text).count("<s>") if "=" in text else 0


def build_emphasis_cases() -> list[dict]:
    spec = json.loads(EMPHASIS_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = case["text"]
        counts = emphasis_counts(cmark_html(text))
        other = emphasis_counts(make_parser().render(text))
        if counts != other:
            raise SystemExit(f"::error::[{case['name']}] 심판 둘이 갈린다 — cmark {counts} · markdown-it {other}")
        # `want` 는 사람이 적은 뜻 — *강조가 생겨야 한다 / 안 생겨야 한다*. 숫자는 파서가 낸다.
        mark = mark_count(text)
        if "want" in case and (counts["strong"] + counts["em"] + counts["del"] + mark > 0) != case["want"]:
            raise SystemExit(f"::error::[{case['name']}] 강조가 {'안 생겼다' if case['want'] else '생겼다'}: {text!r}")
        out.append({"name": case["name"], "text": text, **counts, "mark": mark})
    return out


# ── 줄 하나만 봐서는 모르는 것 — 밑줄 제목 · 글에 이어지는 줄 (198) ──────────────────────
#
# Swift `BlockContext.roles` 와 같은 셈. 답은 **cmark-gfm 이 그린 HTML 에 대어 본다** — 손으로 적은 기댓값이 아니다.

def context_kind(line: str) -> str:
    i, width = 0, 0
    while i < len(line) and line[i] in " \t":
        width += 4 if line[i] == "\t" else 1
        i += 1
    if i == len(line):
        return "blank"
    if width >= 4:
        return "indented"
    rest = line[i:]
    if rest.startswith("```") or rest.startswith("~~~"):
        return "fence"
    if thematic_break_rest(rest):
        return "other"
    if rest.startswith("|"):
        return "other"
    if rest.startswith(">"):
        return "container"
    hashes = len(rest) - len(rest.lstrip("#"))
    if 1 <= hashes <= 6:
        after = rest[hashes:]
        if after == "" or after[0] in " \t":
            return "other"
    if rest[0] in "-*+" and len(rest) > 1 and rest[1] in " \t":
        return "weakItem" if not rest[1:].strip(" \t") else "container"
    m = re.match(r"([0-9]{1,9})[.)]([ \t].*)$", rest)
    if m:
        empty = not m.group(2).strip(" \t")
        return "container" if int(m.group(1)) == 1 and not empty else "weakItem"
    return "plain"


def thematic_break_rest(rest: str) -> bool:
    trimmed = rest.strip(" \t")
    if not trimmed or trimmed[0] not in "-*_":
        return False
    first = trimmed[0]
    count = 0
    for ch in trimmed:
        if ch == first:
            count += 1
        elif ch not in " \t":
            return False
    return count >= 3


def underline_level(line: str) -> int | None:
    m = re.fullmatch(r" {0,3}(=+|-+)[ \t]*", line)
    if not m:
        return None
    return 1 if m.group(1)[0] == "=" else 2


def opens_comment(line: str) -> bool:
    """HTML 주석 덩이(`<!--`)를 여는 줄 — 앞 빈칸 셋까지 (326 · Swift `BlockContext.opensComment`). 울타리 · 주석 밖에서만 뜻이 있다."""
    return leading_width(line) <= 3 and line.lstrip(" \t").startswith("<!--")


def context_roles(lines: list[str], editor: bool = True, inside_comment: bool = False) -> list[str]:
    """`editor=False` 는 표준 그대로 (cmark-gfm 에 대어 보는 셈), `True` 는 편집기 — 치는 중인 줄(`is_tentative`)을
    목록을 시작하는 줄로 본다 (빌드 69 · 9번). 둘이 갈리는 것은 그 줄 언저리뿐이다.

    `indentedCode` (빌드 78 사용자 화면) — 빈 줄 · 제목 · 울타리 뒤의 네 칸 줄은 **열린 목록 항목 안이 아니면** 코드다.
    열린 목록(항목 글이 시작하는 칸)은 빈 줄을 건너서도 산다. Swift 는 `defer`, 여기는 `try/finally` 로 같은 자리에서 고친다.

    `comment` (326) — HTML 주석 덩이의 줄. `<!--` 로 여는 줄부터 `-->` 가 든 줄까지(닫지 않으면 글 끝까지). 빈 줄도 안에 든다.
    울타리 안의 `<!--` 는 글자다. 주석은 글을 끊는다(CommonMark 의 HTML 덩이 2번)."""
    roles = ["normal"] * len(lines)
    paragraph = None
    in_fence = False
    in_comment = inside_comment
    container = False
    open_lists: list[int] = []      # 열린 항목들의 글 칸, 바깥부터 (363 — 예전에는 맨 안쪽 하나만 알아 깊은 형제를 코드로 봤다)
    after_blank = True
    for i, line in enumerate(lines):
        kind = context_kind(line)
        if in_comment:
            roles[i] = "comment"
            if "-->" in line:
                in_comment = False
            continue
        if in_fence:
            if kind == "fence":
                in_fence = False
            else:
                roles[i] = "code"       # 200 — 울타리 안 줄은 글자 그대로 (읽기 화면도 코드로 그린다)
            continue
        if kind == "blank":
            paragraph = None
            container = False
            after_blank = True
            continue
        width = leading_width(line)
        starts_comment = opens_comment(line)
        lazy = not after_blank and kind == "plain" and not starts_comment and (paragraph is not None or container)
        try:
            if starts_comment:
                roles[i] = "comment"
                in_comment = "-->" not in line
                paragraph = None
                container = False
                continue
            if editor and is_tentative(line):
                paragraph = None
                container = True
                continue
            if paragraph is not None:
                level = underline_level(line)
                if level is not None:
                    for row in range(paragraph, i):
                        roles[row] = "heading1" if level == 1 else "heading2"
                    roles[i] = "underline"
                    paragraph = None
                    continue
                if kind == "plain":
                    continue
                # 282 — 열린 목록 항목 **안의 문단** 밑에 그 항목 글 칸보다 덜 들여쓴 항목 줄이 오면 **같은 목록의 다음 항목**이다
                # (cmark: `1. 가 · 빈 줄 · ␣␣␣설명 · 2. 나` 는 둘째 항목). 예전에는 글 밑의 `2.` 처럼 이어지는 글로 봐서
                # 엔터가 번호를 잇지 않고 번호 맞추기도 건너뛰었다. 항목 안에서 같은 깊이로 오는 `2.` 는 여전히 이어지는 글이다.
                sibling = kind == "weakItem" and bool(open_lists) and width < open_lists[-1]
                if kind in ("weakItem", "indented") and not sibling:
                    roles[i] = "continuation"
                    continue
                paragraph = None
            if kind == "fence":
                in_fence = True
                container = False
            elif kind == "plain":
                if not container:
                    paragraph = i
            elif kind in ("container", "weakItem"):
                container = True
            elif kind == "indented":
                if not container:
                    inside = next((column for column in reversed(open_lists) if column <= width), None)
                    if inside is None or width >= inside + 4:
                        roles[i] = "indentedCode"
                    elif item_content(line) is not None:
                        container = True
            elif kind == "other":
                container = False
        finally:
            content = item_content(line) if kind in ("container", "weakItem", "indented") else None
            if roles[i] not in ("indentedCode", "continuation") and content is not None:
                while open_lists and open_lists[-1] > width:
                    open_lists.pop()
                open_lists.append(content)
            elif roles[i] != "indentedCode" and not lazy:
                while open_lists and open_lists[-1] > width:
                    open_lists.pop()
            after_blank = False
    return roles


def leading_width(line: str) -> int:
    width = 0
    for ch in line:
        if ch == " ":
            width += 1
        elif ch == "\t":
            width += 4
        else:
            break
    return width


def item_content(line: str):
    """목록 항목 줄이면 글이 시작하는 칸 (Swift `BlockContext.itemContent`). 인용은 목록이 아니다."""
    i, width = 0, 0
    while i < len(line) and line[i] in " \t":
        width += 4 if line[i] == "\t" else 1
        i += 1
    m = re.match(r"[-*+]|[0-9]{1,9}[.)]", line[i:])
    if not m:
        return None
    after = i + len(m.group(0))
    if after < len(line) and line[after] not in " \t":
        return None
    spaces = 0
    while after < len(line) and line[after] == " ":
        spaces += 1
        after += 1
    if after == len(line) or spaces > 4:
        spaces = 1
    return width + len(m.group(0)) + spaces


def is_tentative(line: str) -> bool:
    """치는 중일 수 있는 줄 — 빈 항목 · 짧은 밑줄. 편집기는 커서가 그 줄에 있는 동안 역할을 미룬다 (Swift `isTentative`)."""
    if context_kind(line) == "weakItem":
        rest = line.lstrip(" \t")
        marker = re.match(r"[^ \t]*", rest).group(0)
        if not rest[len(marker):].strip(" \t"):
            return True
    return underline_level(line) == 2 and line.count("-") < 3


def judged_comment_lines(lines: list[str]) -> list[bool]:
    """**심판** (326) — markdown-it 이 HTML 덩이로 읽은 줄 가운데 첫 줄이 `<!--`(앞 빈칸 셋까지)인 덩이의 줄들.
    목록 항목 안의 주석도 든다(첫 줄 앞 빈칸이 셋까지면). 인용(`>`) 안은 줄이 `>` 로 시작하므로 빠진다 — 셈도 그렇다.
    cmark-gfm 에도 묻는다 — 날 HTML 을 그대로 내게 하고 주석 덩이 글이 **그대로 한 덩이로** 나오는지 본다."""
    body = "\n".join(lines)
    marks = [False] * len(lines)
    groups = []
    for token in make_parser().parse(body):
        if token.type != "html_block" or not token.map:
            continue
        start, end = token.map
        if not opens_comment(lines[start]):
            continue
        for row in range(start, min(end, len(lines))):
            marks[row] = True
        groups.append(token.content)
    rendered = cmarkgfm.github_flavored_markdown_to_html(body, options=cmarkgfm.Options.CMARK_OPT_UNSAFE)
    for content in groups:
        if content.rstrip("\n") not in rendered:
            raise SystemExit(f"::error::주석 덩이가 cmark 와 다르다 — {content!r}:\n{rendered}")
    return marks


FIRST_LINE_CASES = ROOT / "Tools" / "golden" / "first-line-cases.json"


def build_first_line_cases() -> list[dict]:
    """326 · 327 — 제목 앞의 주석. 첫 줄 · 이름 바꾸기 · 주석 줄 · 읽기 화면의 주석 칸 수.
    주석 줄은 셈(`context_roles`)이 낸 것을 **심판(markdown-it · cmark-gfm)에 대어 본 뒤에** 싣는다."""
    spec = json.loads(FIRST_LINE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = "\n".join(case["lines"])
        # 347 — 파일 이름은 사례가 적으면 그것, 아니면 첫 줄을 따라 지은 이름(이름 맞추기를 켠 보통 노트).
        file_name = case.get("fileName") or (safe_file_name(first_line(text) or "", "노트") + ".md")
        _, body = split_front_matter(text)
        body_lines = body.split("\n")
        comments = [r == "comment" for r in context_roles(body_lines)]
        if comments != judged_comment_lines(body_lines):
            raise SystemExit(f"::error::[{case['name']}] 주석 줄이 심판과 다르다")
        # 읽기 화면은 주석 덩이마다 접힌 칸 하나 — 겹친 자리(목록 · 인용 안)도 센다. 칸 이름은 여닫는 표시를 뗀 글의 줄 수.
        contents = [token.content for token in make_parser().parse(body)
                    if token.type == "html_block" and token.content.lstrip(" \t").startswith("<!--")]
        blocks = len(contents)
        out.append({
            "name": case["name"],
            "text": text,
            "firstLine": first_line(text),
            "retitled": replacing_first_line(text, "새 제목"),
            "titleSourceLine": title_source_line(text),
            "fileName": file_name,
            "repeatedTitleLine": repeated_title_line(text, file_name),
            "commentLines": comments,
            "commentBlocks": blocks,
            "commentLabels": [comment_label(c) for c in contents],
        })
    return out


def comment_label(raw: str) -> str:
    """접힌 주석 칸의 이름 (Swift `MarkdownHTML.commentBox` · `CommentLabels`) — 여닫는 표시를 뗀 글이 두 줄 이상이면 줄 수를 단다."""
    inner = raw.strip()
    if inner.startswith("<!--") and inner.endswith("-->"):
        inner = inner[4:-3] if len(inner) >= 7 else ""     # `<!-->` · `<!--->` — 표시가 겹친 빈 주석
    elif inner.startswith("<!--"):
        inner = inner[4:]
    text = inner.strip()
    count = len(text.split("\n")) if text else 0
    return f"주석 · {count}줄" if count > 1 else "주석"


def build_context_cases() -> list[dict]:
    """역할을 셈하고, **cmark-gfm 이 그린 것과 맞는지** 본다.

    - 제목 역할의 줄들은 `<hN>` 하나로 나와야 한다 (글은 줄마다 앞뒤 빈칸을 떼고 줄바꿈으로 잇는다).
    - 이어지는 줄은 목록 · 코드가 아니라 **글 그대로** HTML 에 있어야 한다.
    - `<h1>` · `<h2>` · `<hr />` 의 수가 역할로 센 수와 같아야 한다.
    """
    import html as htmllib
    spec = json.loads(CONTEXT_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        lines = case["lines"]
        roles = context_roles(lines, editor=False)      # 표준 — cmark-gfm 에 대어 본다
        rendered = cmark_html("\n".join(lines))
        if [r == "comment" for r in roles] != judged_comment_lines(lines):
            raise SystemExit(f"::error::[{case['name']}] 주석 줄이 심판과 다르다 — {roles} · {judged_comment_lines(lines)}")
        groups: list[tuple[int, list[str]]] = []
        current: list[str] = []
        for line, role in zip(lines, roles):
            if role in ("heading1", "heading2"):
                current.append(line.strip(" \t"))
            elif role == "underline":
                groups.append((1 if underline_level(line) == 1 else 2, current))
                current = []
        for level, content in groups:
            want = f"<h{level}>" + htmllib.escape("\n".join(content), quote=True) + f"</h{level}>"
            if want not in rendered:
                raise SystemExit(f"::error::[{case['name']}] 제목이 cmark 와 다르다 — {want!r} 가 없다:\n{rendered}")
        # 200 — 코드 역할의 줄은 cmark 도 `<pre>` 안에 글자 그대로 그려야 한다.
        blocks = "".join(re.findall(r"<pre[^>]*>.*?</pre>", rendered, flags=re.S))
        for line, role in zip(lines, roles):
            if role in ("code", "indentedCode") and line.strip() and htmllib.escape(line.strip(), quote=False) not in blocks:
                raise SystemExit(f"::error::[{case['name']}] 코드 줄 {line!r} 이 cmark 의 <pre> 안에 없다:\n{rendered}")
        # 네 칸 코드 (빌드 78) — **코드 덩어리 수**가 cmark 의 `<pre>` 수와 같아야 한다. 울타리 덩어리 하나씩 + 네 칸 코드 줄의 덩어리
        # (빈 줄만 사이에 두고 이어지면 한 덩어리). 코드가 아닌 네 칸 줄을 코드로 보거나 그 반대면 수가 갈린다.
        groups_code = 0
        previous = None             # 직전의 빈 줄 아닌 줄의 역할
        fence_open = False
        for line, role in zip(lines, roles):
            if role == "comment":
                continue
            kind = context_kind(line)
            if not fence_open and kind == "fence" and role == "normal":
                groups_code += 1
                fence_open = True
            elif fence_open and kind == "fence" and role == "normal":
                fence_open = False
            if role == "indentedCode" and previous != "indentedCode":
                groups_code += 1
            if kind != "blank":
                previous = role
        if rendered.count("<pre") != groups_code:
            raise SystemExit(f"::error::[{case['name']}] 코드 덩어리 수가 다르다 — cmark {rendered.count('<pre')} · 셈 {groups_code}:\n{rendered}")
        for line, role in zip(lines, roles):
            if role == "continuation" and htmllib.escape(line.strip(" \t"), quote=True) not in rendered:
                raise SystemExit(f"::error::[{case['name']}] 이어지는 줄 {line!r} 이 글 그대로가 아니다:\n{rendered}")
        atx = {1: 0, 2: 0}
        breaks = 0
        in_fence = False
        for line, role in zip(lines, roles):
            if role == "comment":
                continue
            kind = context_kind(line)
            if in_fence:
                in_fence = kind != "fence"
                continue
            if kind == "fence":
                in_fence = True
                continue
            rest = line.lstrip(" ")
            for level in (1, 2):
                if rest.startswith("#" * level + " ") and not rest.startswith("#" * (level + 1)):
                    atx[level] += 1
            if role == "normal" and kind == "other" and thematic_break_rest(rest):
                breaks += 1
        for level in (1, 2):
            want = atx[level] + sum(1 for lv, _ in groups if lv == level)
            if rendered.count(f"<h{level}>") != want:
                raise SystemExit(f"::error::[{case['name']}] <h{level}> 수가 다르다 — cmark {rendered.count(f'<h{level}>')} · 셈 {want}:\n{rendered}")
        if rendered.count("<hr />") != breaks:
            raise SystemExit(f"::error::[{case['name']}] 수평선 수가 다르다 — cmark {rendered.count('<hr />')} · 셈 {breaks}:\n{rendered}")
        out.append({"name": case["name"], "lines": lines, "roles": context_roles(lines),
                    "tentative": [is_tentative(line) for line in lines]})
    return out


# ── 폴더 안의 폴더 (203) — Swift `FolderTree` 와 같은 셈 ─────────────────────────

def folder_depth(path: str) -> int:
    return 0 if not path else len([p for p in path.split("/") if p])


def folder_parent(path: str) -> str:
    return path.rsplit("/", 1)[0] if "/" in path else ""


def folder_children(folder: str, paths: list[str]) -> list[str]:
    return [p for p in paths if p and folder_parent(p) == folder]


def folder_sidebar(paths: list[str]) -> list[dict]:
    out = []
    for top in folder_children("", paths):
        below = folder_children(top, paths)
        out.append({"path": top, "depth": 1, "subfolders": len(below)})
        for child in below:
            out.append({"path": child, "depth": 2, "subfolders": len(folder_children(child, paths))})
    return out


def folder_renamed(path: str, name: str) -> str:
    up = folder_parent(path)
    return name if not up else up + "/" + name


def folder_rebased(path: str, old: str, new: str):
    if not old:
        return None
    if path == old:
        return new
    if not path.startswith(old + "/"):
        return None
    return new + path[len(old):]


def folder_moved(path: str, parent: str) -> str:
    name = path.rsplit("/", 1)[-1]
    return name if not parent else parent + "/" + name


def folder_move_targets(path: str, paths: list[str]) -> list[str]:
    """204 — 옮겨 넣을 자리: 맨 위(이미 맨 위면 빼고) + 최상위 폴더 (자기 · 지금 자리 빼고)."""
    here = folder_parent(path)
    out = [] if not here else [""]
    out += [top for top in folder_children("", paths) if top != path and top != here]
    return out


def folder_creation_parent(selected: str) -> str:
    """218 — 새 폴더를 만들 자리: 고른 폴더 안, 두 단계(만들 수 있는 끝)면 최상위 조상 안."""
    parts = [p for p in selected.split("/") if p]
    return "/".join(parts[:min(len(parts), 2 - 1)])


def build_folder_tree_cases() -> list[dict]:
    spec = json.loads(FOLDER_TREE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        paths = case["paths"]
        item = {"name": case["name"], "paths": paths, "sidebar": folder_sidebar(paths),
                "depths": [folder_depth(p) for p in paths],
                "children": {f: folder_children(f, paths) for f in case.get("open", [])}}
        if "rename" in case:
            r = case["rename"]
            item["rename"] = {**r, "result": folder_renamed(r["path"], r["to"])}
        if "rebase" in case:
            item["rebase"] = [{**r, "result": folder_rebased(r["path"], r["old"], r["new"])}
                              for r in case["rebase"]]
        if "move" in case:
            item["move"] = [{**m, "result": folder_moved(m["path"], m["into"])} for m in case["move"]]
            for m in item["move"]:
                if folder_depth(m["result"]) > 2:
                    raise SystemExit(f"::error::[{case['name']}] 옮긴 폴더가 두 단계보다 깊다: {m}")
        if "create" in case:
            item["create"] = {f: folder_creation_parent(f) for f in case["create"]}
            for f, parent in item["create"].items():
                # 만든 폴더(자리 + 1)는 두 단계를 넘지 않고, 자리는 고른 폴더거나 그 조상이다.
                if folder_depth(parent) + 1 > 2 or not (parent == "" or f == parent or f.startswith(parent + "/")):
                    raise SystemExit(f"::error::[{case['name']}] 새 폴더 자리가 틀렸다: {f} → {parent}")
        if "targets" in case:
            item["targets"] = {f: folder_move_targets(f, paths) for f in case["targets"]}
            for f, ts in item["targets"].items():
                if any(t == f or t.startswith(f + "/") for t in ts):
                    raise SystemExit(f"::error::[{case['name']}] {f} 를 제 안으로 옮길 수 있게 됐다")
        out.append(item)
    return out


# ── 늘 보이는 스크롤 막대 (202) — Swift `ScrollGauge.thumb` 와 같은 셈 ──────────────────

def scroll_thumb(content: float, viewport: float, offset: float, track: float, minimum: float):
    import math
    if not all(math.isfinite(v) for v in (content, viewport, offset, track)):
        return None
    if viewport <= 0 or track <= 0 or content <= viewport + 1:
        return None
    length = min(track, max(minimum, track * viewport / content))
    progress = min(1.0, max(0.0, offset / (content - viewport)))
    return {"start": (track - length) * progress, "length": length}


def build_scroll_gauge_cases() -> list[dict]:
    spec = json.loads(SCROLL_GAUGE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        thumb = scroll_thumb(case["content"], case["viewport"], case["offset"], case["track"], case["minimum"])
        if thumb is not None:
            if not (0 <= thumb["start"] and thumb["start"] + thumb["length"] <= case["track"] + 1e-9):
                raise SystemExit(f"::error::[{case['name']}] 막대가 트랙 밖으로 나간다: {thumb}")
        out.append({**case, "thumb": thumb})
    return out


def style_facts(line: str) -> dict:
    """한 줄의 블록 종류 · 마커 뗀 내용 · 강조 구간."""
    # 표는 여러 줄이라 한 줄만으로는 markdown-it 이 표로 읽지 않는다. 편집기는 줄
    # 단위라서 `|` 로 시작하면 표 줄로 보고 고정폭 원문 그대로 둔다 (ADR-0005).
    if line.strip().startswith("|"):
        # 세로줄이 마커다 (164). `\\|` 는 칸 안의 글자라 뺀다. 마커 자리를 오프셋이 아니라
        # **가림 문자열**로 낸다 — 마커 자리는 `·`, 나머지는 원문. 오프셋이 하나라도 틀리면
        # 다른 글자가 가려진다.
        return {"block": "tableRow", "content": "", "spans": [],
                "markerMask": marker_mask(line, [m.start() for m in re.finditer(r"(?<!\\)\|", line)])}

    # **깊이 들여쓴 목록 줄은 문맥째로 물어본다** (T4). 한 줄만 주면 markdown-it 도
    # 네 칸 이상을 코드로 읽는다 — 그것이 CommonMark 다. 하지만 파일에서는 앞 줄이
    # 목록이므로 겹친 항목이 맞다. **조상 항목을 앞에 붙여** markdown-it 이 스스로
    # `겹친 항목` 이라고 답하게 한다. 기댓값을 손으로 적지 않기 위해서다.
    if indent_width(line) >= 4 and list_marker_width(line) is not None:
        return style_facts_in_list_context(line)

    tokens = make_parser().parse(line)
    if not tokens:
        return {"block": None, "content": "", "spans": []}

    first = tokens[0].type
    if first == "heading_open":
        block = "heading" + tokens[0].tag[1:]
    elif first in BLOCK_OF_TOKEN:
        block = BLOCK_OF_TOKEN[first]
    else:
        raise SystemExit(f"모르는 블록 토큰 {first!r} — {line!r}")

    if block == "codeBlock" and line.strip()[:3] in ("```", "~~~"):
        # 울타리 줄은 통째로 마커다 (165) — 수평선과 같다.
        return {"block": block, "content": "", "spans": [],
                "markerMask": marker_mask(line, range(len(line)))}
    if block in ("codeBlock", "thematicBreak"):
        return {"block": block, "content": "", "spans": []}

    inline = next((t for t in tokens if t.type == "inline"), None)
    if inline is None:
        return {"block": block, "content": "", "spans": []}

    content = inline.content
    if block in ("listItem", "orderedItem"):
        content = strip_checkbox(content)

    return {"block": block, "content": content, "spans": inline_spans(inline.children)}


def style_facts_in_list_context(line: str) -> dict:
    """조상 항목을 앞에 붙여 물어본 뒤, **마지막 항목**의 값을 쓴다."""
    goal = indent_width(line)
    # 두 칸에 한 단계씩 조상을 세운다: `- 조상`, `  - 조상`, …
    context = "".join(f"{'  ' * step}- 조상\n" for step in range(goal // 2))
    tokens = make_parser().parse(context + line)

    block = None
    for token in tokens:
        if token.type == "bullet_list_open":
            block = "listItem"
        elif token.type == "ordered_list_open":
            block = "orderedItem"
    inline = None
    for token in tokens:
        if token.type == "inline":
            inline = token
    if block is None or inline is None:
        raise SystemExit(f"문맥을 붙여도 목록으로 안 읽힌다 — {line!r}")

    content = strip_checkbox(inline.content)
    return {"block": block, "content": content, "spans": inline_spans(inline.children)}


def build_style_cases() -> list[dict]:
    spec = json.loads(STYLE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = case["text"]
        out.append({"name": case["name"], "text": text, **style_facts(text)})
    return out


# ── 탭 들여쓰기 — 설계서 §7.3 의 규칙을 파이썬으로 다시 (빌드 29 · 1번) ─────────

INDENT_STEP = "  "


def is_list_item(line: str) -> bool:
    """앞 빈칸을 뗀 뒤 `- ` · `* ` · `+ ` · `1. ` · `1) ` 로 시작하나.

    markdown-it 에 묻지 않는 이유: 한 줄만 주면 네 칸 이상 들여쓴 줄을 코드로 읽는데,
    겹친 목록은 두 단계만 내려가도 그보다 깊어진다.
    """
    rest = line.lstrip(" \t")
    if rest[:2] in ("- ", "* ", "+ "):
        return True
    digits = ""
    for ch in rest:
        if ch.isdigit():
            digits += ch
        else:
            break
    if not digits or len(digits) > 9:
        return False
    return rest[len(digits):len(digits) + 2] in (". ", ") ")


def leading_width(line: str) -> int:
    """줄 앞의 빈칸 너비 (탭은 네 칸)."""
    width = 0
    for ch in line:
        if ch == " ":
            width += 1
        elif ch == "\t":
            width += 4
        else:
            break
    return width


def content_column(line: str):
    """**글이 시작하는 칸** — 자식은 여기까지 들어가야 겹친다 (141 뒷이야기).

    마커 뒤 빈칸까지 센다. 마크다운은 마커 뒤 빈칸 1~4 칸을 딸림으로 보고 그 뒤부터가
    글이다. 다섯 칸을 넘으면 딸림은 하나이고 나머지는 항목 안의 코드다. 예전에는 빈칸을
    하나로 못 박아 `1.  글` 에서 한 칸을 덜 셌다.
    """
    indent = leading_width(line)
    rest = line.lstrip(" \t")
    m = re.match(r"^([-*+]|\d{1,9}[.)])", rest)
    if not m:
        return None
    mark_length = len(m.group(1))
    after = rest[mark_length:]
    if after.strip(" \t") == "":
        return indent + mark_length + 1          # 마커뿐인 빈 항목
    if after.startswith("\t"):
        column = indent + mark_length            # 탭은 다음 네 칸 자리까지 민다
        return column + (4 - column % 4)
    spaces = len(after) - len(after.lstrip(" "))
    if spaces == 0:
        return None
    return indent + mark_length + (1 if spaces > 4 else spaces)


def indent_block(block: str, under: str | None = None):
    """탭 — **부모의 글칸까지, 거기서 멈춘다** (139 · 141).

    139 에서는 `max(부모까지, 제 마커폭)` 이라 누를 때마다 마커폭만큼 더 깊어졌다.
    부모의 글칸보다 **네 칸**을 넘기면 마크다운은 그 줄을 목록이 아니라 앞 문단에
    딸린 글로 읽는다 — 화면은 멀쩡한데 파일이 무너진다.
    """
    lines = block.split("\n")
    first_item = next((line for line in lines if is_list_item(line)), None)
    if first_item is None:
        return None

    here = leading_width(first_item)
    target = content_column(under) if under else None
    if target is None:
        # 부모가 없거나 목록이 아니다 — 겹칠 자리가 없으니 빈칸 둘까지만.
        target = len(INDENT_STEP)
    if here >= target:
        return None                      # **더 들어갈 자리가 없다**
    pad = " " * (target - here)

    first_delta = 0
    out = []
    for index, line in enumerate(lines):
        if not line.strip():
            out.append(line)
            continue
        if index == 0:
            first_delta = len(pad.encode("utf-16-le")) // 2
        out.append(pad + line)
    return {"text": "\n".join(out), "firstLineDelta": first_delta}


def ends_list(line: str, after_blank: bool) -> bool:
    """**이 줄이 목록을 끝내나** (363). 항목 · 빈 줄은 아니다. 항목 밑의 설명 줄은 목록 안이다 — 빈 줄 없이 붙은 글, 빈 줄 뒤라도
    들여쓴 글. 제목 · 인용 · 표 · 울타리 · 수평선 · 주석은 (들여썼어도) 예전처럼 거기서 끊는다."""
    if not line.strip() or is_list_item(line):
        return False
    rest = line.strip()
    if context_kind(rest) != "plain" or rest.startswith("<!--"):
        return True
    return after_blank and leading_width(line) == 0


def list_slots(lines: list[str], items: list[bool]) -> list[dict]:
    """줄마다 (무엇 · 단계 · 게으른 이음인가). 항목의 단계는 1 부터, 글줄의 단계는 그 글을 품은 항목의 단계(0 은 목록 밖).

    게으른 이음(`lazy`) — 빈 줄 없이 붙었는데 항목 글 칸보다 덜 들여쓴 글. 칸을 옮기지 않는다."""
    columns: list[int] = []
    out: list[dict] = []
    after_blank = True
    for line, item in zip(lines, items):
        if not line.strip():
            out.append({"kind": "blank", "depth": len(columns), "lazy": False})
            after_blank = True
            continue
        width = leading_width(line)
        if item:
            while columns and columns[-1] > width:
                columns.pop()
            column = content_column(line)
            columns.append(column if column is not None else width + len(INDENT_STEP))
            out.append({"kind": "item", "depth": len(columns), "lazy": False})
        else:
            lazy = False
            if not is_list_item(line) and ends_list(line, after_blank):
                columns = []
            elif after_blank:
                while columns and columns[-1] > width:
                    columns.pop()
            else:
                lazy = bool(columns) and width < columns[-1]
            out.append({"kind": "text", "depth": len(columns), "lazy": lazy})
        after_blank = False
    return out


def item_flags(lines: list[str]) -> list[bool]:
    """항목 줄인가 — 글에 이어지는 `2. ` · 울타리 · 주석 안의 `- ` 는 항목이 아니다. 네 칸 들여쓴 줄은 항목으로 둔다 (112)."""
    return [is_list_item(line) and role not in ("continuation", "code", "comment")
            for line, role in zip(lines, context_roles(lines))]


def list_span(at: int, lines: list[str], seed_may_continue: bool = False):
    """`at` 줄이 든 **목록 한 덩이** (처음, 끝 다음). 목록이 아니면 None. 끝의 빈 줄은 뺀다."""
    if not (0 <= at < len(lines)):
        return None
    items = item_flags(lines)
    if not items[at]:
        if not (seed_may_continue and is_list_item(lines[at])):
            return None
        rest = list_span(0, lines[at:])
        return (at, at + rest[1]) if rest else None
    start = None
    end = 0
    for i, slot in enumerate(list_slots(lines, items)):
        if slot["kind"] == "blank":
            continue
        if slot["depth"] == 0:
            if i > at:
                break
            start = None
            continue
        if start is None:
            start = i
        end = i + 1
    return (start, end) if start is not None else None


def slots_subtree_end(index: int, slots: list[dict]) -> int:
    depth = slots[index]["depth"]
    last = index + 1
    for i in range(index + 1, len(slots)):
        slot = slots[i]
        if slot["kind"] == "blank":
            continue
        if slot["kind"] == "item" and slot["depth"] <= depth:
            break
        if slot["kind"] == "text" and slot["depth"] < depth:
            break
        last = i + 1
    return last


def subtree_end(index: int, lines: list[str]) -> int:
    """이 항목에 딸린 아래 줄들의 **끝 다음 자리** (148). 설명 줄도 딸린 줄이다 (363)."""
    if not (0 <= index < len(lines)):
        return index
    slots = list_slots(lines, item_flags(lines))
    return slots_subtree_end(index, slots) if slots[index]["kind"] == "item" else index + 1


def reindented(line: str, delta: int) -> str:
    """앞 빈칸을 `delta` 만큼. 탭만으로 들여쓴 줄은 네 칸 자리에 서는 동안 탭으로 둔다."""
    rest = line.lstrip(" \t")
    lead = line[:len(line) - len(rest)]
    width = max(0, leading_width(line) + delta)
    if lead and lead.strip("\t") == "" and width % 4 == 0:
        return "\t" * (width // 4) + rest
    return " " * width + rest


def move_items(lines: list[str], first: int, count: int, deeper: bool):
    """**고른 항목들을 한 단계씩** 밀거나 당긴다 (362 · 364 ~ 366). `lines` 는 목록 한 덩이. 할 일이 없으면 None.

    - 딸린 줄은 함께 간다. 고른 줄이 이미 다른 고른 항목에 딸렸으면 따로 움직이지 않는다.
    - 밀기: 바로 위 **형제**의 자식이 된다 — 그 형제에게 자식이 있으면 마지막 자식과 같은 칸. 붙을 형제가 없으면 아무 일도 없다.
    - 당기기: 부모와 같은 칸으로. 뒤에 남은 형제들은 당긴 항목의 자식이 되므로 그 글 칸에 맞춘다. 맨 바깥이면 앞 빈칸만 없앤다.
    """
    items = item_flags(lines)
    out = list(lines)

    def shift(start, end, delta, slots):
        for i in range(start, end):
            if out[i].strip() and not slots[i]["lazy"]:
                out[i] = reindented(out[i], delta)

    slots = list_slots(out, items)
    roots, covered = [], 0
    for i in range(max(first, 0), min(first + max(count, 1), len(lines))):
        if items[i] and i >= covered:
            roots.append(i)
            covered = slots_subtree_end(i, slots)

    for order, root in enumerate(roots):
        slots = list_slots(out, items)
        depth, here = slots[root]["depth"], leading_width(out[root])
        end = slots_subtree_end(root, slots)
        if deeper:
            sibling = last_child = None
            for i in range(root - 1, -1, -1):
                slot = slots[i]
                if slot["kind"] == "blank" or slot["lazy"]:
                    continue
                if slot["depth"] < depth:
                    break
                if slot["kind"] == "item" and slot["depth"] == depth:
                    sibling = i
                    break
                if slot["kind"] == "item" and slot["depth"] == depth + 1 and last_child is None:
                    last_child = i
            if sibling is None:
                if order == 0:
                    return None
                continue
            target = leading_width(out[last_child]) if last_child is not None else content_column(out[sibling])
            shift(root, end, target - here, slots)
        elif depth <= 1:
            if here == 0:
                continue
            shift(root, end, -here, slots)
            # 같이 들여써 있던 아래 형제는 그대로 두면 이 항목의 자식이 된다 — 함께 나온다.
            while end < len(out):
                while end < len(out) and slots[end]["kind"] == "blank":
                    end += 1
                if end >= len(out) or slots[end]["kind"] != "item" or slots[end]["depth"] != 1:
                    break
                width = leading_width(out[end])
                if width < content_column(out[root]):
                    break
                stop = slots_subtree_end(end, slots)
                shift(end, stop, -width, slots)
                end = stop
        else:
            parent = next(i for i in range(root - 1, -1, -1)
                          if slots[i]["kind"] == "item" and slots[i]["depth"] == depth - 1)
            stop = slots_subtree_end(parent, slots)
            shift(root, end, leading_width(out[parent]) - here, slots)
            column = content_column(out[root])
            solid = [i for i in range(end, stop) if slots[i]["kind"] != "blank" and not slots[i]["lazy"]]
            lead = next((i for i in solid if slots[i]["kind"] == "item"), solid[0] if solid else None)
            if lead is not None:
                width = leading_width(out[lead])
                children = [i for i in range(root + 1, end)
                            if slots[i]["kind"] == "item" and slots[i]["depth"] == depth + 1]
                want = leading_width(out[children[-1]]) if children else min(max(width, column), column + 3)
                shift(end, stop, want - width, slots)
    if out == lines:
        return None
    return renumbered("\n".join(out), items).split("\n")


def solid_rows(slots: list[dict], start: int, end: int) -> list[int]:
    """빈 줄 · 게으르게 이어진 글을 뺀 줄 — 칸을 옮길 줄."""
    return [i for i in range(start, end) if slots[i]["kind"] != "blank" and not slots[i]["lazy"]]


def adopt_children(lines: list[str], row: int, marker: str):
    """**엔터로 새 항목이 끼어들면 딸린 줄은 새 항목의 것이 된다** (367, 앱의 `ListEditing.adopt`).

    새 마커의 글 칸이 옛 항목과 다르면(`9. ` → `10. `) 딸린 줄을 그만큼 옮긴다 — 안 옮기면 표준은 세 칸 들여쓴 줄을
    `10. ` 의 자식으로 읽지 않는다. `lines` 는 엔터를 치기 **전**의 덩이, `marker` 는 새 줄의 앞머리. 옮길 것이 없으면 None."""
    if not (0 <= row < len(lines)):
        return None
    slots = list_slots(lines, item_flags(lines))
    if slots[row]["kind"] != "item":
        return None
    delta = content_column(marker + "가") - content_column(lines[row])
    if delta == 0:
        return None
    out = list(lines)
    for i in solid_rows(slots, row + 1, slots_subtree_end(row, slots)):
        out[i] = reindented(out[i], delta)
    return None if out == lines else out


def release_children(lines: list[str], row: int):
    """**맨 바깥 항목의 마커를 떼면 딸린 줄이 설 칸** (367, 앱의 `ListEditing.release`).

    마커를 뗀 줄은 글이 된다. 딸린 줄을 그대로 두면 네 칸 넘게 들여쓴 자식은 코드나 이어지는 글로 읽힌다.
    - 뗀 줄이 **위 형제 안의 글**로 남으면(빈 줄 없이 이어진다) 딸린 줄은 그 형제의 자식 칸으로.
    - 아니면(첫 항목 · 빈 줄 뒤) 맨 앞으로 — 맨 바깥 항목이 된다.
    돌려주는 것은 마커까지 뗀 덩이. 딸린 줄이 없거나 맨 바깥 항목이 아니면 None — 부른 쪽이 예전대로 마커만 뗀다."""
    if not (0 <= row < len(lines)):
        return None
    items = item_flags(lines)
    slots = list_slots(lines, items)
    if slots[row]["kind"] != "item" or slots[row]["depth"] != 1:
        return None
    action = unlist(lines[row])
    if action is None or action["text"] != "":
        return None
    rows = solid_rows(slots, row + 1, slots_subtree_end(row, slots))
    if not rows:
        return None
    out = list(lines)
    out[row] = from_units(to_units(lines[row])[action["length"]:])
    flags = list(items)
    flags[row] = False
    target = 0
    if list_slots(out, flags)[row]["depth"] >= 1:
        last_child = None
        for i in range(row - 1, -1, -1):
            slot = slots[i]
            if slot["kind"] == "blank" or slot["lazy"]:
                continue
            if slot["kind"] == "item" and slot["depth"] == 1:
                target = leading_width(lines[last_child]) if last_child is not None else content_column(lines[i])
                break
            if slot["kind"] == "item" and slot["depth"] == 2 and last_child is None:
                last_child = i
    width = min(leading_width(lines[i]) for i in rows)
    for i in rows:
        out[i] = reindented(out[i], target - width)
    return out


def depths_in(lines: list[str]) -> list[int]:
    """줄마다 몇 단계인가 — **마크다운이 세는 대로** (141). 목록이 아닌 줄은 0.

    설명 줄은 목록을 끊지 않는다 (363). 편집기는 오래도록 앞 빈칸 ÷ 2 로 그렸다. 두 잣대가 달라 화면과 파일이 갈렸다."""
    slots = list_slots(lines, [is_list_item(line) for line in lines])
    return [0 if slot["kind"] == "text" else slot["depth"] for slot in slots]


def check_depths(case: str, lines: list[str]) -> None:
    """**셈이 파서와 같은가** — markdown-it 이 연 항목의 깊이와 맞춰 본다 (141).

    글이 아니라 **항목**을 센다. 글줄은 파서가 앞 문단에 붙여 버려 줄과 1:1 로
    맞지 않는다 — 목록 항목은 `list_item_open` 하나에 한 줄로 또박또박 대응한다.
    """
    text = "\n".join(lines) + "\n"
    nesting_count(text)          # 두 심판이 같은 말을 하는지 먼저 본다
    md = make_parser()
    seen, depth = [], 0
    for token in md.parse(text):
        if token.type in ("bullet_list_open", "ordered_list_open"):
            depth += 1
        elif token.type in ("bullet_list_close", "ordered_list_close"):
            depth -= 1
        elif token.type == "list_item_open":
            seen.append(depth)
    mine = [d for d, line in zip(depths_in(lines), lines) if is_list_item(line)]
    if len(seen) != len(mine):
        raise SystemExit(
            f"::error::[{case}] 줄이 목록에서 튕겨 나갔다 — 항목 {len(mine)}줄인데 파서는 {len(seen)}개:\n{text}")
    if seen != mine:
        raise SystemExit(f"::error::[{case}] 단계가 어긋난다 — 내 셈 {mine} · 파서 {seen}:\n{text}")


def outdent_block(block: str, to: str | None = None):
    """시프트 탭 — **더 얕은 위 줄**의 들여쓰기까지 나온다 (139)."""
    lines = block.split("\n")
    first = next((line for line in lines if line.strip()), None)
    here = leading_width(first) if first is not None else 0
    target = leading_width(to) if to else 0
    amount = here - target if here > target else len(INDENT_STEP)

    changed = False
    first_delta = 0
    out = []
    for index, line in enumerate(lines):
        removed = 0
        if line.startswith("\t"):
            line = line[1:]
            removed = 1
        else:
            while removed < amount and line.startswith(" "):
                line = line[1:]
                removed += 1
        if removed:
            changed = True
            if index == 0:
                first_delta = -removed
        out.append(line)
    if not changed:
        return None
    return {"text": "\n".join(out), "firstLineDelta": first_delta}


def renumbered(block: str, items: list[bool] | None = None) -> str:
    """**앱이 하는 그대로** — 들여쓴 직후에 번호를 다시 매긴다 (129)."""
    for fix in reversed(renumber_block(block, items=items)):
        units = to_units(block)
        head = from_units(units[:fix["start"]])
        tail = from_units(units[fix["start"] + fix["length"]:])
        block = head + fix["number"] + tail
    return block


def check_nesting(case: str, parent: str, indented: str) -> None:
    """**정말 겹쳤나** — 파서에게 묻는다 (139 가 여기서 났다).

    편집기가 겹쳐 그린다고 파일이 겹친 것은 아니다. 부모 줄과 들여쓴 줄을 붙여
    markdown-it 에 넘겨, 목록 **안에 목록**이 생겼는지 본다.
    """
    # **앱이 하는 그대로 본다** — 들여쓴 **직후에 번호를 다시 매긴다** (129). 그 둘을
    # 따로 보면 헛것을 잡는다: `1. 하나` 아래의 `2. 둘` 은 마크다운이 겹치지 않는 것으로
    # 읽지만(번호가 1이 아닌 목록은 문단을 못 끊는다), 앱에서는 곧바로 `1.` 이 된다.
    block = parent + "\n" + indented
    block = renumbered(block, [is_list_item(line) for line in block.split("\n")])

    # `<ol start="10">` 처럼 **속성이 붙은 태그**도 센다 — `<ol>` 만 찾으면 못 잡는다.
    # **심판 둘에게 함께 묻는다** — markdown-it 과 cmark-gfm (앱의 읽기 모드 계열).
    inner = nesting_count(block + "\n")
    # 부모가 목록이면 **겹쳐야** 하고, 목록이 아니면 겹칠 자리가 없으니
    # **목록으로 남기만** 하면 된다 (141 — `10. ` 을 네 칸 넣어 코드로 만들던 자리).
    want = 2 if is_list_item(parent) else 1
    if inner < want:
        trouble = "들여썼는데 겹치지 않았다" if want == 2 else "들여썼더니 목록이 아니게 됐다"
        raise SystemExit(f"::error::[{case}] {trouble}:\n{block}")


def build_indent_cases() -> list[dict]:
    spec = json.loads(INDENT_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        under = case.get("under")
        shallower = case.get("shallower")
        indented = indent_block(case["text"], under)
        # 부모를 준 사례는 **정말 겹쳤는지**까지 본다.
        if under and indented:
            check_nesting(case["name"], under, indented["text"])
            # 그리고 **화면이 그릴 단계**가 파서와 같은지도 (141).
            joined = under + "\n" + indented["text"]
            joined = renumbered(joined, [is_list_item(line) for line in joined.split("\n")])
            check_depths(case["name"], joined.split("\n"))
        # **한 번 더 눌러도 안 깊어진다** (141). 천장이 없으면 목록에서 튕겨 나간다.
        if indented and indent_block(indented["text"], under) is not None:
            raise SystemExit(
                f"::error::[{case['name']}] 한 번 더 눌렀더니 또 들어갔다:\n{indented['text']!r}")
        out.append({
            "name": case["name"],
            "text": case["text"],
            "under": under,
            "shallower": shallower,
            "indented": indented,
            "outdented": outdent_block(case["text"], shallower),
        })
    return out


def offset_of_line(index: int, lines: list[str]) -> int:
    """줄 차례가 덩이 안에서 시작하는 자리 (UTF-16, 150)."""
    return sum(u16len(line) + 1 for line in lines[:max(0, index)])


def list_reading(lines: list[str]) -> dict:
    """**표준이 읽는 목록** — 항목 줄마다 (단계, 보이는 번호). 글머리표는 번호가 None."""
    out, stack = {}, []
    text = "\n".join(lines) + "\n"
    nesting_count(text)
    for token in make_parser().parse(text):
        if token.type == "bullet_list_open":
            stack.append(None)
        elif token.type == "ordered_list_open":
            start = token.attrGet("start")
            stack.append(1 if start is None else int(start))
        elif token.type in ("bullet_list_close", "ordered_list_close"):
            stack.pop()
        elif token.type == "list_item_open":
            out[token.map[0]] = (len(stack), stack[-1])
            if stack[-1] is not None:
                stack[-1] += 1
    return out


def list_written(lines: list[str]) -> dict:
    """**편집 화면이 그리는 목록** — `list_reading` 과 같은 꼴."""
    out = {}
    for i, (line, depth, item) in enumerate(zip(lines, depths_in(lines), item_flags(lines))):
        if item:
            digits = re.match(r"[ \t]*([0-9]{1,9})[.)] ", line)
            out[i] = (depth, int(digits.group(1)) if digits else None)
    return out


def check_moved(case: str, lines: list[str], first: int, count: int, deeper: bool, moved) -> None:
    """옮긴 결과가 약속대로인가 — 파서에게 묻는다 (362 ~ 366)."""
    def fail(why):
        raise SystemExit(f"::error::[{case}] {why}:\n" + "\n".join(lines) + "\n→\n" + "\n".join(moved or []))
    if moved is None:
        return
    before, after = list_reading(lines), list_reading(moved)
    if list_written(moved) != after:
        fail(f"화면과 읽기가 다르다 — {list_written(moved)} · {after}")
    if [l.strip() for l in lines if not is_list_item(l)] != [l.strip() for l in moved if not is_list_item(l)]:
        fail("설명 글이 바뀌었다")
    if set(before) != set(after):
        fail("항목이 생기거나 없어졌다")
    step = 1 if deeper else -1
    # 고른 줄 — 움직일 수 있는 것은 저마다 딱 한 단계. 맨 바깥은 더 나올 데가 없다.
    covered = 0
    for i in range(first, min(first + count, len(lines))):
        if i not in before or i < covered:
            continue
        covered = subtree_end(i, lines)
        want = max(before[i][0] + step, 1)
        for j in range(i, covered):
            if j in before and after[j][0] - before[j][0] != want - before[i][0]:
                fail(f"{j}번째 줄이 {after[j][0] - before[j][0]} 단계 움직였다")
    for i in before:
        if (i < first or i >= max(covered, first + count)) and after[i][0] != before[i][0]:
            fail(f"고르지 않은 {i}번째 줄의 단계가 바뀌었다")


def random_outline(rnd) -> list[str]:
    """설명 줄 · 문단 · 두 자리 번호 · 네 칸/탭 들여쓰기가 섞인 개요 하나."""
    lines: list[str] = []
    unit = rnd.choice(["fit", "fit", "fit", "    ", "\t"])

    def grow(lead, depth):
        kind = rnd.choice(["n", "b", "c"])
        start = rnd.choice([1, 1, 1, 9]) if depth == 1 else 1
        for number in range(start, start + rnd.randint(1, 4)):
            if len(lines) > 11:
                return
            mark = {"n": f"{number}. ", "b": "- ", "c": "- [ ] "}[kind]
            wide = len(mark) if kind == "n" else 2
            inner = lead + (" " * wide if unit == "fit" else unit)
            if unit != "fit" and wide > 4:
                return
            lines.append(lead + mark + rnd.choice(["가", "나나", "다 라"]))
            dice = rnd.random()
            if dice < .15:
                lines.append(inner + "설명")
            elif dice < .22:
                lines.extend(["", inner + "문단", ""])
            elif dice < .27:
                lines.append("이어진 글")
            if depth < 4 and rnd.random() < .45:
                grow(inner, depth + 1)
    grow("", 1)
    while not lines[-1].strip():
        lines.pop()
    return lines


def check_random_moves(rounds: int = 1500) -> None:
    """**마구 만든 개요를 마구 밀고 당긴다** (362 ~ 366) — 사람이 떠올린 사례만으로는 설명 줄 · 맨 바깥 · 여러 줄을 놓쳤다."""
    import random
    rnd = random.Random(362)
    for index in range(rounds):
        lines = random_outline(rnd)
        if list_written(lines) != list_reading(lines):
            raise SystemExit("::error::[무작위] 화면과 읽기가 다르다:\n" + "\n".join(lines))
        first = rnd.randrange(len(lines))
        count = rnd.choice([1, 1, 2, 3])
        for deeper in (True, False):
            check_moved(f"무작위 {index}", lines, first, count, deeper, move_items(lines, first, count, deeper))


def build_outline_cases() -> list[dict]:
    """개요에서 고른 항목을 한 칸 밀거나 당기는 일 (148 · 150 · 362 ~ 366). 심판은 `check_moved`."""
    spec = json.loads(OUTLINE_CASES.read_text(encoding="utf-8"))
    check_random_moves()
    out = []
    for case in spec["cases"]:
        lines, at, count = case["lines"], case["at"], case.get("count", 1)
        deeper = case.get("deeper", True)
        applied = move_items(lines, at, count, deeper)
        check_moved(case["name"], lines, at, count, deeper, applied)
        if (applied is None) != case.get("still", False):
            raise SystemExit(f"::error::[{case['name']}] 움직여야 할지가 사례의 뜻과 다르다: {applied}")
        round_trip = None
        if applied and count == 1:
            # **밀었다 당기면 제자리다** (150, 사용자 — 시스템화가 못 따라왔다). 당긴 뒤 미는 쪽은 뒤 형제를 데려가므로 아니다.
            back = move_items(applied, at, 1, not deeper)
            if deeper:
                if back is None or depths_in(back) != depths_in(lines):
                    raise SystemExit(f"::error::[{case['name']}] 도로 당겼더니 제자리가 아니다:\n{back}")
                round_trip = "\n".join(back)
        out.append({"name": case["name"], "lines": lines, "at": at, "count": count, "deeper": deeper,
                    "subtreeEnd": subtree_end(at, lines), "span": list(list_span(at, lines) or []),
                    "applied": "\n".join(applied) if applied else None,
                    "roundTrip": round_trip})
    return out


# ── 편집기의 차례 모형 (367) — 엔터 · 마커 떼기를 누른 뒤의 글. 무작위 검사만 쓴다 ─────────────
#
# 앱의 `continueList` · `unlistOnBackspace` · `renumberAfterUnlist` 가 Core 를 부르는 차례를 줄 배열 위에 옮긴 것이다.
# Core 의 셈(`adopt` · `release` · `renumber` · `span`)은 쌍둥이를 그대로 부르고, 차례만 여기 있다.


def press_renumber(lines, at, start=None, frm=None, seed=False):
    span = list_span(at, lines, seed)
    if not span:
        return lines
    first, end = span
    if frm is not None and first < frm < end:
        first = frm
    block = "\n".join(lines[first:end])
    for fix in reversed(renumber_block(block, start)):
        units = to_units(block)
        block = from_units(units[:fix["start"]]) + fix["number"] + from_units(units[fix["start"] + fix["length"]:])
    return lines[:first] + block.split("\n") + lines[end:]


def press_next_item(lines, i):
    """`i` 부터 아래로 같은 목록 안의 첫 항목 (앱의 `nextItem`)."""
    blank = i == 0 or not lines[i - 1].strip()
    while i < len(lines):
        if is_list_item(lines[i]):
            return i
        if ends_list(lines[i], blank):
            return None
        blank = not lines[i].strip()
        i += 1
    return None


def press_first_item(lines, i):
    """번호 목록의 첫 항목인가 (앱의 `isFirstItem`)."""
    for j in range(i - 1, -1, -1):
        if not lines[j].strip():
            continue
        if is_list_item(lines[j]):
            if leading_width(lines[j]) <= leading_width(lines[i]):
                return item_flags(lines[:j + 1])[j] is False or not re.match(r"\s*\d", lines[j])
        elif ends_list(lines[j], j == 0 or not lines[j - 1].strip()):
            return True
    return True


def press_return(lines, i):
    """항목 끝에서 엔터 — 새 항목을 끼우고 딸린 줄을 맞춘 뒤 번호를 맞춘다."""
    marker = return_pressed(lines[i])["text"][1:]
    span = list_span(i, lines)
    if span:
        moved = adopt_children(lines[span[0]:span[1]], i - span[0], marker)
        if moved:
            lines = lines[:span[0]] + moved + lines[span[1]:]
    return press_renumber(lines[:i + 1] + [marker + "새"] + lines[i + 1:], i + 1)


def press_unlist(lines, i):
    """글 맨 앞에서 지우기 · 빈 항목에서 엔터 — 마커를 떼거나 한 단계 나온다."""
    line = lines[i]
    shallower = next((l for l in reversed(lines[:i]) if l.strip() and leading_width(l) < leading_width(line)), None)
    if unlist(line, shallower)["text"]:
        span = list_span(i, lines)
        moved = move_items(lines[span[0]:span[1]], i - span[0], 1, False) if span else None
        if moved:
            return lines[:span[0]] + moved + lines[span[1]:]
        out = list(lines)
        out[i] = unlist(line, shallower)["text"] + line[len(marker_prefix(line)):]
        return press_renumber(out, i)
    number = ordered_number(line)
    out, kid = list(lines), None
    span = list_span(i, lines)
    freed = release_children(lines[span[0]:span[1]], i - span[0]) if span else None
    if freed:
        out = lines[:span[0]] + freed + lines[span[1]:]
        kid = next((k for k in range(i + 1, len(out)) if out[k] != lines[k] and is_list_item(out[k])), None)
    else:
        out[i] = line[len(marker_prefix(line)):]
    below = press_next_item(out, i + 1)
    if below is None:
        return press_renumber(out, kid) if kid is not None else out
    start = None
    if number is not None and leading_width(out[below]) <= leading_width(line) and press_first_item(out, below):
        # 뗀 줄에 글이 남아 빈 줄 없이 이어지면 **1 로 시작해야** 목록이다 — 다른 번호는 문단을 못 끊는다.
        start = 1 if all(out[k].strip() for k in range(i, below)) else number
    return press_renumber(out, below, start, below if start is not None else None, start is not None)


def check_random_presses(rounds: int = 500) -> None:
    """**마구 만든 개요에서 엔터 · 지우기를 누른다** (367) — 누른 뒤에도 화면과 읽기가 같아야 한다."""
    import random
    rnd = random.Random(367)
    for index in range(rounds):
        lines = random_outline(rnd)
        rows = [i for i, flag in enumerate(item_flags(lines)) if flag]
        i = rnd.choice(rows)
        made = {"엔터": press_return(lines, i), "지우기": press_unlist(lines, i)}
        if not (i + 1 < len(lines) and lines[i + 1].strip() and not is_list_item(lines[i + 1])):
            emptied = list(lines)
            emptied[i] = marker_prefix(lines[i])
            left = press_unlist(emptied, i)
            if is_list_item(left[i]):
                left[i] += "끝"      # 한 단계만 나온 빈 항목 — 표준은 빈 항목 밑의 빈 줄 뒤 글을 그 항목 밖으로 읽는다. 글을 친 것으로 본다
            made["빈 항목에서 엔터"] = left
        for name, after in made.items():
            if list_written(after) != list_reading(after):
                raise SystemExit(f"::error::[무작위 {index} · {name} · {i}번째 줄] 화면과 읽기가 다르다:\n"
                                 + "\n".join(lines) + "\n→\n" + "\n".join(after))


def build_adopt_cases() -> list[dict]:
    """엔터 · 마커 떼기 뒤에 딸린 줄이 설 칸 (367). 누른 뒤의 글을 파서에 대어 본다."""
    spec = json.loads(ADOPT_CASES.read_text(encoding="utf-8"))
    check_random_presses()
    out = []
    for case in spec["cases"]:
        lines, row, op = case["lines"], case["row"], case["op"]
        if op == "return":
            marker = return_pressed(lines[row])["text"][1:]
            applied = adopt_children(lines, row, marker)
            after = press_return(lines, row)
        else:
            marker = None
            applied = release_children(lines, row)
            after = press_unlist(lines, row)
        if (applied is None) != case.get("still", False):
            raise SystemExit(f"::error::[{case['name']}] 옮겨야 할지가 사례의 뜻과 다르다: {applied}")
        if list_written(after) != list_reading(after):
            raise SystemExit(f"::error::[{case['name']}] 누른 뒤 화면과 읽기가 다르다:\n" + "\n".join(after))
        out.append({"name": case["name"], "op": op, "lines": lines, "row": row, "marker": marker,
                    "applied": "\n".join(applied) if applied else None, "after": "\n".join(after)})
    return out


def build_span_cases() -> list[dict]:
    """목록 한 덩이가 어디서 어디까지인가 (363) — 줄마다. 기댓값은 셈하고, 덩이의 항목들이 파서의 한 목록과 같은지 본다."""
    spec = json.loads(SPAN_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        lines = case["lines"]
        spans = [list_span(i, lines) for i in range(len(lines))]
        for span in {x for x in spans if x}:
            cut = lines[span[0]:span[1]]
            whole = {k - span[0]: v[0] for k, v in list_reading(lines).items() if span[0] <= k < span[1]}
            if whole != {k: v[0] for k, v in list_reading(cut).items()}:
                raise SystemExit(f"::error::[{case['name']}] 덩이만 떼니 단계가 달라진다: {cut}")
        out.append({"name": case["name"], "lines": lines, "spans": [list(x) if x else [] for x in spans]})
    return out


def build_depth_cases() -> list[dict]:
    """편집기가 그려야 할 단계 (141). 사례마다 **파서와 맞춰 본 뒤** 내놓는다."""
    spec = json.loads(DEPTH_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        lines = case["lines"]
        check_depths(case["name"], lines)
        out.append({"name": case["name"], "lines": lines, "depths": depths_in(lines)})
    return out


# ── 엔터 — 빈 항목에서 나오기 (141 뒷이야기) ────────────────────────────────


def marker_prefix(line: str):
    """`- ` · `1. ` · `- [ ] ` 처럼 **편집기가 마커로 먹는** 앞머리. 목록이 아니면 None.

    `LineStyler.contentStart` 와 같은 셈이다 — 체크박스까지 마커로 본다.
    """
    lead = line[: len(line) - len(line.lstrip(" \t"))]
    rest = line[len(lead):]
    m = re.match(r"^([-*+]|\d{1,9}[.)])([ ]+|$)", rest)
    if not m:
        return None
    end = len(lead) + m.end()
    box = re.match(r"^\[[ xX]\]([ ]+|$)", line[end:])
    if m.group(1) in "-*+" and box:
        end += box.end()
    return line[:end]


def return_pressed(line: str, shallower: str | None = None, caret: int | None = None):
    """엔터를 쳤을 때 (앱의 `ListEditing.returnPressed`).

    `caret` — 줄 안 커서 자리(UTF-16). **커서가 줄의 어디에 있는지 본다** (278). 마커가 시작하기 전(줄 맨 앞 ·
    들여쓰기 빈칸)이면 None — 보통 줄바꿈. 마커 안이면 글 바로 앞에 넣는다(`insertAt`). 그 밖은 예전 그대로.

    빈 항목이면 **얕은 위 줄의 칸까지** 나온다. 예전에는 무조건 빈칸 둘을 뺐는데,
    단계의 너비는 부모의 마커에 따라 둘 · 셋 · 넷으로 달라서 어느 단계에도 없는 칸에
    서게 됐다 (사용자 · 빌드 43 — 커서가 엉뚱한 자리에 있다가 글자를 치면 도로 간다).
    """
    prefix = marker_prefix(line)
    if prefix is None:
        return None
    if line[len(prefix):] != "":
        text = "\n" + next_marker(prefix)
        if caret is not None:
            lead = u16len(line[: len(line) - len(line.lstrip(" \t"))])
            if caret <= lead:
                return None
            if caret < u16len(prefix):
                return {"kind": "insertAt", "at": u16len(prefix), "text": text}
        return {"kind": "insert", "text": text}
    return unlist(line, shallower)


def unlist(line: str, shallower: str | None = None):
    """마커를 뗀다 (앱의 `ListEditing.unlist`) — 겹친 항목이면 얕은 위 줄의 칸까지 나오고, 더 나올 데가 없으면 보통 글이 된다.
    빈 항목에서 엔터(141)와 글 맨 앞에서 지우기(280)가 같은 셈을 쓴다."""
    prefix = marker_prefix(line)
    if prefix is None:
        return None
    marker = prefix.lstrip(" \t")
    here = leading_width(line)
    target = leading_width(shallower) if shallower else 0
    replacement = " " * target + marker if here > target else ""
    return {"kind": "replacePrefix", "length": u16len(prefix), "text": replacement}


def backspace_pressed(line: str, caret: int, shallower: str | None = None):
    """**글 맨 앞(마커 바로 뒤)에서 지우기** (280, 앱의 `ListEditing.backspacePressed`) — 글자 대신 마커를 뗀다 (아이폰 메모처럼).
    다른 자리면 None — 보통 지우기. 예전에는 마커 뒤 빈칸만 지워져 `2.나` 가 남았고, 표준은 그 줄을 윗글에 이어지는 글로 읽었다."""
    prefix = marker_prefix(line)
    if prefix is None or caret != u16len(prefix):
        return None
    return unlist(line, shallower)


def next_marker(prefix: str) -> str:
    lead = prefix[: len(prefix) - len(prefix.lstrip(" \t"))]
    rest = prefix[len(lead):]
    digits = rest[: len(rest) - len(rest.lstrip("0123456789"))]
    out = lead + (str(int(digits) + 1) if digits else "")
    return out + rest[len(digits):].replace("[x]", "[ ]").replace("[X]", "[ ]")


def build_backspace_cases() -> list[dict]:
    """글 맨 앞에서 지우기 (280). 엔터 정답표와 같은 꼴 — 나온 결과가 여전히 제대로 된 목록인지 심판 둘에게 묻는다."""
    spec = json.loads(BACKSPACE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        above = case.get("above", [])
        line = case["line"]
        shallower = case.get("shallower")
        action = backspace_pressed(line, case["caret"], shallower)
        if action and action["text"]:
            block = "\n".join(above + [action["text"] + "글"]) + "\n"
            if nesting_count(block) < nesting_count("\n".join(above) + "\n"):
                raise SystemExit(f"::error::[{case['name']}] 마커를 떼고 나니 목록이 무너졌다:\n{block}")
        if action and not action["text"]:
            # 뗀 줄은 **마커가 없어야** 한다 — 글 앞의 빈칸까지 떼므로 줄 맨 앞부터 글이다.
            rest = line[len(marker_prefix(line)):]
            if marker_prefix(rest) is not None:
                raise SystemExit(f"::error::[{case['name']}] 떼고도 마커가 남는다: {rest!r}")
        out.append({"name": case["name"], "above": above, "line": line,
                    "shallower": shallower, "caret": case["caret"], "action": action})
    return out


def build_enter_cases() -> list[dict]:
    spec = json.loads(ENTER_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        above = case.get("above", [])
        line = case["line"]
        shallower = case.get("shallower")
        caret = case.get("caret")
        action = return_pressed(line, shallower, caret)
        # 278 — **엔터를 친 뒤의 줄들에 마커가 겹치거나 쪼개지지 않았나.** 커서 자리에서 실제로 쳐 본다.
        if caret is not None:
            units = to_units(line)
            if action is None:
                after = ["", line] if marker_prefix(line) is not None else None
            elif action["kind"] == "insertAt":
                at = action["at"]
                after = from_units(units[:at] + to_units(action["text"]) + units[at:]).split("\n")
            elif action["kind"] == "insert":
                after = from_units(units[:caret] + to_units(action["text"]) + units[caret:]).split("\n")
            else:
                after = None
            for piece in after or []:
                head = marker_prefix(piece)
                if head is not None and marker_prefix(piece[len(head):]) is not None:
                    raise SystemExit(f"::error::[{case['name']}] 엔터 뒤 마커가 겹쳤다: {piece!r}")
                if head is None and piece.strip():
                    raise SystemExit(f"::error::[{case['name']}] 엔터 뒤 마커가 쪼개졌다: {piece!r}")
        # **나온 결과가 여전히 제대로 된 목록인가** — 심판 둘에게 묻는다.
        if action and action["kind"] == "replacePrefix" and action["text"]:
            block = "\n".join(above + [action["text"] + "글"]) + "\n"
            if nesting_count(block) < nesting_count("\n".join(above) + "\n"):
                raise SystemExit(f"::error::[{case['name']}] 나오고 나니 목록이 무너졌다:\n{block}")
        out.append({"name": case["name"], "above": above, "line": line,
                    "shallower": shallower, "caret": caret, "action": action})
    return out


# ── 타이핑으로 노트 연결하기 (147) ──────────────────────────────────────────

TRIGGERS = [">>", "[["]
MAX_QUERY = 50


def link_query(text: str, caret: int):
    """커서 앞에 방아쇠가 있나 (앱의 `NoteLinking.query`).

    줄 하나 안에서만 보고, 커서에 **가장 가까운** 방아쇠를 고른다.
    `>>` 는 줄 맨 앞에서는 방아쇠가 아니다 — 거기서는 인용이다.
    """
    units = to_units(text)
    caret = max(0, min(caret, len(units)))
    newline = to_units("\n")[0]

    line_start = caret
    while line_start > 0 and units[line_start - 1] != newline:
        line_start -= 1
    first_ink = line_start
    while first_ink < caret and units[first_ink] in (0x20, 0x09):
        first_ink += 1

    best = None
    for trigger in TRIGGERS:
        mark = to_units(trigger)
        at = caret - len(mark)
        while at >= line_start:
            if units[at:at + len(mark)] == mark:
                found = _link_found(trigger, units, at, caret, first_ink)
                if found and (best is None or found["start"] > best["start"]):
                    best = found
                break
            at -= 1
    return best


def _link_found(trigger: str, units, start: int, caret: int, first_ink: int):
    if trigger == ">>" and start == first_ink:
        return None                      # 줄 맨 앞은 인용이다
    begin = start + len(to_units(trigger))
    if begin > caret:
        return None
    text = from_units(units[begin:caret])
    if u16len(text) > MAX_QUERY:
        return None
    if "[" in text or "]" in text:
        return None
    return {"start": start, "length": caret - start, "text": text, "trigger": trigger}


def markdown_link(label: str, path: str) -> str:
    """`[이름](경로)` — 빈칸이 있으면 꺾쇠. 첨부를 넣을 때와 같은 규칙이다.

    대괄호는 **역슬래시로 피한다** (152) — 빈칸으로 바꾸면 사람이 고른 글자가 망가진다.
    """
    path = path.replace("#", "%23")   # 297 — 주소의 # 은 머리말 표시로 읽힌다
    return "[" + escaped_label(label) + "](" + ("<" + path + ">" if " " in path else path) + ")"


def escaped_label(label: str) -> str:
    """링크 이름의 `[` · `]` · `\\` 를 역슬래시로 피한다 (Swift `NoteLinking.escapedLabel`)."""
    safe = ""
    for ch in label:
        if ch in "[]\\":
            safe += "\\"
        safe += ch
    return safe


def link_edit(title: str, path: str, note_folder: str, query: dict) -> dict:
    piece = markdown_link(title, relative_link(note_folder, path))
    return {"start": query["start"], "length": query["length"], "text": piece,
            "selectionStart": query["start"] + u16len(piece), "selectionLength": 0}


def link_edit_at(title: str, path: str, note_folder: str, start: int, length: int,
                 text: str = "") -> dict:
    """방아쇠 없이 커서 자리에 (145 — 메뉴에서 고르는 길).

    글 밖을 가리키면 끝으로 당긴다 — 묵은 커서 값에 넣으려다 앱이 죽으면 안 된다.
    """
    units = u16len(text)
    begin = max(start, 0) if not text else min(max(start, 0), units)
    span = max(length, 0) if not text else min(max(length, 0), units - begin)
    piece = markdown_link(title, relative_link(note_folder, path))
    return {"start": begin, "length": span, "text": piece,
            "selectionStart": begin + u16len(piece), "selectionLength": 0}


def link_edit_wrapping(title: str, path: str, note_folder: str, start: int, length: int,
                       text: str) -> dict:
    """고른 글이 있으면 그것이 링크 이름 (152).

    가장자리 빈칸은 링크 밖에 두고, 줄을 넘어 고른 것은 이름으로 쓰지 않는다
    (그때는 한 글자도 안 지우고 앞에 끼워 넣는다).
    """
    units = to_units(text)
    begin = min(max(start, 0), len(units))
    end = min(max(begin, begin + max(length, 0)), len(units))
    newline = to_units("\n")[0]
    if newline in units[begin:end]:
        return link_edit_at(title, path, note_folder, begin, 0, text)
    blanks = (0x20, 0x09)
    while begin < end and units[begin] in blanks:
        begin += 1
    while end > begin and units[end - 1] in blanks:
        end -= 1
    picked = from_units(units[begin:end])
    return link_edit_at(picked or title, path, note_folder, begin, end - begin, text)


def build_link_trigger_cases() -> list[dict]:
    spec = json.loads(LINK_TRIGGER_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text, caret = case["text"], case["caret"]
        query = link_query(text, caret)
        edit = None
        applied = None
        if query and case.get("pick"):
            pick = case["pick"]
            edit = link_edit(pick["title"], pick["path"], case.get("noteFolder", ""), query)
            applied = apply_edit(text, edit)
            # **넣은 링크가 정말 링크로 읽히나** — 심판 둘에게 묻는다.
            for html in (make_parser().render(applied), cmark_html(applied)):
                if "<a href=" not in html:
                    raise SystemExit(
                        f"::error::[{case['name']}] 넣은 글이 링크로 안 읽힌다:\n{applied}")
        # **방아쇠가 없어도 넣을 수 있어야 한다** (145). 메뉴에서 고르는 길이다 —
        # 넣는 길이 방아쇠를 요구해서 먹통이던 자리다 (빌드 46).
        menu = None
        if case.get("pick"):
            pick = case["pick"]
            menu_edit = link_edit_at(pick["title"], pick["path"],
                                     case.get("noteFolder", ""), caret, 0, text)
            menu = apply_edit(text, menu_edit)
            for html in (make_parser().render(menu), cmark_html(menu)):
                if "<a href=" not in html:
                    raise SystemExit(
                        f"::error::[{case['name']}] 메뉴로 넣은 글이 링크로 안 읽힌다:\n{menu}")
        out.append({"name": case["name"], "text": text, "caret": caret,
                    "noteFolder": case.get("noteFolder", ""), "pick": case.get("pick"),
                    "query": query, "edit": edit, "applied": applied,
                    "menuEdit": link_edit_at(case["pick"]["title"], case["pick"]["path"],
                                             case.get("noteFolder", ""), caret, 0, text)
                                if case.get("pick") else None,
                    "menuApplied": menu})
    return out


# ── 번호 다시 매기기 — 설계서의 규칙을 파이썬으로 다시 (빌드 32 · 104) ─────────


def renumber_block(block: str, start: int | None = None, items: list[bool] | None = None) -> list[dict]:
    """번호 목록을 1 · 2 · 3 으로. 고칠 자리만 돌려준다 (UTF-16 오프셋).

    - 첫 항목의 번호는 그대로 (CommonMark 는 `5.` 로 시작하는 목록을 허용한다)
      — 단 `start` 를 주면 **맨 바깥 첫 항목을 그 번호로** (192: 첫 항목을 지우면 `2.` 가 남았다.
      편집기가 지우기 전의 첫 번호를 적어 두었다가 준다)
    - 겹친 단계는 따로 센다 (앞 빈칸 수가 단계)
    - 빈 줄은 목록을 끊지 않는다
    - 글줄이나 같은 단계의 글머리표가 오면 그 단계부터 아래는 끊긴다
    """
    fixes: list[dict] = []
    nxt: dict[int, int] = {}
    offset = 0
    pending_start = start
    # 279 — **번호의 자릿수가 바뀌면 딸린 줄을 함께 옮긴다.** `9.` 가 `10.` 이 되면 글 칸이 셋에서 넷으로 밀리는데, 그 아래
    # 세 칸 들여쓴 자식은 표준이 더는 자식으로 읽지 않는다 (cmark: `10. 아홉 · ␣␣␣1. 자식 · 11. 열` 은 평평한 10 · 11 · 12).
    # (부모 깊이, 글 칸, 차이) — 글 칸 이상 들여쓴 줄을 차이만큼 옮기고, 부모 깊이 이하의 줄이 오면 끝난다. 겹칠 수 있다.
    shifts: list[tuple[int, int, int]] = []
    lines = block.split("\n")
    if items is None:
        items = item_flags(lines)
    slots = list_slots(lines, items)

    for line, item, slot in zip(lines, items, slots):
        length = len(line.encode("utf-16-le")) // 2
        here = offset
        offset += length + 1

        # 363 — 게으르게 이어진 설명 줄은 번호도 칸도 건드리지 않는다.
        if not line.strip() or slot["lazy"]:
            continue

        indent = line[:len(line) - len(line.lstrip(" \t"))]
        raw = sum(4 if ch == "\t" else 1 for ch in indent)
        depth = raw
        keep = 0
        for parent, column, delta in shifts:
            if depth <= parent:
                break
            keep += 1
            if depth >= column:
                depth += delta
        del shifts[keep:]
        if depth != raw:
            fixes.append({"start": here, "length": len(indent), "number": " " * depth})
        rest = line[len(indent):]

        if rest[:2] in ("- ", "* ", "+ "):
            nxt = {k: v for k, v in nxt.items() if k < depth}
            continue

        digits = ""
        for ch in rest:
            if ch in "0123456789":   # 아스키 숫자만 — 스위프트 쪽과 같게
                digits += ch
            else:
                break
        after = rest[len(digits):]
        if not item or not digits or len(digits) > 9 or after[:2] not in (". ", ") "):
            nxt = {k: v for k, v in nxt.items() if k < depth}
            continue

        nxt = {k: v for k, v in nxt.items() if k <= depth}
        read = int(digits)
        # 겹친 단계의 첫 항목은 1 부터 (134). 맨 바깥만 제 번호를 지킨다.
        first = read
        if depth == 0 and depth not in nxt and pending_start is not None:
            first = pending_start
        if depth == 0:
            pending_start = None       # 맨 바깥 첫 항목에서 한 번만 쓴다
        wanted = nxt.get(depth, 1 if depth > 0 else first)
        if wanted != read:
            fixes.append({
                "start": here + len(indent.encode("utf-16-le")) // 2,
                "length": len(digits),
                "number": str(wanted),
            })
            grow = len(str(wanted)) - len(digits)
            if grow:
                spaces = len(after[1:]) - len(after[1:].lstrip(" "))
                column = depth + len(digits) + 1 + (1 if spaces > 4 else spaces)
                shifts.append((depth, column, grow))
        nxt[depth] = wanted + 1
    return fixes


def ordered_number(line: str):
    """맨 바깥(앞 빈칸 없음) 번호 항목이면 그 번호, 아니면 None (192)."""
    digits = ""
    for ch in line:
        if ch in "0123456789":
            digits += ch
        else:
            break
    after = line[len(digits):]
    if not digits or len(digits) > 9 or after[:2] not in (". ", ") "):
        return None
    return int(digits)


def build_renumber_cases() -> list[dict]:
    spec = json.loads(RENUMBER_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        start = case.get("start")
        fixes = renumber_block(case["text"], start)
        if start is not None:
            # **준 번호로 시작해야 한다** — 고친 글의 맨 바깥 첫 항목을 다시 읽어 본다.
            text = case["text"]
            for fix in reversed(fixes):
                units = to_units(text)
                text = from_units(units[:fix["start"]]) + fix["number"] + from_units(units[fix["start"] + fix["length"]:])
            firsts = [ordered_number(l) for l in text.split("\n") if ordered_number(l) is not None]
            if not firsts or firsts[0] != start:
                raise SystemExit(f"::error::[{case['name']}] {start} 로 시작하지 않는다:\n{text}")
        if case.get("shape"):
            # 279 — **번호를 맞춰도 목록의 모양은 그대로여야 한다.** 자릿수가 바뀌어 자식이 튀어나오면 cmark 가 겹침을 다르게 읽는다.
            # 번호(`start="n"` · 항목 글)를 지운 뼈대만 견준다.
            text = case["text"]
            for fix in reversed(fixes):
                units = to_units(text)
                text = from_units(units[:fix["start"]]) + fix["number"] + from_units(units[fix["start"] + fix["length"]:])
            skeleton = lambda html: re.sub(r"<li>[^<]*", "<li>", re.sub(r' start="\d+"', "", html))
            if skeleton(cmark_html(case["text"])) != skeleton(cmark_html(text)):
                raise SystemExit(f"::error::[{case['name']}] 번호를 맞췄더니 목록 모양이 달라졌다:\n{text}\n{cmark_html(text)}")
        out.append({"name": case["name"], "text": case["text"], "start": start, "fixes": fixes})
    return out


def build_ordered_number_cases() -> list[dict]:
    spec = json.loads(RENUMBER_CASES.read_text(encoding="utf-8"))
    return [{"line": line, "number": ordered_number(line)} for line in spec["numberLines"]]


# ── 상대 링크 — `join` 의 반대 (빌드 34 · 108) ────────────────────────────────


def relative_link(note_folder: str, target: str) -> str:
    """노트 위치에서 목표 파일로 가는 상대 링크. `join` 을 거꾸로 돌린 것이다."""
    base = [p for p in nfc(note_folder).split("/") if p]
    goal = [p for p in nfc(target).split("/") if p]
    if not goal:
        return ""
    shared = 0
    goal_folders = len(goal) - 1     # 마지막 조각은 파일 이름이다
    while shared < len(base) and shared < goal_folders and base[shared] == goal[shared]:
        shared += 1
    return "../" * (len(base) - shared) + "/".join(goal[shared:])


def build_link_cases() -> list[dict]:
    spec = json.loads(LINK_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        link = relative_link(case["folder"], case["target"])
        out.append({
            "name": case["name"],
            "folder": case["folder"],
            "target": case["target"],
            "link": link,
            # **되돌아오나.** `join(folder, link)` 이 목표와 같아야 링크가 산다.
            "resolved": join(case["folder"], link),
        })
    return out


# ── `#태그` — 설계서의 규칙을 파이썬으로 다시 (빌드 34 · T2) ──────────────────

TAG_EXTRA = "_-/"


def is_tag_character(ch: str) -> bool:
    return ch.isalnum() or ch in TAG_EXTRA


def scan_tags(text: str) -> list[dict]:
    """`#태그` 를 다 찾는다. UTF-16 오프셋.

    1. `#` 앞이 줄 첫머리이거나 빈칸이다
    2. 바로 뒤에 태그 글자가 온다
    3. 숫자만인 것은 태그가 아니다
    """
    found = []
    chars = list(text)
    offset = 0
    i = 0
    while i < len(chars):
        width = len(chars[i].encode("utf-16-le")) // 2
        if chars[i] != "#" or not (i == 0 or chars[i - 1].isspace()):
            offset += width
            i += 1
            continue
        end = i + 1
        length = 1
        has_letter = False
        while end < len(chars) and is_tag_character(chars[end]):
            if not chars[end].isdigit():
                has_letter = True
            length += len(chars[end].encode("utf-16-le")) // 2
            end += 1
        if length > 1 and has_letter:
            found.append({"start": offset, "length": length,
                          "text": "".join(chars[i:end])})
            offset += length
            i = end
            continue
        offset += width
        i += 1
    return found


def build_tag_cases() -> list[dict]:
    spec = json.loads(TAG_CASES.read_text(encoding="utf-8"))
    return [{"name": case["name"], "text": case["text"], "tags": scan_tags(case["text"])}
            for case in spec["cases"]]


# ── 옮길 때 링크 고치기 — 설계서의 규칙을 파이썬으로 다시 (빌드 34 · T1) ──────


def read_destination(text: str, start: int):
    """`](` 바로 뒤에서 닫는 `)` 까지. `<…>` 와 겹친 괄호를 다룬다."""
    if start >= len(text):
        return None
    if text[start] == "<":
        i = start + 1
        while i < len(text) and text[i] != ">":
            if text[i] == "\n":
                return None
            i += 1
        if i >= len(text) or i + 1 >= len(text) or text[i + 1] != ")":
            return None
        return text[start:i + 1], i + 1
    depth = 0
    i = start
    while i < len(text):
        ch = text[i]
        if ch == "\n":
            return None
        if ch == "(":
            depth += 1
        elif ch == ")":
            if depth == 0:
                return text[start:i], i
            depth -= 1
        i += 1
    return None


def rebase_one(raw: str, note: str, new_folder: str, moves: dict | None = None) -> str:
    wrapped = len(raw) >= 2 and raw.startswith("<") and raw.endswith(">")
    inner = raw[1:-1] if wrapped else raw
    target, anchor = split_anchor(inner)   # 297
    got = resolve(target, note)
    if got["kind"] != "relative":
        return raw
    link = relative_link(new_folder, (moves or {}).get(got["value"], got["value"])) + anchor
    return "<" + link + ">" if (wrapped or " " in link) else link


def rebase_links(text: str, old_folder: str, new_folder: str, moves: dict | None = None) -> str:
    """291 — `moves` 는 같이 옮긴 파일의 옛 자리 → 새 자리. 그 파일을 가리키던 링크는 새 자리로."""
    if old_folder == new_folder:
        return text
    note = "노트.md" if not old_folder else old_folder + "/노트.md"
    out = []
    cursor = 0
    while True:
        bracket = text.find("](", cursor)
        if bracket < 0:
            break
        out.append(text[cursor:bracket + 2])
        cursor = bracket + 2
        piece = read_destination(text, cursor)
        if piece is None:
            continue
        raw, end = piece
        out.append(rebase_one(raw, note, new_folder, moves))
        out.append(text[end])
        cursor = end + 1
    out.append(text[cursor:])
    return "".join(out)


def repair_pasted(text: str, note_folder: str, files: list[str]) -> dict:
    """붙여넣은 글의 상대 링크를 이 노트 기준으로 (144).

    여기서 안 맞으면서 금고 어딘가에 **딱 하나만** 있는 링크만 고친다.
    여럿이면 손대지 않는다 — 짐작해서 고치면 엉뚱한 파일을 가리킨다.
    """
    if not files or "](" not in text:
        return {"text": text, "fixed": 0}
    note = (note_folder + "/노트.md") if note_folder else "노트.md"
    out, cursor, fixed = "", 0, 0
    while True:
        at = text.find("](", cursor)
        if at < 0:
            break
        out += text[cursor:at + 2]
        cursor = at + 2
        piece = read_destination(text, cursor)
        if piece is None:
            continue
        raw, end = piece
        rewritten = _repair_one(raw, note, note_folder, files)
        out += rewritten if rewritten is not None else raw
        if rewritten is not None:
            fixed += 1
        out += text[end:end + 1]
        cursor = end + 1
    out += text[cursor:]
    return {"text": out, "fixed": fixed}


def _repair_one(raw: str, note: str, note_folder: str, files: list[str]):
    wrapped = raw.startswith("<") and raw.endswith(">") and len(raw) >= 2
    inner = raw[1:-1] if wrapped else raw
    anchor = ""
    target = inner
    hash_at = inner.find("#")
    if hash_at > 0:
        anchor, target = inner[hash_at:], inner[:hash_at]
    if not target:
        return None
    here = resolve(target, note)
    if here["kind"] != "relative":
        return None
    if here["value"] in files:
        return None
    tail = resolve(target, "노트.md")
    if tail["kind"] != "relative":
        return None
    matches = [f for f in files if f == tail["value"] or f.endswith("/" + tail["value"])]
    if len(matches) != 1:
        return None
    link = relative_link(note_folder, matches[0]) + anchor
    if link == inner:
        return None
    return "<" + link + ">" if (wrapped or " " in link) else link


def find_broken_links(markdown: str, note_path: str, files: list[str]) -> list[dict]:
    """이 노트에서 안 열리는 링크 (146).

    **고치지 않는다. 찾아 주기만 한다.** 목록이 비어 있으면 아무것도 안 찾는다 —
    아직 못 읽었을 때 *다 깨졌다* 고 말하는 것이 가장 나쁘다.
    """
    if not files or "](" not in markdown:
        return []
    known = set(files)
    header = front_matter_header_length(markdown)
    out, cursor = [], header
    while True:
        at = markdown.find("](", cursor)
        if at < 0:
            break
        cursor = at + 2
        piece = read_destination(markdown, cursor)
        if piece is None:
            continue
        raw, end = piece
        cursor = end + 1
        resolved = _broken_target(raw, note_path, known)
        if resolved is None:
            continue
        line = markdown.count("\n", 0, at) + 1
        line_start = markdown.rfind("\n", 0, at) + 1
        line_end = markdown.find("\n", at)
        body = markdown[line_start:line_end if line_end >= 0 else len(markdown)].strip()
        kind = "image" if _is_image(markdown, at) else "link"
        out.append({"destination": raw, "resolved": resolved,
                    "line": line, "text": body, "kind": kind})
    return out


def _broken_target(raw: str, note_path: str, known: set):
    wrapped = raw.startswith("<") and raw.endswith(">") and len(raw) >= 2
    inner = raw[1:-1] if wrapped else raw
    target = inner
    hash_at = inner.find("#")
    if hash_at > 0:
        target = inner[:hash_at]
    if not target:
        return None
    got = resolve(target, note_path)
    if got["kind"] == "relative":
        return None if got["value"] in known else got["value"]
    if got["kind"] == "outside":
        return got["value"]
    return None


def _is_image(text: str, bracket: int) -> bool:
    depth = 0
    i = bracket
    while i > 0:
        i -= 1
        ch = text[i]
        if ch == "\n":
            return False
        if ch == "]":
            depth += 1
        if ch == "[":
            if depth == 0:
                return i > 0 and text[i - 1] == "!"
            depth -= 1
    return False


def front_matter_header_length(text: str) -> int:
    header, _ = split_front_matter(text)
    return 0 if header is None else len(text) - len(split_front_matter(text)[1])


def _wrap_range(case: dict, text: str) -> tuple[int, int]:
    """고를 자리를 **글자로 찾는다** — 손으로 세지 않는다 (152 를 만들며 두 번 틀렸다)."""
    if "caretAfter" in case:
        head = case["caretAfter"]
        if head not in text:
            raise SystemExit(f"::error::[{case['name']}] caretAfter 가 글에 없다: {head!r}")
        return u16len(text[:text.index(head) + len(head)]), 0
    needle = case["select"]
    at, seen = -1, 0
    for _ in range(case.get("occurrence", 1)):
        at = text.find(needle, at + 1)
        if at < 0:
            raise SystemExit(f"::error::[{case['name']}] select 가 글에 없다: {needle!r}")
        seen += 1
    return u16len(text[:at]), u16len(needle)


def build_wrap_cases() -> list[dict]:
    """고른 글을 링크로 감싸기 (152)."""
    spec = json.loads(WRAP_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = case["text"]
        start, length = _wrap_range(case, text)
        edit = link_edit_wrapping(case["pick"]["title"], case["pick"]["path"],
                                  case.get("noteFolder", ""), start, length, text)
        applied = apply_edit(text, edit)
        for html in (make_parser().render(applied), cmark_html(applied)):
            if "<a href=" not in html:
                raise SystemExit(f"::error::[{case['name']}] 링크로 안 읽힌다:\n{applied}")
        # **고른 글이 사라지면 안 된다** — 152 가 고치려는 바로 그 일이다.
        picked = from_units(to_units(text)[start:start + length]).strip()
        escaped = "".join(("\\" + ch if ch in "[]\\" else ch) for ch in picked)
        if picked and "\n" not in picked and picked not in applied and escaped not in applied:
            raise SystemExit(f"::error::[{case['name']}] 고른 글이 사라졌다: {picked!r}\n{applied}")
        out.append({"name": case["name"], "text": text, "start": start,
                    "length": length, "noteFolder": case.get("noteFolder", ""),
                    "pick": case["pick"], "edit": edit, "applied": applied})
    return out


# ── 매달린 들여쓰기 — 접힌 줄이 설 자리 (155) ────────────────────────────────
#
# **스위프트의 `LineStyler.blockPrefix` 를 파이썬으로 다시 적는다.** 화면이 재는 것은
# `줄 맨 앞 ~ contentStart` 의 폭이다. 폭은 UIKit 이라 여기서 못 재지만, **어디까지
# 재는지**는 여기서 못 박을 수 있다 — 그 자리가 틀려서 155 가 났다.


def content_start(line: str):
    """목록 줄이면 글이 시작하는 UTF-16 자리, 목록이 아니면 None."""
    cursor = 0
    leading = 0
    while cursor < len(line) and line[cursor] in " \t":
        leading += 4 if line[cursor] == "\t" else 1
        cursor += 1
    if cursor >= len(line):
        return None

    after = None
    if line[cursor].isdigit() and line[cursor].isascii():
        digits = cursor
        while digits < len(line) and line[digits].isdigit() and line[digits].isascii() \
                and digits - cursor < 9:
            digits += 1
        if digits < len(line) and line[digits] in ".)" \
                and digits + 1 < len(line) and line[digits + 1] == " ":
            after = digits + 1
    if after is None and line[cursor] in "-*+" \
            and cursor + 1 < len(line) and line[cursor + 1] == " ":
        after = cursor + 1
    if after is None:
        return None
    # 수평선(`---`)은 목록이 아니다.
    trimmed = line.strip()
    if trimmed and trimmed[0] in "-*_" \
            and all(c == trimmed[0] or c == " " for c in trimmed) \
            and sum(1 for c in trimmed if c == trimmed[0]) >= 3:
        return None

    while after < len(line) and line[after] == " ":
        after += 1
    # `[ ]` · `[x]` 는 마커로 먹는다 — 화면에 그리려고 여기까지가 앞머리다.
    if after + 2 < len(line) and line[after] == "[" and line[after + 1] in " xX" \
            and line[after + 2] == "]":
        after += 3
        while after < len(line) and line[after] == " ":
            after += 1
    return u16len(line[:after])


def expanding_tabs(text: str) -> str:
    """탭은 탭 자리로 그려져 글자처럼 못 잰다 — 빈칸 넷으로 펴서 잰다."""
    return text.replace("\t", "    ") if "\t" in text else text


def build_hanging_cases() -> list[dict]:
    spec = json.loads(HANGING_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        line = case["text"]
        start = content_start(line)
        if start is None:
            raise SystemExit(f"::error::[{case['name']}] 목록 줄이 아니다: {line!r}")
        # **심판 하나 더.** 앞 빈칸이 있으면 반드시 재는 자리에 들어가야 한다 —
        # 155 는 바로 이것을 빠뜨려서 났다.
        leading = len(line) - len(line.lstrip(" \t"))
        if leading and start <= u16len(line[:leading]):
            raise SystemExit(f"::error::[{case['name']}] 앞 빈칸이 빠졌다: {line!r}")
        # 잰 앞머리는 **글자 하나도 남기지 않고** 글 앞까지다.
        prefix = line[:start]
        if line[start:start + 1] == " ":
            raise SystemExit(f"::error::[{case['name']}] 앞머리 뒤에 빈칸이 남았다: {line!r}")
        out.append({"name": case["name"], "text": line,
                    "contentStart": start, "measured": expanding_tabs(prefix)})
    return out


# ── 폴더의 노트 개수 — 목록과 숫자가 같은 거름망을 쓴다 (153) ─────────────────
#
# 세는 길이 둘이라 갈라졌다. 목록은 숨김과 폴더를 걸렀는데 숫자는 확장자만 봤다.
# 여기서 **하나의 규칙**을 파이썬으로 다시 적어 스위프트와 맞춘다.

NOTE_EXTENSIONS = ("md", "markdown", "txt")


def counts_as_note(name: str, is_directory: bool) -> bool:
    if is_directory:
        return False
    name = nfc(name)
    if name.startswith("."):
        return False
    base = name.rsplit("/", 1)[-1]
    if "." not in base[1:]:
        return False
    return base.rsplit(".", 1)[-1].lower() in NOTE_EXTENSIONS


def build_count_cases() -> list[dict]:
    spec = json.loads(COUNT_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        entry = case["entry"]
        # 한글 파일명은 iCloud · 옵시디언 사이에서 NFD 로 오간다 — 세는 값이 달라지면 안 된다.
        if case.get("nfd"):
            entry = unicodedata.normalize("NFD", entry)
        counts = counts_as_note(entry, case["isDirectory"])
        # **숨김과 폴더는 무슨 일이 있어도 세지 않는다.** 이것이 153 의 뿌리다.
        if counts and (case["isDirectory"] or nfc(entry).startswith(".")):
            raise SystemExit(f"::error::[{case['name']}] 숨김이나 폴더를 셌다: {entry!r}")
        out.append({"name": case["name"], "entry": entry,
                    "isDirectory": case["isDirectory"], "countsAsNote": counts})
    # 사례가 한쪽으로만 쏠리면 심판이 아니다.
    yes = sum(1 for c in out if c["countsAsNote"])
    if yes == 0 or yes == len(out):
        raise SystemExit("::error::세는 사례와 안 세는 사례가 둘 다 있어야 한다")
    return out


# ── 붙여넣을 때 바꿔 주기 (157 · 158 · 159) ──────────────────────────────────
#
# **스위프트와 따로 적는다.** 같은 규칙을 두 번 적어 서로를 잡게 하는 것이 이 심판의
# 전부다. 표는 만든 뒤 **두 파서에 먹여** 정말 표로 읽히는지까지 본다.

BULLETS = "-*+"


def leading_marker(line: str):
    """줄 앞머리의 목록 마커 — 앞칸까지 통째로. (marker, kind) 또는 None."""
    cursor = 0
    while cursor < len(line) and line[cursor] in " \t":
        cursor += 1
    if cursor >= len(line):
        return None
    trimmed = line.strip()
    if trimmed and trimmed[0] in "-*_" and len(trimmed) >= 3 \
            and all(c == trimmed[0] or c == " " for c in trimmed):
        return None                       # 수평선은 목록이 아니다

    after, kind = None, "bullet"
    if line[cursor].isdigit() and line[cursor].isascii():
        digits = cursor
        while digits < len(line) and line[digits].isdigit() and line[digits].isascii() \
                and digits - cursor < 9:
            digits += 1
        if digits < len(line) and line[digits] in ".)" \
                and digits + 1 < len(line) and line[digits + 1] == " ":
            after, kind = digits + 1, "ordered"
    if after is None and line[cursor] in BULLETS \
            and cursor + 1 < len(line) and line[cursor + 1] == " ":
        after, kind = cursor + 1, "bullet"
    if after is None:
        return None
    while after < len(line) and line[after] == " ":
        after += 1
    return line[:after], kind


def only_marker(line: str):
    found = leading_marker(line)
    if found is None or len(found[0]) != len(line):
        return None
    return line[:len(line) - len(line.lstrip(" \t"))], found[1]


def paste_numbering(pasted: str, line_before: str):
    here = only_marker(line_before)
    if here is None:
        return None
    leading, kind = here
    lines = pasted.split("\n")
    there = leading_marker(lines[0])
    if there is None or there[1] != kind:
        return None
    lines[0] = lines[0][len(there[0]):]
    if leading:
        for i in range(1, len(lines)):
            if lines[i]:
                lines[i] = leading + lines[i]
    text = "\n".join(lines)
    return None if text == pasted else {"text": text, "removed": there[0]}


def is_web_address(text: str) -> bool:
    if not text or " " in text or "\n" in text:
        return False
    lower = text.lower()
    if not (lower.startswith("http://") or lower.startswith("https://")):
        return False
    return len(text) > (8 if lower.startswith("https://") else 7)


def paste_web_link(url: str, name: str | None = None, selection: str = ""):
    address = url.strip()
    if not is_web_address(address):
        return None
    picked = selection.strip()
    title = picked if picked else (name or "").strip()
    if not title or "\n" in title:
        return "<" + address + ">"
    return markdown_link(title, address)


# ── 159 · HTML 표 ──


def html_unescape(text: str) -> str:
    if "&" not in text:
        return text
    for old, new in (("&lt;", "<"), ("&gt;", ">"), ("&quot;", '"'),
                     ("&#39;", "'"), ("&nbsp;", " "), ("&amp;", "&")):
        text = text.replace(old, new)
    return text


def html_cell_text(html: str) -> str:
    units, out, at = list(html), "", 0
    while at < len(units):
        if units[at] != "<":
            out += units[at]
            at += 1
            continue
        close = _index_of(">", units, at)
        if close is None:
            break
        name = _tag_name(units, at + 1, close)
        out += {"b": "**", "strong": "**", "/b": "**", "/strong": "**",
                "i": "*", "em": "*", "/i": "*", "/em": "*",
                "br": "\n", "br/": "\n", "code": "`", "/code": "`"}.get(name, "")
        at = close + 1
    return html_unescape(out).strip()


def escape_table_cell(text: str) -> str:
    return text.replace("|", "\\|").replace("\r\n", "\n").replace("\n", "<br>")


def _tag_name(units: list[str], start: int, end: int) -> str:
    """`<` 다음부터 `>` 앞까지에서 태그 이름만 (소문자로)."""
    name = ""
    at = start
    while at < end and units[at] not in " \n\t":
        name += units[at]
        at += 1
    return name.lower()


def _index_of(character: str, units: list[str], start: int):
    at = max(start, 0)
    while at < len(units):
        if units[at] == character:
            return at
        at += 1
    return None


def _tag_start(name: str, units: list[str], start: int):
    """이름이 정확히 맞는 여는 태그의 자리. <table> 을 <ta 로 안 잡는다."""
    at = max(start, 0)
    while True:
        open_at = _index_of("<", units, at)
        if open_at is None:
            return None
        close = _index_of(">", units, open_at)
        if close is not None and _tag_name(units, open_at + 1, close) == name.lower():
            return open_at
        at = open_at + 1


def _closing_tag(name: str, units: list[str], start: int):
    """짝이 맞는 </이름> 의 자리. 같은 이름이 겹쳐 들어가도 짝을 센다."""
    wanted, depth, at = name.lower(), 0, start
    while True:
        open_at = _index_of("<", units, at)
        if open_at is None:
            return None
        close = _index_of(">", units, open_at)
        if close is None:
            return None
        found = _tag_name(units, open_at + 1, close)
        if found == wanted:
            depth += 1
        elif found == "/" + wanted:
            if depth == 0:
                return open_at
            depth -= 1
        at = close + 1


def html_element(name: str, html: str):
    """(안쪽, 닫는 태그 뒤) 또는 None. **글자 배열과 숫자 자리로만 훑는다** —
    소문자 사본의 인덱스를 원본에 쓰면 길이가 달라지는 글자에서 어긋난다."""
    units = list(html)
    open_at = _tag_start(name, units, 0)
    if open_at is None:
        return None
    open_end = _index_of(">", units, open_at)
    if open_end is None:
        return None
    body_start = open_end + 1
    close = _closing_tag(name, units, body_start)
    if close is None:
        return None
    close_end = _index_of(">", units, close)
    if close_end is None:
        return None
    return "".join(units[body_start:close]), "".join(units[close_end + 1:])


def html_next_cell(html: str):
    units = list(html)
    data = _tag_start("td", units, 0)
    head = _tag_start("th", units, 0)
    if data is None and head is None:
        return None
    use_head = data is None or (head is not None and head < data)
    found = html_element("th" if use_head else "td", html)
    if found is None:
        return None
    return found[0], found[1], use_head


def html_table_markdown(html: str):
    table = html_element("table", html)
    if table is None:
        return None
    rows, rest = [], table[0]
    while True:
        row = html_element("tr", rest)
        if row is None:
            break
        inner, rest = row[0], row[1]
        cells, headers = [], 0
        while True:
            cell = html_next_cell(inner)
            if cell is None:
                break
            cells.append(escape_table_cell(html_cell_text(cell[0])))
            headers += 1 if cell[2] else 0
            inner = cell[1]
        if cells:
            rows.append({"cells": cells, "isHeader": headers == len(cells)})
    if not rows:
        return None
    width = max(len(r["cells"]) for r in rows)
    if width == 0:
        return None

    head, body = rows[0], rows[1:]
    if not head["isHeader"]:
        body.insert(0, head)
        head = {"cells": [""] * width, "isHeader": True}

    def line(cells):
        padded = cells + [""] * (width - len(cells))
        return "| " + " | ".join(c if c else " " for c in padded) + " |"

    out = [line(head["cells"]), "|" + " --- |" * width]
    out += [line(r["cells"]) for r in body]
    return "\n".join(out)


def html_cells_of(markdown_table: str) -> list[str]:
    """만든 표에서 **칸의 알맹이**만 꺼낸다 — 살아남았는지 견주려고."""
    out = []
    for line in markdown_table.split("\n")[2:]:          # 머리줄과 구분줄은 건너뛴다
        body = line.strip().strip("|")
        # 피해 둔 세로줄은 되돌리고, `<br>` 과 강조 기호는 떼고 본다.
        for cell in re.split(r"(?<!\\)\|", body):
            text = cell.replace("\\|", "|").replace("<br>", "")
            text = text.replace("**", "").replace("*", "").replace("`", "").strip()
            out.append(text)
    return out


def build_paste_convert_cases() -> dict:
    spec = json.loads(PASTE_CONVERT_CASES.read_text(encoding="utf-8"))

    numbering = []
    for case in spec["numbering"]:
        got = paste_numbering(case["pasted"], case["line"])
        # **글자가 사라지면 안 된다** — 마커를 뗀 것 말고는 그대로여야 한다.
        if got is not None:
            shrunk = case["pasted"].replace(got["removed"], "", 1)
            bare = got["text"].replace(" ", "").replace("\t", "")
            if bare != shrunk.replace(" ", "").replace("\t", ""):
                raise SystemExit(f"::error::[{case['name']}] 마커 말고 다른 글자가 달라졌다:\n{got['text']}")
        numbering.append({"name": case["name"], "line": case["line"],
                          "pasted": case["pasted"], "result": got})

    links = []
    for case in spec["webLink"]:
        got = paste_web_link(case["url"], case.get("pageName"), case.get("selection", ""))
        if got is not None:
            html = make_parser().render(got)
            if "<a href=" not in html:
                raise SystemExit(f"::error::[{case['name']}] 링크로 안 읽힌다: {got}")
        links.append({"name": case["name"], "url": case["url"],
                      "pageName": case.get("pageName"),
                      "selection": case.get("selection", ""), "result": got})

    tables = []
    for case in spec["htmlTable"]:
        got = html_table_markdown(case["html"])
        if got is not None:
            # **두 파서 모두 표로 읽어야 한다.** 하나만 읽으면 화면과 파일이 갈린다.
            for rendered in (make_parser().render(got), cmark_html(got)):
                if "<table>" not in rendered:
                    raise SystemExit(f"::error::[{case['name']}] 표로 안 읽힌다:\n{got}")
                # **표가 생겼는지가 아니라 칸의 글자가 살아남았는지를 본다.**
                # 세로줄을 안 피하면 표는 그대로 서고 **칸만 쪼개진다** — 생겼는지만
                # 보면 그것을 놓친다.
                plain = html_unescape(re.sub(r"<[^>]*>", "", rendered))
                for cell in html_cells_of(got):
                    if cell and cell not in plain:
                        raise SystemExit(
                            f"::error::[{case['name']}] 칸의 글자가 사라졌다: {cell!r}\n{got}")
        tables.append({"name": case["name"], "html": case["html"], "result": got})

    return {"numbering": numbering, "webLink": links, "htmlTable": tables}


# ── 붙여넣은 HTML 전체를 마크다운으로 (206 · 207) ──────────────────────────────
#
# 셈은 `html_markdown.py` (Swift `HTMLMarkdown` 의 쌍둥이). 여기서는 그 답을 **따로** 심판한다:
# 1. 표준 HTML 파서(파이썬 내장)로 원문의 글자를 뽑고, 바꾼 마크다운을 cmark-gfm 으로 그려 글자를 뽑아
#    **글자 · 숫자가 차례까지 똑같은지** 본다 — 하나라도 빠지면 그것이 206 의 사고다.
# 2. 사례가 적어 둔 구조 수(제목 · 표 칸 · 목록 항목 · 굵게 …)가 그려진 HTML 과 맞는지 본다.
# 3. 159 의 표 사례는 새 변환에서도 **같은 표**가 나와야 한다.

def _source_letters(html: str) -> list:
    from html.parser import HTMLParser
    import html_markdown as hm

    class Text(HTMLParser):
        def __init__(self):
            super().__init__(convert_charrefs=True)
            self.parts, self.skip = [], 0
        def handle_starttag(self, tag, attrs):
            # 첨부 요소(243 — img · object · embed · video · audio)는 자리 하나 · 안의 대체 글은 글이 아니다.
            if tag in hm.MEDIA and not self.skip:
                self.parts.append(hm.OBJECT)
            if (tag in hm.SKIP or tag in hm.MEDIA) and tag not in hm.VOID:
                self.skip += 1
        def handle_endtag(self, tag):
            if (tag in hm.SKIP or tag in hm.MEDIA) and tag not in hm.VOID and self.skip:
                self.skip -= 1
        def handle_data(self, data):
            if not self.skip:
                self.parts.append(data)

    parser = Text()
    parser.feed(html)
    parser.close()
    return hm.letters("".join(parser.parts))


def build_html_markdown_cases() -> dict:
    sys.path.insert(0, str(ROOT / "Tools" / "golden"))
    import html_markdown as hm
    spec = json.loads(HTML_MARKDOWN_CASES.read_text(encoding="utf-8"))

    converted = []
    for case in spec["convert"]:
        got = hm.convert(case["html"])
        slots = hm.image_slots(case["html"])
        name = case["name"]
        if got is None:
            if _source_letters(case["html"]):
                raise SystemExit(f"::error::[{name}] 글이 있는데 아무것도 안 냈다")
        else:
            if got.count(hm.OBJECT) != len(slots):
                raise SystemExit(f"::error::[{name}] 사진 자리 {got.count(hm.OBJECT)} · 사진 {len(slots)}")
            if "images" in case and len(slots) != case["images"]:
                raise SystemExit(f"::error::[{name}] 사진 수가 뜻과 다르다: {len(slots)}")
            rendered = cmark_html(got)
            seen = hm.letters(html_unescape(re.sub(r"<[^>]*>", "", rendered)))
            source = _source_letters(case["html"])
            if seen != source:
                raise SystemExit(f"::error::[{name}] 글자가 달라졌다\n원문: {''.join(source)}\n결과: {''.join(seen)}\n{got}")
            for tag, want in case.get("expect", {}).items():
                found = len(re.findall(r"<" + tag + r"[\s>]", rendered))
                if found != want:
                    raise SystemExit(f"::error::[{name}] <{tag}> {found}개 — 뜻은 {want}개\n{got}\n{rendered}")
            if "plain" in case and not hm.keeps_letters(case["plain"], got):
                raise SystemExit(f"::error::[{name}] 평문의 글자를 다 담지 못했다 — 앱은 평문으로 붙인다")
        converted.append({"name": name, "html": case["html"], "markdown": got,
                          "images": slots, "plain": case.get("plain"),
                          "keeps": hm.keeps_letters(case["plain"], got or "") if "plain" in case else None})

    # 159 의 표 사례 — 새 변환도 같은 표를 낸다.
    paste = json.loads(PASTE_CONVERT_CASES.read_text(encoding="utf-8"))
    for case in paste["htmlTable"]:
        old = html_table_markdown(case["html"])
        if old is None:
            continue
        new = hm.convert(case["html"]) or ""
        # 159 는 머리줄이 없으면 빈 머리줄을 세웠다 — 이제 첫 줄이 머리줄이다 (2026-10-03 사용자). 예전 표를 그렇게 옮겨 견준다.
        lines = old.split("\n")
        if lines and not lines[0].replace("|", "").strip() and len(lines) >= 3:
            old = "\n".join([lines[2], lines[1]] + lines[3:])
        if old not in new:
            raise SystemExit(f"::error::[159 {case['name']}] 표가 달라졌다\n예전:\n{old}\n새:\n{new}")
        converted.append({"name": "159 · " + case["name"], "html": case["html"], "markdown": new,
                          "images": hm.image_slots(case["html"]), "plain": None, "keeps": None})

    fills = []
    for case in spec["fill"]:
        fills.append({**case, "result": hm.fill_images(case["markdown"], case["links"])})

    keeps = []
    for case in spec["keeps"]:
        got = hm.keeps_letters(case["plain"], case["converted"])
        if got != case["want"]:
            raise SystemExit(f"::error::[{case['name']}] 안전장치: 뜻 {case['want']} · 셈 {got}")
        keeps.append({"name": case["name"], "plain": case["plain"], "converted": case["converted"], "result": got})

    promotes = []
    for case in spec["promote"]:
        got = hm.promote_empty_headers(case["markdown"])
        if hm.letters(got) != hm.letters(case["markdown"]) and sorted(hm.letters(got)) != sorted(hm.letters(case["markdown"])):
            raise SystemExit(f"::error::[{case['name']}] 머리줄 올리기가 글자를 바꿨다")
        rendered = cmark_html(got)
        if "|" in case["markdown"].split("\n")[0] and "<table>" in cmark_html(case["markdown"]) and "<table>" not in rendered:
            raise SystemExit(f"::error::[{case['name']}] 머리줄을 올렸더니 표가 깨졌다\n{got}")
        promotes.append({**case, "result": got})

    # 211 — 읽기 화면에서 체크상자 누르기. 뒤집은 글을 그려 **켜진 체크상자 수가 하나만** 바뀌는지 본다.
    #
    # **심판은 markdown-it 의 체크상자 확장이다** (빌드 78 · 4번 사용자 화면). cmark-gfm 은 **인용(`>`) 안의 체크상자**를
    # 글자 `[ ]` 로 남긴다 — GFM 규격은 인용 안의 목록 항목을 막지 않는다(렌더러의 한계). 앱은 그 자리를 체크상자로 고쳐 그린다
    # (`MarkdownHTML.linkTasks`). **인용이 없는 글은 cmark-gfm 이 심판이다** — 앱이 그리는 것과 같은 계열이고, markdown-it 의
    # 확장은 `]` 뒤의 탭을 안 받는 등 cmark-gfm 과 작은 데서 다르다. 인용이 든 글만 markdown-it 에 묻는다.
    task_md = MarkdownIt("commonmark").use(tasklists_plugin)

    def boxes(markdown: str) -> tuple:
        body = re.sub(r"^---\n.*?\n---\n", "", markdown, flags=re.S)
        if ">" not in body:
            plain = cmark_html(body)
            return plain.count("checkbox"), plain.count('checked=""')
        html = task_md.render(body)
        return html.count('type="checkbox"'), html.count('checked="checked"')

    tasks = []
    for case in spec["tasks"]:
        got = hm.task_toggled(case["markdown"], case["line"])
        if got is not None:
            total_before, on_before = boxes(case["markdown"])
            total_after, on_after = boxes(got)
            if abs(on_after - on_before) != 1 or total_after != total_before:
                raise SystemExit(f"::error::[{case['name']}] 체크상자를 하나만 뒤집지 못했다\n{got}")
        tasks.append({**case, "result": got})
    task_lines = []
    for case in spec["taskLines"]:
        lines = hm.task_lines(case["markdown"])
        if len(lines) != boxes(case["markdown"])[0]:
            raise SystemExit(f"::error::[{case['name']}] 체크상자 줄 {lines} · 심판의 체크상자 {boxes(case['markdown'])[0]}")
        task_lines.append({**case, "lines": lines})

    # 237 — 읽기 화면 코드 상자의 *복사* 가 넣을 글. **심판은 markdown-it 의 토큰이다** — 앱은 화면에 그린 HTML 에서
    # 되돌려 얻는다(`MarkdownHTML.decorateCodeBlocks`). 길이 다른 둘이 같은 글을 내면 복사가 맞다. 언어는 울타리 뒤 첫 낱말.
    code_md = MarkdownIt("commonmark")
    code_blocks = []
    for case in spec["codeBlocks"]:
        body = re.sub(r"^---\n.*?\n---\n", "", case["markdown"], flags=re.S)
        blocks = []
        for token in code_md.parse(body):
            if token.type not in ("fence", "code_block"):
                continue
            text = token.content[:-1] if token.content.endswith("\n") else token.content
            info = token.info.strip() if token.type == "fence" else ""
            blocks.append({"language": info.split()[0] if info else "", "text": text})
        code_blocks.append({**case, "blocks": blocks})

    return {"convert": converted, "fill": fills, "keeps": keeps, "promote": promotes,
            "tasks": tasks, "taskLines": task_lines, "codeBlocks": code_blocks}


def build_broken_cases() -> list[dict]:
    spec = json.loads(BROKEN_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        broken = find_broken_links(case["text"], case["notePath"], case["files"])
        # **멀쩡하다고 한 링크는 정말 열리나** — 찾은 것 말고 나머지를 다시 푼다.
        # 원문 글자가 아니라 **풀린 경로**로 맞춘다 (파서는 퍼센트 인코딩을 남긴다).
        flagged = {b["resolved"] for b in broken}
        for link in extract_links(case["text"]):
            got = resolve(link["destination"], case["notePath"])
            if got["kind"] != "relative" or got["value"] in flagged:
                continue
            if got["value"] not in case["files"] and case["files"]:
                raise SystemExit(
                    f"::error::[{case['name']}] 안 열리는데 멀쩡하다고 했다: {got['value']}")
        out.append({"name": case["name"], "text": case["text"],
                    "notePath": case["notePath"], "files": case["files"], "broken": broken})
    return out


def build_paste_cases() -> list[dict]:
    spec = json.loads(PASTE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        repair = repair_pasted(case["text"], case.get("noteFolder", ""), case["files"])
        # **고친 글이 여전히 링크로 읽히나** — 심판 둘에게 묻는다.
        if repair["fixed"]:
            for html in (make_parser().render(repair["text"]), cmark_html(repair["text"])):
                if "<a href=" not in html and "<img" not in html:
                    raise SystemExit(
                        f"::error::[{case['name']}] 고친 글이 링크로 안 읽힌다:\n{repair['text']}")
        out.append({"name": case["name"], "text": case["text"],
                    "noteFolder": case.get("noteFolder", ""), "files": case["files"],
                    "repaired": repair["text"], "fixed": repair["fixed"]})
    return out


def build_rebase_cases() -> list[dict]:
    spec = json.loads(REBASE_CASES.read_text(encoding="utf-8"))
    return [{"name": case["name"], "text": case["text"], "from": case["from"], "to": case["to"],
             "rebased": rebase_links(case["text"], case["from"], case["to"])}
            for case in spec["cases"]]


# ── 고정된 노트 — 설계서의 규칙을 파이썬으로 다시 (빌드 35 · T10) ────────────


def pins_tidy(paths: list[str]) -> list[str]:
    seen = set()
    out = []
    for path in paths:
        clean = nfc(path.strip())
        if not clean or clean in seen:
            continue
        seen.add(clean)
        out.append(clean)
    return out


def pins_following(paths: list[str], old: str, new: str) -> list[str]:
    old_n, new_n = nfc(old), nfc(new)
    if not old_n or old_n == new_n:
        return pins_tidy(paths)
    moved = []
    for path in paths:
        if path == old_n:
            moved.append(new_n)
        elif path.startswith(old_n + "/"):
            moved.append(new_n + path[len(old_n):])
        else:
            moved.append(path)
    return pins_tidy(moved)


def pins_removing(paths: list[str], gone: str) -> list[str]:
    target = nfc(gone)
    if not target:
        return pins_tidy(paths)
    return pins_tidy([p for p in paths if p != target and not p.startswith(target + "/")])


def build_pin_cases() -> list[dict]:
    spec = json.loads(PIN_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        entry = {"name": case["name"], "pins": case["pins"]}
        if "merge" in case:
            entry["merge"] = case["merge"]
            entry["merged"] = pins_tidy(case["pins"] + case["merge"])
        if "from" in case:
            entry["from"] = case["from"]
            entry["to"] = case["to"]
            entry["followed"] = pins_following(case["pins"], case["from"], case["to"])
        if "gone" in case:
            entry["gone"] = case["gone"]
            entry["removed"] = pins_removing(case["pins"], case["gone"])
        entry["tidied"] = pins_tidy(case["pins"])
        out.append(entry)
    return out


# ── 만들기 ───────────────────────────────────────────────────────────────────

def resolved_entry(link: dict, note_path: str) -> dict:
    target = resolve(link["destination"], note_path)
    return {
        "linkKind": link["kind"],       # image | link
        "target": target["kind"],       # empty | external | absolute | outside | relative
        "value": target["value"],
    }


def build() -> dict:
    spec = json.loads(CASES.read_text(encoding="utf-8"))
    out_cases = []

    for case in spec["cases"]:
        path = FIXTURES / case["file"]
        text = path.read_text(encoding="utf-8")
        note_path = nfc(case["notePath"])
        existing = {nfc(p) for p in case.get("existing", [])}
        follow = case.get("followLinkedNotes", True)

        links = extract_links(text)
        _, body = split_front_matter(text)

        out_cases.append({
            "name": case.get("name", case["file"]),
            "file": case["file"],
            "notePath": note_path,
            "existing": sorted(existing),
            "followLinkedNotes": follow,
            "source": text,
            "body": body,
            "frontMatter": parse_front_matter(text),
            "title": note_title(text, path.name),
            "links": links,
            "resolved": [resolved_entry(link, note_path) for link in links],
            "sharePlan": share_plan(note_path, text, existing, follow),
            "html": html_facts(note_path, text, existing),
        })

    return {
        "_generator": "Tools/golden/generate.py (markdown-it-py + PyYAML)",
        "_warning": "손으로 고치지 마세요. generate.py 를 다시 돌리세요.",
        "cases": out_cases,
        "styleCases": build_style_cases(),
        "indentCases": build_indent_cases(),
        "depthCases": build_depth_cases(),
        "outlineCases": build_outline_cases(),
        "spanCases": build_span_cases(),
        "adoptCases": build_adopt_cases(),
        "enterCases": build_enter_cases(),
        "backspaceCases": build_backspace_cases(),
        "lineBreakCases": build_linebreak_cases(),
        "notesExportCases": build_notes_export_cases(),
        "moveAttachmentCases": build_move_attachment_cases(),
        "trashGroupCases": build_trash_group_cases(),
        "imageFitCases": build_image_fit_cases(),
        "noteStatsCases": build_note_stats_cases(),
        "noteMapCases": build_note_map_cases(),
        "linkTriggerCases": build_link_trigger_cases(),
        "pasteCases": build_paste_cases(),
        "brokenCases": build_broken_cases(),
        "wrapCases": build_wrap_cases(),
        "hangingCases": build_hanging_cases(),
        "countCases": build_count_cases(),
        "pasteConvertCases": build_paste_convert_cases(),
        "renumberCases": build_renumber_cases(),
        "orderedNumberCases": build_ordered_number_cases(),
        "linkCases": build_link_cases(),
        "tagCases": build_tag_cases(),
        "rebaseCases": build_rebase_cases(),
        "pinCases": build_pin_cases(),
        "formatCases": build_format_cases(),
        "lineMapCases": build_line_map_cases(),
        "headingCases": build_heading_cases(),
        "attachmentCases": build_attachment_cases(),
        "retargetCases": build_retarget_cases(),
        "nestingCases": build_nesting_cases(),
        "emphasisCases": build_emphasis_cases(),
        "contextCases": build_context_cases(),
        "firstLineCases": build_first_line_cases(),
        "folderTreeCases": build_folder_tree_cases(),
        "inboxCases": build_inbox_cases(),
        "scrollGaugeCases": build_scroll_gauge_cases(),
        "htmlMarkdownCases": build_html_markdown_cases(),
        "restyleCases": build_restyle_cases(),
        "shareCases": build_share_cases(),
        "sharedAddressCases": build_shared_address_cases(),
        "titleServiceCases": build_title_service_cases(),
        "shareEntryCases": build_share_entry_cases(),
        "shareAppendCases": build_share_append_cases(),
        "reviewCases": build_review_cases(),
        "previewCases": build_preview_cases(),
        "pastedFileCases": build_pasted_file_cases(),
        "initialsCases": build_initials_cases(),
        "mapCases": build_map_cases(),
    }


# ── 공유로 받은 글 (213) — Swift `IncomingShare.note` 와 같은 셈 ───────────────────

def _share_trim(text: str, leading: bool = True) -> str:
    text = text.rstrip(" \t")
    return text.lstrip(" \t") if leading else text


def _share_one_line(text: str) -> str:
    return _share_trim(text.replace("\r\n", " ").replace("\r", " ").replace("\n", " "))


def incoming_share(text: str, url, page_title, images: list, fallback: str) -> dict:
    """받은 글 · 주소 · 주소의 제목 · 사진 경로 → 노트 제목과 글.

    제목은 첫 줄(`first_line` — 제목을 따라 파일 이름을 바꿀 때와 같은 셈). 첫 줄이 없으면 주소의 제목 → 주소 →
    fallback 이고, 글 맨 위에 `# 제목` 을 넣는다. 주소는 `markdown_link` (노트 연결과 같은 꼴), 글에 이미 있으면 안 붙인다."""
    places = map_places_pieces([text] + ([url] if url is not None else []))
    if places is not None:
        # 252 — 지도 장소: 제목은 첫 장소 이름, 장소마다 링크 한 줄. 따로 온 주소는 붙이지 않는다.
        title = places[0]["name"]
        parts = ["# " + title, "\n\n".join(map_line(p) for p in places)] + ["!" + markdown_link("", p) for p in images]
        return {"title": title, "markdown": "\n\n".join(parts) + "\n"}
    lines = [_share_trim(l, leading=False) for l in text.replace("\r\n", "\n").replace("\r", "\n").split("\n")]
    while lines and not _share_trim(lines[0]):
        lines.pop(0)
    while lines and not lines[-1]:
        lines.pop()
    body = "\n".join(lines)
    address = _share_one_line(url) if url is not None else None
    address = address or None
    label = _share_one_line(page_title) if page_title is not None else None
    label = label or None
    parts = []
    if body:
        parts.append(body)
    if address and address not in body:
        parts.append(markdown_link(label or address, address))
    for path in images:
        parts.append("!" + markdown_link("", path))
    first = first_line(body)
    if first:
        return {"title": first, "markdown": "\n\n".join(parts) + "\n"}
    # 주소 그대로는 제목이 링크가 되고 파일 이름이 `https---…` 가 된다 — 사이트 이름만 (Swift `siteName`).
    site = (urllib.parse.urlsplit(address).hostname or None) if address else None
    if site and site.startswith("www.") and len(site) > 4:
        site = site[4:]       # `www.` 는 제목 줄에서 다시 자동 링크가 된다
    title = label or site or fallback
    return {"title": title, "markdown": "\n\n".join(["# " + title] + parts) + "\n"}


# 240 — 글로 온 주소를 주소로 (Swift `SharedAddress`). 빈칸 목록은 못 박는다 — 플랫폼마다 *빈칸* 의 뜻이 다르다.
SHARED_BLANKS = " \t\n\r\x0b\x0c\x85\xa0\u2028\u2029\u3000\ufeff"


def shared_web_address(text: str):
    """글이 앞뒤 빈칸을 빼고 `http://` · `https://` 주소 하나뿐이면 그 주소. 사이트 이름이 없으면 아니다."""
    s = text.strip(SHARED_BLANKS)
    if any(c in SHARED_BLANKS for c in s):
        return None
    for scheme in ("https://", "http://"):
        head = "".join(chr(ord(c) + 32) if "A" <= c <= "Z" else c for c in s[:len(scheme)])
        if len(s) <= len(scheme) or head != scheme:
            continue
        rest = s[len(scheme):]
        host = re.match(r"[^/?#]*", rest).group(0)
        return s if host else None
    return None


def shared_address(text: str, url):
    lone = shared_web_address(text)
    if lone is None:
        return text, url
    if url is None:
        return "", lone
    if url == lone:
        return "", url
    return text, url


YOUTUBE_HOSTS = {"youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com", "youtu.be"}


def _ascii_lower(text: str) -> str:
    return "".join(chr(ord(c) + 32) if "A" <= c <= "Z" else c for c in text)


def shared_host(address: str):
    """`http(s)://` 뒤의 사이트 이름 — 영어 소문자, 포트를 뗀다. `@` 가 끼면 None (Swift `SharedAddress.host`)."""
    for scheme in ("https://", "http://"):
        if len(address) <= len(scheme) or _ascii_lower(address[:len(scheme)]) != scheme:
            continue
        authority = re.match(r"[^/?#]*", address[len(scheme):]).group(0)
        if "@" in authority:
            return None
        name = _ascii_lower(authority.split(":", 1)[0])
        return name or None
    return None


def title_service(address: str):
    """240 — 제목을 알려 주는 공식 창구(유튜브 oEmbed). 없으면 None (Swift `SharedAddress.titleService`)."""
    host = shared_host(address)
    if host not in YOUTUBE_HOSTS:
        return None
    return "https://www.youtube.com/oembed?format=json&url=" + urllib.parse.quote(address, safe="")


def build_title_service_cases() -> list[dict]:
    spec = json.loads(SHARE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["titleService"]:
        got = title_service(case["address"])
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 제목 창구: 뜻 {case['expect']!r} · 셈 {got!r}")
        if got is not None and urllib.parse.parse_qs(urllib.parse.urlsplit(got).query)["url"] != [case["address"]]:
            raise SystemExit(f"::error::[{case['name']}] 창구 주소에서 원래 주소가 되살아나지 않는다: {got!r}")
        out.append({"name": case["name"], "address": case["address"], "result": got})
    return out


def build_shared_address_cases() -> list[dict]:
    """정답을 셈하고, 옮긴 결과를 노트로 짜 본다 — **주소를 옮겼으면 제목 · 파일 이름이 주소가 아니어야 한다** (빌드 99 의 `https---…`)."""
    spec = json.loads(SHARE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["address"]:
        text, url = shared_address(case["text"], case.get("url"))
        want = case["expect"]
        if (text, url) != (want["text"], want["url"]):
            raise SystemExit(f"::error::[{case['name']}] 글로 온 주소: 뜻 {want!r} · 셈 {(text, url)!r}")
        if url is not None and url != case.get("url"):
            note = incoming_share(text, url, None, [], "받은 글")
            if note["title"].lower().startswith("http"):
                raise SystemExit(f"::error::[{case['name']}] 옮겼는데 제목이 주소다: {note['title']!r}")
        out.append({"name": case["name"], "text": case["text"], "url": case.get("url"),
                    "resultText": text, "resultURL": url})
    return out


# 241 — 이미 있는 노트에 덧붙이기 (Swift `IncomingShare.entry` · `appending`).
def share_entry(text: str, url, page_title, images: list):
    """노트 끝에 덧붙일 한 항목. 받은 글은 한 줄로, 주소는 `[제목](주소)`, 사진은 두 칸 들여 아래에. 없으면 None."""
    places = map_places_pieces([text] + ([url] if url is not None else []))
    if places is not None:
        # 252 — 지도 장소: 장소마다 목록 한 줄, 사진은 마지막 장소 아래.
        return "\n".join(["- " + map_line(p) for p in places] + ["  !" + markdown_link("", p) for p in images])
    lines = text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    memo = " ".join(t for t in (_share_trim(l) for l in lines) if t)
    address = _share_one_line(url) if url is not None else None
    address = address or None
    label = _share_one_line(page_title) if page_title is not None else None
    label = label or None
    head = memo
    if address and address not in memo:
        link = markdown_link(label or address, address)
        head = link if not memo else link + " — " + memo
    pictures = ["!" + markdown_link("", path) for path in images]
    if not head:
        if not pictures:
            return None
        head = pictures.pop(0)
    return "\n".join(["- " + head] + ["  " + pic for pic in pictures])


def share_append(entry: str, text: str) -> str:
    """노트 글 끝에 항목을 붙인 글. 끝의 빈 줄은 걷고, 마지막 줄이 목록 항목이거나 두 칸 넘게 들여 쓴 줄이면 한 줄바꿈, 아니면 빈 줄 하나."""
    lines = text.split("\n")
    while lines and all(c in " \t\r" for c in lines[-1]):
        lines.pop()
    if not lines:
        return entry + "\n"
    last = lines[-1][:-1] if lines[-1].endswith("\r") else lines[-1]
    list_item = len(last) >= 2 and last[0] in "-*+" and last[1] == " "
    indented = len(last) >= 3 and last.startswith("  ") and any(c not in " \t" for c in last)
    return "\n".join(lines) + ("\n" if list_item or indented else "\n\n") + entry + "\n"


def build_share_entry_cases() -> list[dict]:
    """정답을 셈하고 그려 본다 — 항목은 목록 한 줄(`<li>` 하나), 주소는 링크 하나, 사진은 그림."""
    spec = json.loads(SHARE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["entry"]:
        got = share_entry(case.get("text", ""), case.get("url"), case.get("pageTitle"), case.get("images", []))
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 덧붙일 항목: 뜻 {case['expect']!r} · 셈 {got!r}")
        if got is not None:
            html = cmark_html(got)
            places = map_places_pieces([case.get("text", "")] + ([url] if (url := case.get("url")) is not None else []))
            if html.count("<li>") != (len(places) if places else 1):
                raise SystemExit(f"::error::[{case['name']}] 항목이 목록 한 줄이 아니다:\n{html}")
            url = case.get("url")
            if url and url.strip() and url.strip() not in case.get("text", "") and html.count("<a href=") != 1:
                raise SystemExit(f"::error::[{case['name']}] 주소가 링크 하나로 안 나왔다:\n{html}")
            if html.count("<img ") != len(case.get("images", [])):
                raise SystemExit(f"::error::[{case['name']}] 사진 수가 다르다:\n{html}")
        out.append({"name": case["name"], "text": case.get("text", ""), "url": case.get("url"),
                    "pageTitle": case.get("pageTitle"), "images": case.get("images", []), "result": got})
    return out


def build_share_append_cases() -> list[dict]:
    """정답을 셈하고 그려 본다 — 앞의 글은 그대로 앞에 남고, 목록 항목이 **하나 늘고**, 새 항목은 마지막 목록의 마지막 줄이다.
    마지막 줄이 목록이면 **같은 목록**으로 이어져야 한다 (`<ul>` 수가 그대로)."""
    spec = json.loads(SHARE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["append"]:
        got = share_append(case["entry"], case["text"])
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 덧붙인 글: 뜻 {case['expect']!r} · 셈 {got!r}")
        kept = case["text"].rstrip(" \t\r\n")
        if not got.startswith(kept):
            raise SystemExit(f"::error::[{case['name']}] 앞의 글이 바뀌었다:\n{got!r}")
        before, after = cmark_html(case["text"]), cmark_html(got)
        if after.count("<li>") != before.count("<li>") + 1:
            raise SystemExit(f"::error::[{case['name']}] 목록 항목이 하나 늘지 않았다:\n{after}")
        if not after.rstrip().endswith("</li>\n</ul>") and not after.rstrip().endswith("</li></ul>"):
            raise SystemExit(f"::error::[{case['name']}] 새 항목이 글 끝의 목록이 아니다:\n{after}")
        if case.get("sameList") and after.count("<ul>") != before.count("<ul>"):
            raise SystemExit(f"::error::[{case['name']}] 앞 목록과 이어지지 않았다:\n{after}")
        out.append({"name": case["name"], "text": case["text"], "entry": case["entry"], "result": got})
    return out


# 앱 평가를 부탁할 때인가 (Swift `ReviewPrompt.isDue`).
REVIEW_CASES = ROOT / "Tools" / "golden" / "review-cases.json"
REVIEW_MIN_ACTIVE_DAYS = 5
REVIEW_MIN_DAYS_SINCE_FIRST = 7
REVIEW_MIN_DAYS_BETWEEN = 120


def review_due(active_days: int, days_since_first: int, days_since_last_ask, asked_this_version: bool) -> bool:
    if asked_this_version:
        return False
    if active_days < REVIEW_MIN_ACTIVE_DAYS or days_since_first < REVIEW_MIN_DAYS_SINCE_FIRST:
        return False
    if days_since_last_ask is not None and days_since_last_ask < REVIEW_MIN_DAYS_BETWEEN:
        return False
    return True


def build_review_cases() -> list[dict]:
    spec = json.loads(REVIEW_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        got = review_due(case["activeDays"], case["daysSinceFirstUse"], case.get("daysSinceLastAsk"),
                         case.get("askedThisVersion", False))
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 평가 부탁: 뜻 {case['expect']!r} · 셈 {got!r}")
        out.append({"name": case["name"], "activeDays": case["activeDays"], "daysSinceFirstUse": case["daysSinceFirstUse"],
                    "daysSinceLastAsk": case.get("daysSinceLastAsk"), "askedThisVersion": case.get("askedThisVersion", False),
                    "result": got})
    return out


# 243 — 붙여넣은 첨부의 종류 (Swift `PastedFile.kind` · `PastedFile.label`).
PASTED_FILE_CASES = ROOT / "Tools" / "golden" / "pasted-file-cases.json"
HEIF_IMAGE_BRANDS = {"heic", "heif", "heix", "hevc", "hevx", "heim", "heis", "hevm", "hevs", "mif1", "msf1", "avif", "avis"}
NAMED_IMAGE_EXTS = {"png", "jpg", "jpeg", "gif", "heic", "heif", "webp", "tif", "tiff", "bmp"}


def _name_ext(file_name):
    """이름의 확장자 — 영어 · 숫자 1~8 자일 때만 (소문자). 아니면 None."""
    if not file_name:
        return None
    base = file_name.rsplit("/", 1)[-1]
    if "." not in base:
        return None
    ext = base.rsplit(".", 1)[1]
    if not (1 <= len(ext) <= 8) or not all(c.isascii() and c.isalnum() for c in ext):
        return None
    return ext.lower()


def pasted_file_kind(head: bytes, file_name):
    h = head
    if h[:4] == b"\x89PNG":
        return "image:png"
    if h[:4] == b"GIF8":
        return "image:gif"
    if h[:3] == b"\xff\xd8\xff":
        return "image:jpg"
    if len(h) >= 12 and h[4:8] == b"ftyp":
        brand = h[8:12].decode("latin-1")
        if brand.lower() in HEIF_IMAGE_BRANDS:
            return "image:jpg"
        if brand == "M4A ":
            return "file:m4a"
        if brand == "M4B ":
            return "file:m4b"
        if brand == "M4V ":
            return "file:m4v"
        if brand == "qt  ":
            return "file:mov"
        if brand.startswith("3g"):
            return "file:3gp"
        named = _name_ext(file_name)
        return "file:" + (named if named in ("mp4", "m4a", "mov", "m4v") else "mp4")
    if h[:4] == b"%PDF":
        return "file:pdf"
    if h[:4] == b"RIFF" and h[8:12] == b"WAVE":
        return "file:wav"
    if h[:3] == b"ID3" or h[:2] in (b"\xff\xfb", b"\xff\xf3", b"\xff\xf2"):
        return "file:mp3"
    if h[:4] == b"caff":
        return "file:caf"
    if h[:4] == b"PK\x03\x04":
        return "file:" + (_name_ext(file_name) or "zip")
    named = _name_ext(file_name)
    if named and named not in NAMED_IMAGE_EXTS:
        return "file:" + named
    return "unknown"


def pasted_file_label(file_name, ext: str, fallback: str = "첨부") -> str:
    name = unicodedata.normalize("NFC", (file_name or "").strip())
    if not name:
        return fallback + "." + ext
    return name if _name_ext(name) else name + "." + ext


def _file_key(text):
    """주소 · 이름의 **파일 이름 열쇠** — 마지막 `/` 뒤, 퍼센트 부호 풀기, NFC, 소문자. 비면 None."""
    if not text:
        return None
    last = text.rsplit("/", 1)[-1]
    name = unicodedata.normalize("NFC", urllib.parse.unquote(last)).lower()
    return name or None


def pasted_file_matches(slots, names):
    """첨부 자리마다 쓸 첨부의 차례 (243). 자리가 None 이면(웹 · data 주소) 첨부를 안 쓴다.
    ① 이름으로 먼저 — 자리 주소의 파일 이름과 첨부 이름이 같으면. ② 남은 자리는 안 쓴 첨부를 차례대로. 모자라면 None."""
    out = [None] * len(slots)
    used = set()
    keys = [_file_key(n) for n in names]
    for i, slot in enumerate(slots):
        want = _file_key(slot) if slot is not None else None
        if want is None:
            continue
        for k, key in enumerate(keys):
            if k not in used and key == want:
                out[i] = k
                used.add(k)
                break
    for i, slot in enumerate(slots):
        if slot is None or out[i] is not None:
            continue
        for k in range(len(names)):
            if k not in used:
                out[i] = k
                used.add(k)
                break
    return out


def build_pasted_file_cases() -> dict:
    spec = json.loads(PASTED_FILE_CASES.read_text(encoding="utf-8"))
    kinds, labels = [], []
    for case in spec["cases"]:
        got = pasted_file_kind(bytes.fromhex(case["head"]), case.get("fileName"))
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 첨부 종류: 뜻 {case['expect']!r} · 셈 {got!r}")
        kinds.append({"name": case["name"], "head": case["head"], "fileName": case.get("fileName"), "result": got})
    for case in spec["labels"]:
        got = pasted_file_label(case.get("fileName"), case["ext"])
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 첨부 이름: 뜻 {case['expect']!r} · 셈 {got!r}")
        labels.append({"name": case["name"], "fileName": case.get("fileName"), "ext": case["ext"], "result": got})
    matches = []
    for case in spec["matches"]:
        got = pasted_file_matches(case["slots"], case["names"])
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 첨부 짝: 뜻 {case['expect']!r} · 셈 {got!r}")
        matches.append({"name": case["name"], "slots": case["slots"], "names": case["names"], "result": got})
    return {"kinds": kinds, "labels": labels, "matches": matches}


# 246 — 제목 초성 찾기 (Swift `HangulInitials`). Swift 는 음절 번호로 셈하고, 여기는 **글자 이름**으로 셈한다 —
# 풀어 쓴(NFD) 첫 자모 `HANGUL CHOSEONG 이름` → 호환 자음 `HANGUL LETTER 이름`, 겹자음 `HANGUL LETTER A-B` → A · B.
INITIALS_CASES = ROOT / "Tools" / "golden" / "initials-cases.json"


def _is_compat_consonant(ch: str) -> bool:
    return 0x3131 <= ord(ch) <= 0x314E


def _expand_consonant(ch: str) -> str:
    name = unicodedata.name(ch)[len("HANGUL LETTER "):]
    return "".join(unicodedata.lookup("HANGUL LETTER " + part) for part in name.split("-"))


def hangul_initials(title: str) -> str:
    out = []
    for ch in unicodedata.normalize("NFC", title):
        if 0xAC00 <= ord(ch) <= 0xD7A3:
            lead = unicodedata.normalize("NFD", ch)[0]
            out.append(unicodedata.lookup("HANGUL LETTER " + unicodedata.name(lead)[len("HANGUL CHOSEONG "):]))
        elif _is_compat_consonant(ch):
            out.append(_expand_consonant(ch))
    return "".join(out)


def hangul_initials_query(raw: str):
    out = []
    for ch in unicodedata.normalize("NFC", raw):
        if ch.isspace():
            continue
        if not _is_compat_consonant(ch):
            return None
        out.append(_expand_consonant(ch))
    text = "".join(out)
    return text if len(text) >= 2 else None


def body_initials(body: str) -> str:
    """344 — 본문 **줄마다** 첫소리. 줄 수가 본문과 같고(`\n` 으로 잇는다), 한 줄 안에서는 낱말(음절 · 자음 글자가 이어진 동안)
    사이에 빈칸 하나. 제목 초성(`hangul_initials`)과 달리 낱말을 넘어 잇지 않는다 — 본문은 길어 낱말을 넘으면 아무 데나 맞는다."""
    out = []
    for line in body.split("\n"):
        words, current = [], []
        for ch in unicodedata.normalize("NFC", line):
            if 0xAC00 <= ord(ch) <= 0xD7A3:
                lead = unicodedata.normalize("NFD", ch)[0]
                current.append(unicodedata.lookup("HANGUL LETTER " + unicodedata.name(lead)[len("HANGUL CHOSEONG "):]))
            elif _is_compat_consonant(ch):
                current.append(_expand_consonant(ch))
            elif current:
                words.append("".join(current))
                current = []
        if current:
            words.append("".join(current))
        out.append(" ".join(words))
    return "\n".join(out)


def body_initial_lines(body: str, raw: str) -> list:
    """검색 말(`hangul_initials_query`)이 첫소리에 이어서 든 줄의 번호들 (0부터)."""
    q = hangul_initials_query(raw)
    if q is None:
        return []
    return [i for i, line in enumerate(body_initials(body).split("\n")) if q in line]


def build_initials_cases() -> dict:
    spec = json.loads(INITIALS_CASES.read_text(encoding="utf-8"))
    initials, queries, matches = [], [], []
    for case in spec["initials"]:
        got = hangul_initials(case["title"])
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 첫소리: 뜻 {case['expect']!r} · 셈 {got!r}")
        initials.append({"name": case["name"], "title": case["title"], "result": got})
    for case in spec["queries"]:
        got = hangul_initials_query(case["raw"])
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 초성 말: 뜻 {case['expect']!r} · 셈 {got!r}")
        queries.append({"name": case["name"], "raw": case["raw"], "result": got})
    for case in spec["matches"]:
        q = hangul_initials_query(case["raw"])
        got = q is not None and q in hangul_initials(case["title"])
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 초성 맞춤: 뜻 {case['expect']!r} · 셈 {got!r}")
        matches.append({"name": case["name"], "title": case["title"], "raw": case["raw"], "result": got})
    bodies = []
    for case in spec["bodies"]:
        got = body_initials(case["body"])
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 본문 첫소리: 뜻 {case['expect']!r} · 셈 {got!r}")
        if got.count("\n") != case["body"].count("\n"):
            raise SystemExit(f"::error::[{case['name']}] 본문 첫소리의 줄 수가 본문과 다르다")
        lines = body_initial_lines(case["body"], case["raw"])
        if lines != case["lines"]:
            raise SystemExit(f"::error::[{case['name']}] 맞는 줄: 뜻 {case['lines']!r} · 셈 {lines!r}")
        bodies.append({"name": case["name"], "body": case["body"], "raw": case["raw"],
                       "initials": got, "lines": lines})
    return {"initials": initials, "queries": queries, "matches": matches, "bodies": bodies}


# 252 — 지도 앱이 공유한 장소 글을 링크로 (Swift `MapPlaces`). **장소는 머리말에서 다음 머리말까지** (빌드 109 — 줄로 나눴더니
# 한 줄로 붙어 온 두 장소 · 보이지 않는 글자가 낀 빈 줄을 못 읽었다). 장소 안에서 `http(s)://` 주소 앞의 글 줄은 첫 줄이 이름,
# 나머지가 주소. 글 전체가 장소들이어야만 바꾼다. 빈칸 · 줄바꿈은 못 박은 목록 — 플랫폼마다 *빈칸* 의 뜻이 다르다.
MAP_CASES = ROOT / "Tools" / "golden" / "map-cases.json"
MAP_HEADERS = ("[네이버지도]", "[카카오맵]")
def _line_break_walk(text: str):
    """(글자, 바꿀 것) — 'keep' · 'break' · 'space'. Swift `LineBreaks.walk` 와 같은 걸음. 줄 앞은 줄 첫머리부터 빈칸 · 탭 · 붙는 빈칸만 이어진 동안."""
    at_start = True
    for ch in text:
        if ch in FOREIGN_BREAKS:
            yield ch, "break"; at_start = True
        elif ch in "\n\r":
            yield ch, "keep"; at_start = True
        elif at_start and ch == "\u00a0":
            yield ch, "space"
        elif at_start and ch in " \t":
            yield ch, "keep"
        else:
            yield ch, "keep"; at_start = False


def line_breaks_count(text: str) -> dict:
    kinds = [k for _, k in _line_break_walk(text)]
    return {"breaks": kinds.count("break"), "spaces": kinds.count("space")}


def line_breaks_repaired(text: str) -> str:
    return "".join("\n" if k == "break" else " " if k == "space" else ch for ch, k in _line_break_walk(text))


def _structure(text: str) -> tuple[int, int]:
    html = cmarkgfm.github_flavored_markdown_to_html(text)
    return len(re.findall(r"<h[1-6]", html)), len(re.findall(r"<li", html))


def build_linebreak_cases() -> list[dict]:
    """287 — 고친 글은 ① 글 길이(UTF-16)가 같고 ② 줄바꿈 · 빈칸 글자를 빼면 같고 ③ 제목 · 목록 수가 줄지 않는다 (cmark)."""
    spec = json.loads(LINEBREAK_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = case["text"]
        fixed = line_breaks_repaired(text)
        count = line_breaks_count(text)
        if len(to_units(fixed)) != len(to_units(text)):
            raise SystemExit(f"::error::[{case['name']}] 고친 글의 길이가 달라졌다")
        strip = lambda x: "".join(c for c in x if c not in "\n\r \t\u00a0" + FOREIGN_BREAKS)
        if strip(fixed) != strip(text):
            raise SystemExit(f"::error::[{case['name']}] 보이는 글자가 바뀌었다")
        if (count["breaks"] == 0 and count["spaces"] == 0) != (fixed == text):
            raise SystemExit(f"::error::[{case['name']}] 센 수와 고친 글이 갈린다")
        before, after = _structure(text), _structure(fixed)
        if after[0] < before[0] or after[1] < before[1]:
            raise SystemExit(f"::error::[{case['name']}] 고치고 나니 제목 · 목록이 줄었다: {before} → {after}")
        out.append({"name": case["name"], "text": text, "repaired": fixed,
                    "breaks": count["breaks"], "spaces": count["spaces"]})
    return out


# 289 — 메모의 *마크다운으로 보내기* 를 앱의 꼴로 (Swift `NotesExport`). 노트는 한 폴더에 나란히, 첨부는 그 폴더의 `assets/` 로,
# 링크는 새 자리에 맞춰. 겹치는 이름은 `이름 2.png` — 대소문자 · 정규화를 가리지 않고 견준다. 맥 압축 꼬리(`__MACOSX/` · `.…`)는 건너뛴다.


def notes_export_is_junk(path: str) -> bool:
    return any(p == "__MACOSX" or p.startswith(".") for p in path.split("/") if p)


def _export_join(folder: str, name: str) -> str:
    return name if not folder else folder + "/" + name


def _export_unique(name: str, folder: str, used: set) -> str:
    dot = name.rfind(".")
    stem, ext = (name[:dot], name[dot:]) if dot > 0 else (name, "")
    candidate, number = name, 2
    while _export_join(folder, candidate).lower() in used:
        candidate = f"{stem} {number}{ext}"
        number += 1
    used.add(_export_join(folder, candidate).lower())
    return candidate


def notes_export_plan(files: list, folder: str, taken: list) -> dict:
    base = nfc(folder)
    used = {nfc(t).lower() for t in taken}
    notes, attachments, skipped = [], [], []
    for path in sorted(nfc(f) for f in files):
        if notes_export_is_junk(path):
            skipped.append(path)
            continue
        name = [p for p in path.split("/") if p][-1]
        if file_extension(path) in NOTE_EXTS:
            notes.append({"source": path, "destination": _export_join(base, _export_unique(name, base, used))})
        else:
            assets = _export_join(base, "assets")
            attachments.append({"source": path, "destination": _export_join(assets, _export_unique(name, assets, used))})
    return {"notes": notes, "files": attachments, "skipped": skipped}


def _export_relink_one(raw: str, note: str, new_folder: str, moves: dict) -> str:
    wrapped = len(raw) >= 2 and raw.startswith("<") and raw.endswith(">")
    inner = raw[1:-1] if wrapped else raw
    target, anchor = split_anchor(inner)   # 297
    got = resolve(target, note)
    if got["kind"] != "relative" or got["value"] not in moves:
        return raw
    link = relative_link(new_folder, moves[got["value"]]) + anchor
    return "<" + link + ">" if (wrapped or " " in link) else link


def notes_export_converted(text: str, source: str, destination: str, moves: dict) -> str:
    text = line_breaks_repaired(text)          # 줄바꿈 먼저 — 링크 주소는 `\n` 에서만 멈춘다
    if "](" not in text:
        return text
    note, new_folder = nfc(source), directory_of(nfc(destination))
    out, cursor = [], 0
    while True:
        bracket = text.find("](", cursor)
        if bracket < 0:
            break
        out.append(text[cursor:bracket + 2])
        cursor = bracket + 2
        piece = read_destination(text, cursor)
        if piece is None:
            continue
        raw, end = piece
        out.append(_export_relink_one(raw, note, new_folder, moves))
        out.append(text[end])
        cursor = end + 1
    out.append(text[cursor:])
    return "".join(out)


def _cmark_targets(text: str, note_path: str) -> list:
    """cmark 가 읽은 링크 · 사진 주소를 노트 자리에서 푼 것 — 우리 걸음과 따로 센다."""
    html = cmarkgfm.github_flavored_markdown_to_html(text)
    out = []
    for attr in re.findall(r'(?:href|src)="([^"]*)"', html):
        got = resolve(html_lib.unescape(attr), note_path)
        out.append(got["value"] if got["kind"] == "relative" else None)
    return out


def build_notes_export_cases() -> list[dict]:
    """289 — ① 꼬리 · 숨김을 빼고 모든 파일이 한 번씩 옮겨지고 ② 새 자리가 겹치지 않으며 ③ cmark 가 읽은 링크마다 —
    옮긴 파일을 가리키던 것은 새 자리에서 **옮긴 곳**을 가리키고, 아닌 것은 그대로이며 ④ 제목 · 목록 수가 줄지 않는다."""
    spec = json.loads(NOTES_EXPORT_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        name = case["name"]
        plan = notes_export_plan(case["files"], case["folder"], case["taken"])
        moves = {m["source"]: m["destination"] for m in plan["notes"] + plan["files"]}
        kept = [nfc(f) for f in case["files"] if not notes_export_is_junk(nfc(f))]
        if sorted(moves) != sorted(kept):
            raise SystemExit(f"::error::[{name}] 옮길 파일이 빠지거나 겹쳤다")
        dests = [d.lower() for d in moves.values()] + [nfc(t).lower() for t in case["taken"]]
        if len(set(dests)) != len(dests):
            raise SystemExit(f"::error::[{name}] 새 자리가 겹친다")
        for m, home in [(m, nfc(case["folder"])) for m in plan["notes"]] + \
                       [(m, _export_join(nfc(case["folder"]), "assets")) for m in plan["files"]]:
            if directory_of(m["destination"]) != home:
                raise SystemExit(f"::error::[{name}] {m['destination']} 는 {home!r} 바로 아래여야 한다")
        notes = {nfc(k): v for k, v in case["notes"].items()}
        if sorted(notes) != sorted(m["source"] for m in plan["notes"]):
            raise SystemExit(f"::error::[{name}] 노트 글과 노트 목록이 갈린다")
        converted = []
        for m in plan["notes"]:
            text = notes[m["source"]]
            got = notes_export_converted(text, m["source"], m["destination"], moves)
            before = _cmark_targets(line_breaks_repaired(text), m["source"])
            after = _cmark_targets(got, m["destination"])
            if len(before) != len(after):
                raise SystemExit(f"::error::[{name}] 링크 수가 달라졌다: {len(before)} → {len(after)}")
            for b, a in zip(before, after):
                if b in moves and a != moves[b]:
                    raise SystemExit(f"::error::[{name}] {b} 는 {moves[b]} 를 가리켜야 하는데 {a}")
            if _structure(got)[0] < _structure(text)[0] or _structure(got)[1] < _structure(text)[1]:
                raise SystemExit(f"::error::[{name}] 제목 · 목록이 줄었다")
            converted.append({"source": m["source"], "text": text, "converted": got})
        out.append({"name": name, "folder": case["folder"], "files": case["files"], "taken": case["taken"],
                    "plan": plan, "notes": converted})
    return out


# 287 — 마크다운이 줄바꿈으로 안 보는 줄바꿈 글자 (Swift `LineBreaks.foreign`). 지도 장소도 이 목록으로 줄을 나눈다 — 적는 자리는 여기 하나.
FOREIGN_BREAKS = "\x0b\x0c\x85\u2028\u2029"
MAP_BREAKS = "\n\r" + FOREIGN_BREAKS
MAP_BLANKS = MAP_BREAKS + " \t\xa0\u1680" + "".join(chr(c) for c in range(0x2000, 0x200E)) + "\u202f\u205f\u2060\u3000\ufeff"


def _map_web_address(text: str) -> bool:
    """Swift `Pasting.isWebAddress` 와 같은 셈 — `http` · `https` 하나, 빈칸 · 줄바꿈 없음, 뒤에 뭐라도."""
    if not text or " " in text or "\n" in text:
        return False
    lower = text.lower()
    if not (lower.startswith("http://") or lower.startswith("https://")):
        return False
    return len(text) > (8 if lower.startswith("https://") else 7)


def _map_place(seg: str):
    found = [i for i in (seg.find("https://"), seg.find("http://")) if i >= 0]
    if not found:
        return None
    start = min(found)
    stop = start
    while stop < len(seg) and seg[stop] not in MAP_BLANKS:
        stop += 1
    url = seg[start:stop]
    if any(c not in MAP_BLANKS for c in seg[stop:]) or not _map_web_address(url) or "<" in url or ">" in url:
        return None
    texts, line = [], ""
    for ch in seg[:start] + "\n":
        if ch in MAP_BREAKS:
            t = line.strip(MAP_BLANKS)
            if t:
                texts.append(t)
            line = ""
        else:
            line += ch
    if not texts:
        return None
    return {"name": texts[0], "address": " ".join(texts[1:]) or None, "url": url}


def map_places(text: str):
    s = unicodedata.normalize("NFC", text)
    marks, i = [], 0
    while i < len(s):
        header = next((h for h in MAP_HEADERS if s.startswith(h, i)), None)
        if header:
            marks.append((i, i + len(header)))
            i += len(header)
        else:
            i += 1
    if not marks or any(c not in MAP_BLANKS for c in s[:marks[0][0]]):
        return None
    places = []
    for n, (_, end) in enumerate(marks):
        stop = marks[n + 1][0] if n + 1 < len(marks) else len(s)
        place = _map_place(s[end:stop])
        if place is None:
            return None
        places.append(place)
    return places


def map_joined(pieces: list) -> str:
    """항목들을 줄바꿈으로 잇는다 — 빈 항목 · 앞 항목에 이미 든 항목은 뺀다 (Swift `MapPlaces.joined`)."""
    kept = []
    for piece in pieces:
        if piece and not any(piece in k for k in kept):
            kept.append(piece)
    return "\n".join(kept)


def map_places_pieces(pieces: list):
    """글과 주소가 따로 온 공유 (카카오맵) — 이어 읽고, 안 되면 첫 항목만 (Swift `MapPlaces.places(in: pieces)`)."""
    got = map_places(map_joined(pieces))
    if got is None and pieces:
        got = map_places(pieces[0])
    return got


def map_line(place: dict) -> str:
    return "[" + escaped_label(place["name"]) + "](<" + place["url"] + ">)" + (" : " + place["address"] if place["address"] else "")


def map_pasted(pieces: list):
    places = map_places_pieces(pieces)
    return None if places is None else "\n\n".join(map_line(p) for p in places)


def build_map_cases() -> list[dict]:
    """정답을 셈하고 **cmark-gfm 으로 그려 본다** — 장소마다 문단 하나 · 링크 하나, 링크 글자는 장소 이름 그대로,
    주소는 공유 글의 주소 그대로, 공유 글의 글자(머리말 빼고)가 하나도 빠지지 않아야 한다."""
    spec = json.loads(MAP_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        pieces = case.get("pieces", [case.get("text", "")])
        got = map_pasted(pieces)
        if got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 지도 장소: 뜻 {case['expect']!r} · 셈 {got!r}")
        if got is not None:
            places = map_places_pieces(pieces)
            html = cmark_html(got)
            links = re.findall(r'<a href="([^"]*)">(.*?)</a>', html)
            if html.count("<p>") != len(places) or len(links) != len(places):
                raise SystemExit(f"::error::[{case['name']}] 장소마다 문단 · 링크 하나가 아니다:\n{html}")
            for (href, label), place in zip(links, places):
                if html_lib.unescape(href) != place["url"] or html_lib.unescape(label) != place["name"]:
                    raise SystemExit(f"::error::[{case['name']}] 링크가 장소와 다르다: {href!r} {label!r}")
            read = map_joined(pieces) if map_places(map_joined(pieces)) is not None else pieces[0]   # 읽은 항목만
            body = re.sub(r"(https?://)", r" \1", unicodedata.normalize("NFC", read))   # 카카오맵은 이름과 주소가 붙어 온다
            for h in MAP_HEADERS:
                body = body.replace(h, " ")
            for word in re.findall(r"\w+", body):
                if word not in got:
                    raise SystemExit(f"::error::[{case['name']}] 글자 {word!r} 가 빠졌다")
        out.append({"name": case["name"], "pieces": pieces, "result": got})
    return out


# 242 — 목록 · 검색 결과에 보이는 한 줄 (Swift `PreviewLine.plain`). 셈은 `preview_line.py` (쌍둥이),
# 줄 안 부분의 심판은 markdown-it (`make_parser` — 읽기 화면과 같은 설정).
PREVIEW_CASES = ROOT / "Tools" / "golden" / "preview-cases.json"


def _inline_text(children) -> str:
    out = []
    for t in children or []:
        if t.type in ("text", "code_inline", "text_special", "html_inline"):
            out.append(t.content)
        elif t.type in ("softbreak", "hardbreak"):
            out.append(" ")
        elif t.type == "image":
            out.append(_inline_text(t.children))
    return "".join(out)


def build_preview_cases() -> list[dict]:
    sys.path.insert(0, str(ROOT / "Tools" / "golden"))
    import preview_line as pl
    import random
    spec = json.loads(PREVIEW_CASES.read_text(encoding="utf-8"))
    md = make_parser()
    lines = [(case["name"], case["line"], case.get("expect")) for case in spec["cases"]]
    fuzz = spec["fuzz"]
    rng = random.Random(fuzz["seed"])
    pieces = fuzz["pieces"]
    for k in range(fuzz["count"]):
        # random() 만 쓴다 — 파이썬 판이 달라도 같은 줄이 나온다 (choice · randint 는 보장되지 않는다).
        n = 1 + int(rng.random() * fuzz["maxPieces"])
        line = "".join(pieces[int(rng.random() * len(pieces))] for _ in range(n))
        lines.append((f"뒤섞기 {k + 1:03d}", line, None))
    out = []
    for name, line, expect in lines:
        box, rest = pl.strip_block(line)
        mine = pl.Inline(rest).text(0, len(rest))
        if "=" in rest:
            # 형광펜 `==` (343) 은 markdown-it 기본에 없다 — `mark_html` 과 같은 바꿔 묻기 (`=` → `~`, 물결 둘만 취소선).
            if "~" in rest or "<" in rest:
                raise SystemExit(f"::error::[{name}] = 가 든 줄에는 물결 · < 를 두지 않는다 (심판이 못 견준다)")
            tokens = MarkdownIt("commonmark").enable(["strikethrough"]).parseInline(rest.replace("=", "~"))
            judged = _inline_text(tokens[0].children).replace("~", "=") if tokens else ""
        else:
            tokens = md.parseInline(rest) if rest else []
            judged = _inline_text(tokens[0].children) if tokens else ""
        if mine != judged:
            raise SystemExit(f"::error::[{name}] 보이는 줄: 쌍둥이 {mine!r} · markdown-it {judged!r} ({line!r})")
        got = pl.preview(line)
        if expect is not None and got != expect:
            raise SystemExit(f"::error::[{name}] 보이는 줄: 뜻 {expect!r} · 셈 {got!r}")
        out.append({"name": name, "line": line, "result": got})
    return out


INBOX_NAMES = ["받은 글", "Inbox"]


def inbox_folder(existing: dict, preferred: str) -> str:
    """219 · ADR-0009 — 받은 글 폴더: 이미 있는 이름 먼저, 둘 다면 노트 많은 쪽, 같으면 기기 언어 쪽, 없으면 기기 언어."""
    present = [n for n in INBOX_NAMES if n in existing]
    if not present:
        return preferred
    most = max(existing[n] for n in present)
    top = [n for n in present if existing[n] == most]
    return preferred if preferred in top else top[0]


def build_inbox_cases() -> list[dict]:
    spec = json.loads(SHARE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec.get("inbox", []):
        got = inbox_folder(case["existing"], case["preferred"])
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 받은 글 폴더: 뜻 {case['expect']!r} · 셈 {got!r}")
        out.append({"name": case["name"], "existing": case["existing"], "preferred": case["preferred"], "result": got})
    return out


def build_share_cases() -> list[dict]:
    """정답을 셈하고, **그 글을 cmark-gfm 으로 그려 본다** — 주소는 링크 하나로, 사진은 그림으로 나와야 하고,
    글자가 빠지면 안 된다. 제목은 노트 목록이 보여 줄 제목(`note_title`)과 같아야 한다 — 파일 이름과 첫 줄이 갈리지 않게."""
    spec = json.loads(SHARE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        got = incoming_share(case.get("text", ""), case.get("url"), case.get("pageTitle"),
                             case.get("images", []), case["fallback"])
        html = cmark_html(got["markdown"])
        if note_title(got["markdown"], "아무개.md") != got["title"]:
            raise SystemExit(f"::error::[{case['name']}] 제목 {got['title']!r} 이 첫 줄과 다르다:\n{got['markdown']}")
        url = case.get("url")
        if url and url.strip() and url.strip() not in case.get("text", ""):
            if html.count("<a href=") != 1:
                raise SystemExit(f"::error::[{case['name']}] 주소가 링크 하나로 안 나왔다:\n{html}")
        if html.count("<img ") != len(case.get("images", [])):
            raise SystemExit(f"::error::[{case['name']}] 사진 수가 다르다:\n{html}")
        body = case.get("text", "")
        for header in MAP_HEADERS:
            body = body.replace(header, " ")   # 지도 장소의 머리말은 링크로 바뀌며 빠진다 (252)
        for word in re.findall(r"\w+", body):
            if word not in got["markdown"]:
                raise SystemExit(f"::error::[{case['name']}] 글자 {word!r} 가 빠졌다")
        want = case.get("expect", {})
        for key, value in want.items():
            if got[key] != value:
                raise SystemExit(f"::error::[{case['name']}] {key}: 뜻 {value!r} · 셈 {got[key]!r}")
        out.append({"name": case["name"], "text": case.get("text", ""), "url": url,
                    "pageTitle": case.get("pageTitle"), "images": case.get("images", []),
                    "fallback": case["fallback"], "title": got["title"], "markdown": got["markdown"]})
    return out


# ── 읽기 ↔ 쓰기 자리 잇기 — 줄 지도 (176) ──────────────────────────────────────
#
# 읽기 화면의 블록마다 **원문 몇째 줄부터 몇째 줄까지인가**를 붙인다. 편집기의 글은 원문
# 그대로라 줄 번호가 곧 편집기 자리다 (ADR-0005) — 두 화면을 잇는 값은 이것 하나다.
#
# 줄 번호는 **원문 기준 0 부터.** 머리말은 본문만 파싱하므로 그 줄 수를 더한다.
# 끝 줄은 **비지 않은 마지막 줄**로 맞춘다 — markdown-it 은 목록 항목 뒤 빈 줄을 범위에
# 넣고 cmark 는 안 넣는다. 그 차이는 뜻이 없다.
#
# 표를 붙이는 블록: 제목 · 문단 · 목록 항목 · 인용 · 코드 상자 · 표 · 표의 줄 · 가로줄.
# **빽빽한 목록 안의 문단도 넣는다** — markdown-it 은 숨기지만 앱의 `HTMLFormatter` 는 빽빽한
# 목록에도 `<p>` 를 낸다(2026-09-28 swift-markdown 소스를 읽었다). 속성이 붙는 곳은 앱의 HTML 이다.
# 날 HTML 블록은 뺀다 — 앱은 그것을 글자로 바꿔 `<p>` 하나로 내지만 원문 범위를 붙이지 않는다.

LINE_MAP_TAGS = {
    "heading_open": None, "paragraph_open": "p", "list_item_open": "li",
    "blockquote_open": "blockquote", "fence": "pre", "code_block": "pre",
    "table_open": "table", "tr_open": "tr", "hr": "hr",
}


def front_matter_lines(text: str) -> int:
    """본문이 원문 몇째 줄에서 시작하나 — `split_front_matter` 와 같은 규칙."""
    source = text[1:] if text.startswith("﻿") else text
    lines = source.split("\n")
    if not lines or lines[0].strip() != "---":
        return 0
    for i in range(1, len(lines)):
        if lines[i].strip() in ("---", "..."):
            return i + 1
    return 0


def line_map(text: str) -> list[dict]:
    offset = front_matter_lines(text)
    _, body = split_front_matter(text)
    body_lines = body.split("\n")
    blocks = []
    for token in make_parser().parse(body):
        if token.type not in LINE_MAP_TAGS or not token.map:
            continue
        tag = token.tag if token.type == "heading_open" else LINE_MAP_TAGS[token.type]
        start, end = token.map
        last = end - 1
        while last > start and not body_lines[last].strip():
            last -= 1
        blocks.append({"tag": tag, "line": start + offset, "lineEnd": last + offset})
    return blocks


def line_to_anchor(blocks: list[dict], line: int):
    """편집기 맨 위 줄 → 읽기 화면의 블록 · 그 안에서 얼마나 내려왔나.
    품은 블록이 여럿이면 **가장 안쪽**(문서 순서로 마지막)."""
    inside = [i for i, b in enumerate(blocks) if b["line"] <= line <= b["lineEnd"]]
    if inside:
        b = blocks[inside[-1]]
        return {"index": inside[-1],
                "fraction": (line - b["line"]) / (b["lineEnd"] - b["line"] + 1)}
    after = [i for i, b in enumerate(blocks) if b["line"] > line]
    if after:
        return {"index": after[0], "fraction": 0.0}
    if blocks:
        return {"index": len(blocks) - 1, "fraction": 1.0}
    return None


def anchor_to_line(blocks: list[dict], index: int, fraction: float) -> int:
    """읽기 화면 맨 위 블록 · 비율 → 편집기 맨 위에 둘 줄."""
    b = blocks[index]
    span = b["lineEnd"] - b["line"] + 1
    step = int(fraction * span + 1e-9)
    return b["line"] + min(max(step, 0), span - 1)


def build_line_map_cases() -> list[dict]:
    spec = json.loads(LINE_MAP_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = "\n".join(case["lines"])
        if case.get("crlf"):
            text = text.replace("\n", "\r\n")
        blocks = line_map(text)
        total = len(text.split("\n"))
        anchors = [line_to_anchor(blocks, n) for n in range(total)]
        # **오간 뒤 같은 줄로 돌아와야 한다** — 블록 안의 줄은 전부.
        for n, anchor in enumerate(anchors):
            if anchor is None:
                continue
            b = blocks[anchor["index"]]
            if b["line"] <= n <= b["lineEnd"]:
                back = anchor_to_line(blocks, anchor["index"], anchor["fraction"])
                if back != n:
                    raise SystemExit(f"::error::[{case['name']}] {n}줄 → {anchor} → {back}줄")
        # 순서가 원문 순서여야 웹뷰의 **문서 순서**와 맞는다.
        if [b["line"] for b in blocks] != sorted(b["line"] for b in blocks):
            raise SystemExit(f"::error::[{case['name']}] 블록이 원문 순서가 아니다")
        out.append({"name": case["name"], "text": text, "blocks": blocks, "anchors": anchors})
    if not any(c["blocks"] for c in out) or all(c["blocks"] for c in out):
        raise SystemExit("::error::블록이 있는 사례와 없는 사례가 둘 다 있어야 한다")
    return out


# ── 머리글로 건너뛰기 (345) ──────────────────────────────────────────────────────
#
# 노트의 머리글 목록 = **줄 지도의 `h1`~`h6` 블록** 그대로 (같은 것을 재는 곳을 둘 두지 않는다 — 줄 번호는 편집기 자리,
# 블록 순번은 읽기 화면 자리다). 보이는 이름은 그 줄의 **보이는 한 줄**(`preview_line.preview` — 목록 · 검색 결과와 같은 셈).

def headings(text: str) -> list[dict]:
    sys.path.insert(0, str(ROOT / "Tools" / "golden"))
    import preview_line as pl
    lines = text.replace("\r", "").split("\n")
    out = []
    for index, block in enumerate(line_map(text)):
        tag = block["tag"]
        if len(tag) == 2 and tag[0] == "h" and tag[1].isdigit():
            out.append({"level": int(tag[1]), "title": pl.preview(lines[block["line"]]),
                        "line": block["line"], "block": index})
    return out


def build_heading_cases() -> list[dict]:
    spec = json.loads(HEADING_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        text = "\n".join(case["lines"])
        got = headings(text)
        want = [[h["level"], h["title"], h["line"]] for h in got]
        if want != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 머리글: 뜻 {case['expect']!r} · 셈 {want!r}")
        out.append({"name": case["name"], "text": text, "headings": got})
    return out


# ── 첨부 셈 — 누가 무엇을 쓰나 (172 · 173 · 174) ──────────────────────────────
#
# **셈은 하나다.** 노트를 지울 때 같이 보낼 첨부(172) · 휴지통에서 영구 삭제할 때 같이 지울
# 첨부(173) · 설정의 안 쓰는 첨부(174)가 모두 이것을 부른다 (CLAUDE.md §1 — 재는 곳이 둘이면 갈린다).
#
# **의심스러우면 쓰는 것이다.** 잘못 남기면 용량이지만 잘못 치우면 사진이 깨진다.
#   - 폴더 **전체**의 노트를 본다 — 같은 폴더만 보던 것이 172 다.
#   - 표준 링크가 아니어도 **파일 이름이 본문에 있으면** 쓰는 것 (`![[a.png]]` · `<img src>` ·
#     머리말의 표지). 대소문자는 가리지 않는다 — 기기의 파일 시스템이 안 가린다.
#   - **못 읽은 노트**(아직 안 내려받음)가 하나라도 있으면 판정하지 않는다.
#   - 휴지통의 노트가 쓰는 것도 쓰는 것이다 — 되돌리면 같이 돌아와야 한다 (56).

def is_attachment_path(path: str) -> bool:
    parts = path.split("/")
    return not path.startswith(".trash/") and "assets" in parts[:-1]


def precise_refs(note_path: str, text: str) -> set[str]:
    refs = set()
    for link in extract_links(text):
        r = resolve(link["destination"], note_path)
        if r["kind"] == "relative" and file_extension(r["value"]) not in NOTE_EXTS:
            refs.add(r["value"])
    return refs


def mentions(text: str, path: str) -> bool:
    name = nfc(path.rsplit("/", 1)[-1]).lower()
    body = nfc(text).lower()
    return name in body or urllib.parse.quote(name).lower() in body


def uses(note_path: str, text: str, path: str) -> bool:
    return path in precise_refs(note_path, text) or mentions(text, path)


def original_of(path: str) -> str:
    return path[len(".trash/"):] if path.startswith(".trash/") else path


def unused_attachments(notes: dict, trashed: dict, files: set[str]):
    if any(text is None for text in notes.values()):
        return None
    everyone = {**notes, **{k: v for k, v in trashed.items() if v is not None}}
    result = []
    for path in sorted(files):
        if not is_attachment_path(path):
            continue
        used = any(uses(n, t, path) for n, t in everyone.items())
        # 휴지통 노트는 **원래 자리**로 되돌아가 거기서 링크를 푼다.
        used = used or any(path in precise_refs(original_of(n), t)
                           for n, t in trashed.items() if t is not None)
        if not used:
            result.append(path)
    return result


def trashing_with(note: str, notes: dict, trashed: dict, files: set[str]) -> list[str]:
    text = notes.get(note)
    if text is None:
        return []
    others = {n: t for n, t in notes.items() if n != note}
    if any(t is None for t in others.values()):
        return []
    everyone = {**others, **{k: v for k, v in trashed.items() if v is not None}}
    result = []
    for path in sorted(precise_refs(note, text)):
        if path not in files or path.startswith(".trash/"):
            continue
        if any(uses(n, t, path) for n, t in everyone.items()):
            continue
        if any(path in precise_refs(original_of(n), t) for n, t in trashed.items() if t is not None):
            continue
        result.append(path)
    return result


def purging_with(note: str, notes: dict, trashed: dict, files: set[str]) -> list[str]:
    text = trashed.get(note)
    if text is None or any(t is None for t in notes.values()):
        return []
    others = {n: t for n, t in trashed.items() if n != note and t is not None}
    result = []
    for path in sorted(precise_refs(note, text)):
        if path not in files or not path.startswith(".trash/"):
            continue
        if any(uses(n, t, path) or uses(original_of(n), t, original_of(path))
               for n, t in others.items()):
            continue
        # 살아 있는 노트가 **원래 자리**를 가리키는데 거기 파일이 없으면 — 이것이 그 파일이다.
        home = original_of(path)
        if home not in files and any(uses(n, t, home) for n, t in notes.items()):
            continue
        result.append(path)
    return result


def incoming_links(folder: str, notes: dict) -> int:
    """폴더 밖 노트가 이 폴더 안을 가리키는 링크 수 (168). 노트로 가는 링크도 센다."""
    folder = nfc(folder)
    if not folder:
        return 0
    inside = folder + "/"
    count = 0
    for path, text in notes.items():
        if text is None or path.startswith(inside):
            continue
        for link in extract_links(text):
            r = resolve(link["destination"], path)
            if r["kind"] == "relative" and r["value"].startswith(inside):
                count += 1
    return count


def backlinks(note: str, notes: dict) -> list:
    """이 노트를 가리키는 노트 (212) — 폴더 링크 셈(168)과 같은 해석(`extract_links` · `resolve`).
    자기 자신은 빼고, 여러 번 가리켜도 한 번. 못 읽은 노트는 뺀다. 코드 포인트 순 (Swift `ordered`)."""
    note = nfc(note)
    found = []
    for path, text in notes.items():
        if text is None or path == note:
            continue
        targets = [r["value"] for r in (resolve(link["destination"], path) for link in extract_links(text))
                   if r["kind"] == "relative"]
        if note in targets:
            found.append(path)
    return sorted(found)


def build_attachment_cases() -> list[dict]:
    spec = json.loads(ATTACHMENT_CASES.read_text(encoding="utf-8"))
    out = []

    def texts(raw: dict) -> dict:
        return {nfc(k): (None if v is None else "\n".join(v) if isinstance(v, list) else v)
                for k, v in raw.items()}

    for case in spec["cases"]:
        notes = texts(case.get("notes", {}))
        trashed = texts(case.get("trashed", {}))
        files = {nfc(f) for f in case.get("files", [])}
        entry = {"name": case["name"], "notes": notes, "trashed": trashed,
                 "files": sorted(files),
                 "unused": unused_attachments(notes, trashed, files)}
        if "delete" in case:
            entry["delete"] = nfc(case["delete"])
            entry["trashing"] = trashing_with(entry["delete"], notes, trashed, files)
        if "folder" in case:
            entry["folder"] = nfc(case["folder"])
            entry["incoming"] = incoming_links(entry["folder"], notes)
        if "backlinksOf" in case:
            entry["backlinksOf"] = nfc(case["backlinksOf"])
            entry["backlinks"] = backlinks(entry["backlinksOf"], notes)
        if "purge" in case:
            entry["purge"] = nfc(case["purge"])
            entry["purging"] = purging_with(entry["purge"], notes, trashed, files)
        for key in ("unused", "trashing", "purging", "incoming", "backlinks"):
            want = case.get("expect", {}).get(key, "없음")
            if want != "없음" and want != entry.get(key):
                # 사람이 적은 것은 **뜻**(이 사례가 무엇을 지키나)이고, 값은 위 셈이 낸다.
                # 둘이 다르면 셈이나 사례 중 하나가 틀렸다 — 여기서 멈춘다.
                raise SystemExit(f"::error::[{case['name']}] {key}: 뜻 {want} · 셈 {entry.get(key)}")
        out.append(entry)

    # **옛 규칙이 걸리는 것을 본다** (빌드 56 까지 — 같은 폴더의 노트만 봤다). 무는 것을 못 본
    # 심판은 통과해도 아무 말을 안 한 것이다 (marker_focus.py 와 같은 까닭).
    def old_rule(note, notes, files):
        text = notes.get(note)
        if text is None:
            return []
        folder = directory_of(note)
        mine = [p for p in sorted(precise_refs(note, text)) if p in files]
        used = set()
        for n, t in notes.items():
            if n != note and t is not None and directory_of(n) == folder:
                used |= precise_refs(n, t)
        return [p for p in mine if p not in used]

    bitten = [c["name"] for c in out if "delete" in c
              and old_rule(c["delete"], c["notes"], set(c["files"])) != c["trashing"]]
    if not bitten:
        raise SystemExit("::error::옛 규칙(같은 폴더만)이 한 사례에도 안 걸렸다 — 172 를 표현 못 하는 사례들이다")
    return out


# ── 노트를 옮길 때 같이 옮길 첨부 (291) · 휴지통의 폴더 (292) ─────────────────────
#
# 291 — 고르는 셈은 지울 때 같이 보낼 첨부(`trashing_with`)와 같다: 이 노트만 쓰는 것 가운데 `assets/` 안의 것을 새 폴더 `assets/` 로.
# 이미 거기 있으면 그대로. 같은 이름이 있으면 `이름-2.png` (빈칸으로 비키지 않는다 · 금고의 다른 이름과도 안 겹치게 — 178).
# 292 — 휴지통 것마다 원래 자리의 폴더를 바깥부터 살펴 **처음으로 없는 폴더**에 묶는다. 폴더째 영구 삭제는 `purging_with` 를 폴더에 편 것.


def moving_with(note: str, folder: str, notes: dict, trashed: dict, files: set) -> dict:
    assets = "assets" if not folder else nfc(folder) + "/assets"
    taken_paths = {nfc(f).lower() for f in files}
    taken_names = {nfc(f.rsplit("/", 1)[-1]).lower() for f in files}
    out = {}
    for path in trashing_with(note, notes, trashed, files):
        if not is_attachment_path(path) or directory_of(path) == assets:
            continue
        name = path.rsplit("/", 1)[-1]
        candidate = assets + "/" + name
        if candidate.lower() in taken_paths:
            dot = name.rfind(".")
            stem, ext = (name[:dot], name[dot:]) if dot > 0 else (name, "")
            number = 2
            while True:
                candidate = f"{assets}/{stem}-{number}{ext}"
                number += 1
                if candidate.lower() not in taken_paths and candidate.rsplit("/", 1)[-1].lower() not in taken_names:
                    break
        taken_paths.add(candidate.lower())
        taken_names.add(candidate.rsplit("/", 1)[-1].lower())
        out[path] = candidate
    return out


def build_move_attachment_cases() -> list[dict]:
    """291 — ① 뜻(사람이 적은 옮길 표)과 셈이 같고 ② 옮긴 뒤 **cmark 가 읽은 링크마다** 같은 파일(옮겼으면 새 자리)을 가리키며
    ③ 옮긴 파일의 새 자리가 다른 파일과 안 겹치고 ④ 옛 규칙(링크만 고침)이면 옛 폴더를 지웠을 때 깨질 링크가 적어도 한 사례에 있다."""
    spec = json.loads(MOVE_ATTACHMENT_CASES.read_text(encoding="utf-8"))
    out = []
    bitten = False

    def texts(raw: dict) -> dict:
        return {nfc(k): (None if v is None else "\n".join(v) if isinstance(v, list) else v) for k, v in raw.items()}

    for case in spec["cases"]:
        name = case["name"]
        notes, trashed = texts(case.get("notes", {})), texts(case.get("trashed", {}))
        files = {nfc(f) for f in case.get("files", [])}
        note, folder = nfc(case["note"]), nfc(case["folder"])
        moves = moving_with(note, folder, notes, trashed, files)
        if "expect" in case and {nfc(k): nfc(v) for k, v in case["expect"].items()} != moves:
            raise SystemExit(f"::error::[{name}] 옮길 표: 뜻 {case['expect']} · 셈 {moves}")
        dests = [d.lower() for d in moves.values()]
        if len(set(dests)) != len(dests) or any(d in {f.lower() for f in files} for d in dests):
            raise SystemExit(f"::error::[{name}] 옮길 자리가 겹친다")
        text = notes[note]
        new_note = (folder + "/" if folder else "") + note.rsplit("/", 1)[-1]
        rebased = rebase_links(text, directory_of(note), folder, moves) if directory_of(note) != folder else text
        before, after = _cmark_targets(text, note), _cmark_targets(rebased, new_note)
        if len(before) != len(after):
            raise SystemExit(f"::error::[{name}] 링크 수가 달라졌다")
        for b, a in zip(before, after):
            if b is not None and a != moves.get(b, b):
                raise SystemExit(f"::error::[{name}] {b} 는 {moves.get(b, b)} 를 가리켜야 하는데 {a}")
        old_folder = directory_of(note)
        if old_folder and any(b and b.startswith(old_folder + "/assets/") and b in moves for b in before):
            bitten = True   # 옛 규칙이면 옛 폴더를 지울 때 이 링크가 깨진다
        out.append({"name": name, "notes": notes, "trashed": trashed, "files": sorted(files),
                    "note": note, "folder": folder, "moves": moves, "text": text, "rebased": rebased})
    if not bitten:
        raise SystemExit("::error::옛 규칙(링크만 고침)이 한 사례에도 안 걸렸다 — 291 을 표현 못 하는 사례들이다")
    return out


def trash_ancestors(path: str) -> list:
    parts = nfc(original_of(path)).split("/")[:-1]
    return ["/".join(parts[:i + 1]) for i in range(len(parts)) if parts[i]]


def trash_group(trashed: list, existing: set) -> dict:
    existing = {nfc(e) for e in existing}
    folders, loose = {}, []
    for path in trashed:
        missing = next((a for a in trash_ancestors(path) if a not in existing), None)
        if missing is None:
            loose.append(path)
        else:
            folders.setdefault(missing, []).append(path)
    return {"folders": [{"folder": k, "paths": sorted(v)} for k, v in sorted(folders.items())],
            "loose": sorted(loose)}


def purging_folder_with(folder: str, notes: dict, trashed: dict, files: set) -> list:
    inside = ".trash/" + nfc(folder) + "/"
    group_notes = [n for n in trashed if n.startswith(inside)]
    group_files = [f for f in files if f.startswith(inside) and file_extension(f) not in NOTE_EXTS]
    if any(t is None for t in notes.values()):
        return sorted(group_notes)
    others = {n: t for n, t in trashed.items() if not n.startswith(inside) and t is not None}
    keep = []
    for path in group_files:
        home = original_of(path)
        if any(uses(n, t, path) or uses(original_of(n), t, home) for n, t in others.items()):
            continue
        if home not in files and any(uses(n, t, home) for n, t in notes.items() if t is not None):
            continue
        keep.append(path)
    return sorted(group_notes + keep)


IMAGE_MAX_SIDE, IMAGE_MIN_SHORT, IMAGE_HARD_MAX = 2048.0, 1024.0, 8192.0


def image_fit_long_side(width: float, height: float) -> float:
    """299 — 사진을 줄일 때의 긴 변. 긴 변 2048 로 줄였을 때 짧은 변이 1024 아래면 짧은 변 1024(원본이 작으면 원본)를 지킨다.
    긴 변은 8192 까지. 작은 사진은 키우지 않는다. Swift `ImageFit.longSide` 와 같다."""
    long, short = max(width, height), min(width, height)
    if long <= 0 or short <= 0:
        return IMAGE_MAX_SIDE
    if long <= IMAGE_MAX_SIDE:
        return float(long)
    if short * IMAGE_MAX_SIDE / long >= IMAGE_MIN_SHORT:
        return IMAGE_MAX_SIDE
    kept = min(short, IMAGE_MIN_SHORT)
    return float(math.floor(min(long * kept / short, IMAGE_HARD_MAX, long)))


def build_image_fit_cases() -> list:
    """299 — 뜻과 셈이 같고, 긴 변은 원본 · 8192 를 넘지 않으며, 짧은 변은 min(원본 짧은 변, 1024) 아래로 안 떨어진다."""
    spec = json.loads(IMAGE_FIT_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        w, h = case["width"], case["height"]
        got = image_fit_long_side(w, h)
        if "expect" in case and got != case["expect"]:
            raise SystemExit(f"::error::[{case['name']}] 긴 변: 뜻 {case['expect']} · 셈 {got}")
        long, short = max(w, h), min(w, h)
        if long > 0 and short > 0:
            if got > max(long, IMAGE_MAX_SIDE) or got > IMAGE_HARD_MAX:
                raise SystemExit(f"::error::[{case['name']}] 긴 변이 원본 · 8192 를 넘는다: {got}")
            short_after = short * got / long
            if got < IMAGE_HARD_MAX and short_after + 1 < min(short, IMAGE_MIN_SHORT):
                raise SystemExit(f"::error::[{case['name']}] 짧은 변이 {short_after:.0f} 로 떨어진다")
        out.append({"name": case["name"], "width": w, "height": h, "longSide": got})
    return out



def build_note_map_cases() -> dict:
    """329 · 330 — 노트 지도. 낱말 꼴(노트 하나) · 키워드 · 기간 순위 · 이웃 · 노트 목록 · 머리말 날짜 · 관계도 자리.
    뜻(`expectKeywords` · `expectOrder`)을 적은 사례는 셈과 맞는지 본다."""
    sys.path.insert(0, str(ROOT / "Tools" / "golden"))
    import note_map as nm
    spec = json.loads(NOTE_MAP_CASES.read_text(encoding="utf-8"))

    def terms_of(text):
        return nm.terms(text, context_roles, split_front_matter)

    def context_of(text):
        return nm.context(text, context_roles, split_front_matter)

    term_cases = [{"name": c["name"], "text": c["text"], "terms": terms_of(c["text"]), "context": context_of(c["text"])}
                  for c in spec["terms"]]
    folders = []
    for case in spec["folders"]:
        rows = [{"path": n["path"], "day": n["day"], "terms": terms_of(n["text"]), "context": context_of(n["text"])}
                for n in case["notes"]]
        model = nm.Model(rows, case["hidden"])
        keywords = sorted(model.df)
        people = sorted(model.people)
        if "expectPeople" in case and people != case["expectPeople"]:
            raise SystemExit(f"::error::[{case['name']}] 노트 지도 사람: 뜻 {case['expectPeople']} · 셈 {people}")
        for word in case.get("expectAbsent", []):
            if word in model.df:
                raise SystemExit(f"::error::[{case['name']}] 노트 지도 — 키워드가 아니어야 하는 말이 섰다: {word}")
        if "expectKeywords" in case and keywords != case["expectKeywords"]:
            raise SystemExit(f"::error::[{case['name']}] 노트 지도 키워드: 뜻 {case['expectKeywords']} · 셈 {keywords}")
        overviews = [dict(model.overview(case["today"], d, by), days=d, by=by)
                     for d in case["days"] for by in ("count", "score")]
        first = case["days"][0]
        order = [e["keyword"] for e in overviews[0]["entries"]]
        if "expectScoreOrder" in case:
            got = [e["keyword"] for e in overviews[1]["entries"]]
            if got != case["expectScoreOrder"]:
                raise SystemExit(f"::error::[{case['name']}] 노트 지도 두드러진 순: 뜻 {case['expectScoreOrder']} · 셈 {got}")
        if "expectOrder" in case and order != case["expectOrder"]:
            raise SystemExit(f"::error::[{case['name']}] 노트 지도 차례: 뜻 {case['expectOrder']} · 셈 {order}")
        for ov in overviews:
            counts = [e["count"] for e in ov["entries"]]
            if ov["by"] == "count" and counts != sorted(counts, reverse=True):
                raise SystemExit(f"::error::[{case['name']}] 많이 쓴 순인데 노트 수가 들쭉날쭉: {counts}")
            for e in ov["entries"]:
                if e["count"] > ov["notes"] or (e["mark"] and not ov["previousNotes"]):
                    raise SystemExit(f"::error::[{case['name']}] 노트 지도가 앞뒤가 안 맞는다: {e}")
        centers = case.get("centers", order[:3])
        neighbors = [{"center": c, "days": first, "neighbors": model.neighbors(c, case["today"], first),
                      "statuses": model.statuses(c, case["today"], first)} for c in centers]
        pairs = case.get("pairs", [[c, None] for c in order[:2]])
        paths = [{"keyword": k, "also": a, "days": first, "paths": model.note_paths(k, a, case["today"], first)}
                 for k, a in pairs]
        folders.append({"name": case["name"], "today": case["today"], "hidden": case["hidden"], "notes": [
            {"path": n["path"], "day": n["day"], "text": n["text"]} for n in case["notes"]],
            "keywords": keywords, "people": people, "overviews": overviews, "neighbors": neighbors, "paths": paths})
    created = [{"text": c, "day": nm.created_day(c)} for c in spec["created"]]
    layout = [{"count": n, "points": nm.layout(n)} for n in spec["layout"]]
    return {"terms": term_cases, "folders": folders, "created": created, "layout": layout}

def build_note_stats_cases() -> list:
    """315 — 뜻과 셈이 같고, 공백 뺀 글자 ≤ 글자 · 끝낸 일 ≤ 할 일 · 문단 ≤ 줄. 뒤섞기는 random() 만 쓴다."""
    sys.path.insert(0, str(ROOT / "Tools" / "golden"))
    import note_stats as ns
    import random
    spec = json.loads(NOTE_STATS_CASES.read_text(encoding="utf-8"))
    texts = [(c["name"], c["text"], c.get("expect")) for c in spec["cases"]]
    fuzz = spec["fuzz"]
    rng = random.Random(fuzz["seed"])
    pieces = fuzz["pieces"]
    for k in range(fuzz["count"]):
        rows = []
        for _ in range(1 + int(rng.random() * fuzz["maxLines"])):
            n = int(rng.random() * 4)
            rows.append("".join(pieces[int(rng.random() * len(pieces))] for _ in range(n)))
        texts.append((f"뒤섞기 {k + 1:03d}", "\n".join(rows), None))
    out = []
    for name, text, expect in texts:
        got = ns.stats(text)
        if expect is not None and got != expect:
            raise SystemExit(f"::error::[{name}] 노트 통계: 뜻 {expect} · 셈 {got}")
        if got["charactersNoSpaces"] > got["characters"] or got["tasksDone"] > got["tasks"] \
                or got["paragraphs"] > got["lines"]:
            raise SystemExit(f"::error::[{name}] 노트 통계가 앞뒤가 안 맞는다: {got}")
        out.append({"name": name, "text": text, "stats": got})
    return out


def build_trash_group_cases() -> dict:
    """292 — 묶기: 뜻과 셈이 같고, 모든 휴지통 것이 한 번씩(폴더 하나 또는 낱개) 나오며, 폴더 줄의 원래 폴더는 지금 없다.
    폴더째 영구 삭제: 뜻과 셈이 같고, 지우는 것은 모두 그 폴더 안이다."""
    spec = json.loads(TRASH_GROUP_CASES.read_text(encoding="utf-8"))
    groups, purges = [], []
    for case in spec["groups"]:
        trashed = [nfc(p) for p in case["trashed"]]
        existing = {nfc(e) for e in case["existing"]}
        candidates = sorted({a for p in trashed for a in trash_ancestors(p)})
        got = trash_group(trashed, existing & set(candidates))
        if "expect" in case and case["expect"] != got:
            raise SystemExit(f"::error::[{case['name']}] 묶기: 뜻 {case['expect']} · 셈 {got}")
        seen = [p for f in got["folders"] for p in f["paths"]] + got["loose"]
        if sorted(seen) != sorted(trashed):
            raise SystemExit(f"::error::[{case['name']}] 빠지거나 두 번 나온 것이 있다")
        if any(f["folder"] in existing for f in got["folders"]):
            raise SystemExit(f"::error::[{case['name']}] 있는 폴더를 지운 폴더로 묶었다")
        groups.append({"name": case["name"], "trashed": trashed, "existing": sorted(existing),
                       "candidates": candidates, "folders": got["folders"], "loose": got["loose"]})

    def texts(raw: dict) -> dict:
        return {nfc(k): (None if v is None else "\n".join(v) if isinstance(v, list) else v) for k, v in raw.items()}

    for case in spec["purges"]:
        notes, trashed = texts(case.get("notes", {})), texts(case.get("trashed", {}))
        files = {nfc(f) for f in case["files"]}
        got = purging_folder_with(case["folder"], notes, trashed, files)
        if "expect" in case and sorted(nfc(x) for x in case["expect"]) != got:
            raise SystemExit(f"::error::[{case['name']}] 폴더째 영구 삭제: 뜻 {case['expect']} · 셈 {got}")
        if any(not p.startswith(".trash/" + nfc(case["folder"]) + "/") for p in got):
            raise SystemExit(f"::error::[{case['name']}] 폴더 밖 것을 지운다")
        purges.append({"name": case["name"], "folder": nfc(case["folder"]), "notes": notes, "trashed": trashed,
                       "files": sorted(files), "purging": got})
    return {"groups": groups, "purges": purges}


# ── 폴더 이름을 바꿀 때 링크를 따라 고친다 (179) ────────────────────────────────
#
# 폴더 `old` 가 `new` 가 된다. 노트 하나의 링크 가운데 **old 안을 가리키던 것**만 new 안으로 옮겨 적는다.
# 노트 자신이 old 안에 있었으면 노트의 자리도 new 로 옮긴 뒤 상대 링크를 다시 계산한다 —
# 안에서 안을 가리키던 `x.png` 는 그대로 남고, 안에서 `../old/x.png` 로 돌아 들어오던 것은 고쳐진다.
# 바깥 주소 · 폴더 밖 · 다른 폴더를 가리키는 링크는 손대지 않는다 (옮기기 T1 과 같은 규칙으로 적는다).
# 204 — 폴더를 **다른 폴더 안으로** 옮길 때도 같은 셈이다. 안의 노트가 바깥을 가리키는 링크는 새 자리에서
# 같은 파일에 닿지 않을 때만 다시 계산한다 (이름만 바꾸면 깊이가 같아 늘 닿는다).

def retarget_one(raw: str, note_old: str, note_new: str, old: str, new: str):
    wrapped = len(raw) >= 2 and raw.startswith("<") and raw.endswith(">")
    inner = raw[1:-1] if wrapped else raw
    target, anchor = split_anchor(inner)   # 297
    got = resolve(target, note_old)
    if got["kind"] != "relative":
        return raw
    if got["value"].startswith(old + "/"):
        moved = new + got["value"][len(old):]
    elif note_old != note_new:
        # 204 — 폴더를 다른 폴더 안으로 옮기면 안의 노트의 깊이가 바뀐다. 바깥을 가리키는 링크가
        # 새 자리에서도 같은 파일에 닿으면 그대로, 아니면 다시 계산한다.
        again = resolve(target, note_new)
        if again["kind"] == "relative" and again["value"] == got["value"]:
            return raw
        moved = got["value"]
    else:
        return raw
    link = relative_link(directory_of(note_new), moved) + anchor
    if link == inner:
        return raw
    return "<" + link + ">" if (wrapped or " " in link) else link


def retarget_links(text: str, note_path: str, old: str, new: str) -> dict:
    old, new, note_path = nfc(old), nfc(new), nfc(note_path)
    if not old or old == new or "](" not in text:
        return {"text": text, "fixed": 0}
    note_new = new + note_path[len(old):] if note_path.startswith(old + "/") else note_path
    out = []
    cursor = 0
    fixed = 0
    while True:
        bracket = text.find("](", cursor)
        if bracket < 0:
            break
        out.append(text[cursor:bracket + 2])
        cursor = bracket + 2
        piece = read_destination(text, cursor)
        if piece is None:
            continue
        raw, end = piece
        rewritten = retarget_one(raw, note_path, note_new, old, new)
        if rewritten != raw:
            fixed += 1
        out.append(rewritten)
        out.append(text[end])
        cursor = end + 1
    out.append(text[cursor:])
    return {"text": "".join(out), "fixed": fixed}


def build_retarget_cases() -> list[dict]:
    spec = json.loads(RETARGET_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        got = retarget_links(case["text"], case["note"], case["old"], case["new"])
        want = case.get("expectFixed")
        if want is not None and want != got["fixed"]:
            raise SystemExit(f"::error::[{case['name']}] 고친 수: 뜻 {want} · 셈 {got['fixed']}")
        # **고친 링크는 새 자리의 같은 파일에 닿는다** — 폴더 이름만 바뀌었다.
        note_new = (nfc(case["new"]) + nfc(case["note"])[len(nfc(case["old"])):]
                    if nfc(case["note"]).startswith(nfc(case["old"]) + "/") else nfc(case["note"]))
        for before, after in zip(extract_links(case["text"]), extract_links(got["text"])):
            was = resolve(before["destination"], case["note"])
            now = resolve(after["destination"], note_new)
            if was["kind"] == "relative":
                # 옛 폴더 안이면 새 자리로, 아니면 **같은 파일** — 안의 노트가 옮겨 가도 (204).
                expected = (nfc(case["new"]) + was["value"][len(nfc(case["old"])):]
                            if was["value"].startswith(nfc(case["old"]) + "/") else was["value"])
                if now.get("value") != expected:
                    raise SystemExit(f"::error::[{case['name']}] {before} → {after} 가 {expected} 에 안 닿는다")
        out.append({"name": case["name"], "text": case["text"], "note": case["note"],
                    "old": case["old"], "new": case["new"],
                    "retargeted": got["text"], "fixed": got["fixed"]})
    return out


# ── 편집 도구 띠 — 굵게 · 기울임 · 취소선 · 인용 · 표 (T13 1차) ────────────────
#
# **스위프트와 따로 구현한다.** 같은 규칙을 두 번 적어 서로를 잡게 하는 것이 이 심판의
# 전부다 — 한쪽만 있으면 테스트가 버그를 승인한다 (CLAUDE.md §2).
# 게다가 결과가 **정말 그 마크다운이 되는지**는 markdown-it 이 한 번 더 본다.

WRAPS = {"bold": "**", "italic": "*", "strikethrough": "~~", "code": "`", "highlight": "=="}
WRAP_TAG = {"bold": "strong", "italic": "em", "strikethrough": "s", "code": "code", "highlight": "s"}
WRAP_WIDTH = {"bold": 2, "italic": 1, "strikethrough": 2, "code": 1, "highlight": 2}


def to_units(text: str) -> list[int]:
    raw = text.encode("utf-16-le")
    return [int.from_bytes(raw[i:i + 2], "little") for i in range(0, len(raw), 2)]


def from_units(units: list[int]) -> str:
    return b"".join(u.to_bytes(2, "little") for u in units).decode("utf-16-le")


def u16len(text: str) -> int:
    return len(text.encode("utf-16-le")) // 2


def scan_wrap(op: str, units: list[int], start: int, length: int) -> dict:
    """양옆의 표시 개수를 센다. `toggle_wrap` 과 `active_at` 이 같이 쓴다."""
    mark = to_units(WRAPS[op])[0]
    need = WRAP_WIDTH[op]
    blanks = {0x20, 0x09, 0x0A}

    begin = max(0, min(start, len(units)))
    finish = max(begin, min(start + length, len(units)))
    while begin < finish and units[begin] == mark:
        begin += 1
    while finish > begin and units[finish - 1] == mark:
        finish -= 1
    while begin < finish and units[begin] in blanks:
        begin += 1
    while finish > begin and units[finish - 1] in blanks:
        finish -= 1

    left = 0
    while begin - left - 1 >= 0 and units[begin - left - 1] == mark:
        left += 1
    right = 0
    while finish + right < len(units) and units[finish + right] == mark:
        right += 1

    both = min(left, right)
    is_on = (both % 2 == 1) if op == "italic" else (both >= need)
    return {"from": begin, "to": finish, "left": left, "right": right, "on": is_on}


ASCII_PUNCT = set("!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~")


def _is_space(ch) -> bool:
    """글 끝 · 첫머리(`None`)도 빈칸 (CommonMark) — Swift `Emphasis.isSpace`."""
    if ch is None:
        return True
    return ch in " \t\n\r\x0c" or unicodedata.category(ch) == "Zs"


def _is_punct(ch) -> bool:
    """아스키 문장부호 + 유니코드 `P*` — Swift `Emphasis.isPunctuation`."""
    if ch is None:
        return False
    if ord(ch) < 128:
        return ch in ASCII_PUNCT
    return unicodedata.category(ch).startswith("P")


def _scalar_before(units: list[int], i: int):
    """`i` 바로 앞 글자(대리쌍은 하나로). 없으면 `None`."""
    if i <= 0:
        return None
    low = units[i - 1]
    if 0xDC00 <= low <= 0xDFFF and i >= 2 and 0xD800 <= units[i - 2] <= 0xDBFF:
        return from_units(units[i - 2:i])
    return "\ufffd" if 0xD800 <= low <= 0xDFFF else from_units([low])   # 짝 없는 대리 글자 — Swift 와 같게


def _scalar_after(units: list[int], i: int):
    """`i` 자리 글자(대리쌍은 하나로). 없으면 `None`."""
    if i >= len(units):
        return None
    high = units[i]
    if 0xD800 <= high <= 0xDBFF and i + 1 < len(units) and 0xDC00 <= units[i + 1] <= 0xDFFF:
        return from_units(units[i:i + 2])
    return "\ufffd" if 0xD800 <= high <= 0xDFFF else from_units([high])


def _can_open(before, after) -> bool:
    """왼쪽 기댐 (`*` `~` `=` — `_` 은 이 도구에 없다)."""
    if _is_space(after):
        return False
    if not _is_punct(after):
        return True
    return _is_space(before) or _is_punct(before)


def _can_close(before, after) -> bool:
    """오른쪽 기댐."""
    if _is_space(before):
        return False
    if not _is_punct(before):
        return True
    return _is_space(after) or _is_punct(after)


def enclosing_wrap(op: str, units: list[int], begin: int, finish: int):
    """**355 — 커서를 감싸는 표시.** 그 줄의 표시 뭉치를 **첫머리부터 짝지어 나가서**, 커서(고른 글)를 품은 가장 안쪽 짝을 찾는다.
    가장 가까운 표시만 보면 `` `a` 와 `b` `` 의 `와` · `**가**와**나**` 의 `와` 처럼 **이미 앞과 짝지어 닫힌 표시**를 여는 표시로
    잘못 읽었다 (빌드 170 검토). 코드(`` ` ``)는 길이가 같은 뭉치끼리 왼쪽부터 짝짓는다(그 사이는 글자). 나머지는 읽기 화면과
    같은 CommonMark 여닫기 — 닫을 수 있는 뭉치는 가장 최근의 여는 뭉치와 짝짓고, 아니면 열 수 있을 때 여는 뭉치로 쌓는다.
    돌려주는 것: (왼 뭉치 시작, 왼 개수, 오른 뭉치 시작, 오른 개수) 또는 `None`. Swift `Formatting.enclosing`."""
    mark = to_units(WRAPS[op])[0]
    newline = 0x0A
    line_start = begin
    while line_start > 0 and units[line_start - 1] != newline:
        line_start -= 1
    line_end = finish
    while line_end < len(units) and units[line_end] != newline:
        line_end += 1
    runs = []
    k = line_start
    while k < line_end:
        if units[k] != mark:
            k += 1
            continue
        run_start = k
        while k < line_end and units[k] == mark:
            k += 1
        runs.append((run_start, k - run_start))
    pairs = []
    if op == "code":
        used = 0
        while used < len(runs):
            start_a, count_a = runs[used]
            partner = next((b for b in range(used + 1, len(runs)) if runs[b][1] == count_a), None)
            if partner is None:
                used += 1
                continue
            pairs.append((runs[used], runs[partner]))
            used = partner + 1
    else:
        stack = []
        for run_start, count in runs:
            run_end = run_start + count
            before, after = _scalar_before(units, run_start), _scalar_after(units, run_end)
            if _can_close(before, after) and stack:
                pairs.append((stack.pop(), (run_start, count)))
            elif _can_open(before, after):
                stack.append((run_start, count))
    best = None
    for (ls, n), (rs, m) in pairs:
        if ls + n <= begin and rs >= finish and (best is None or ls > best[0]):
            best = (ls, n, rs, m)
    return best


def wrap_state(op: str, units: list[int], start: int, length: int) -> dict:
    """**판정과 누르기가 함께 쓰는 하나** (128 · 355). 양옆에 붙은 표시로 먼저 보고, 하나도 없으면 감싸는 표시를 본다."""
    scan = scan_wrap(op, units, start, length)
    scan["enclosing"] = None
    if not scan["on"] and (scan["left"] == 0 or scan["right"] == 0):
        found = enclosing_wrap(op, units, scan["from"], scan["to"])
        if found:
            _, n, _, m = found
            both = min(n, m)
            on = (n == m) if op == "code" else ((both % 2 == 1) if op == "italic" else (both >= WRAP_WIDTH[op]))
            if on:
                scan["enclosing"] = found
                scan["on"] = True
    return scan


def active_at(text: str, start: int, length: int) -> dict:
    """커서 자리에 **지금 걸려 있는 표시** (128). 도구 띠의 눌린 모습이 이것이다."""
    units = to_units(text)
    active = {op: wrap_state(op, units, start, length)["on"] for op in WRAPS}
    begin, finish = line_range(units, start, length)
    first = from_units(units[begin:finish]).split("\n")[0]
    active["quote"] = first.lstrip(" \t").startswith(">")
    return active


def toggle_wrap(op: str, text: str, start: int, length: int) -> dict:
    """표시의 **개수를 센다** — 별 하나는 기울임, 둘은 굵게, 셋은 둘 다.

    굵게는 둘 이상이면 걸린 것, 기울임은 개수가 홀수면 걸린 것이다. 그래야
    `***글***` 에서 기울임만 풀어 `**글**` 이 되고 다시 걸면 제자리로 돌아온다.
    """
    units = to_units(text)
    mark = to_units(WRAPS[op])[0]
    need = WRAP_WIDTH[op]
    scan = wrap_state(op, units, start, length)
    if scan["enclosing"]:
        # 355 — 커서를 감싼 표시를 걷는다. 코드는 뭉치째, 나머지는 `need` 개씩. 고른 자리는 그대로(왼쪽에서 뺀 만큼 당긴다).
        left_start, n, right_start, m = scan["enclosing"]
        cut_left = n if op == "code" else need
        cut_right = m if op == "code" else need
        middle = from_units(units[left_start + n:right_start])
        one = from_units([mark])
        piece = one * (n - cut_left) + middle + one * (m - cut_right)
        # 커서만 있으면 그 자리 그대로. 글을 골랐으면 **풀린 글 전체**를 고른다 — 무엇이 풀렸는지 보이고, 다시 누르면 제자리로 돌아온다.
        if length == 0:
            return {"start": left_start, "length": (right_start + m) - left_start, "text": piece,
                    "selectionStart": start - cut_left, "selectionLength": 0}
        return {"start": left_start, "length": (right_start + m) - left_start, "text": piece,
                "selectionStart": left_start + (n - cut_left), "selectionLength": u16len(middle)}
    begin, finish = scan["from"], scan["to"]
    left, right, is_on = scan["left"], scan["right"], scan["on"]
    new_left = max(0, left - need if is_on else left + need)
    new_right = max(0, right - need if is_on else right + need)

    inner = from_units(units[begin:finish])
    one = from_units([mark])
    piece = one * new_left + inner + one * new_right
    edit_start = begin - left
    edit_length = (finish + right) - edit_start
    return {"start": edit_start, "length": edit_length, "text": piece,
            "selectionStart": edit_start + new_left, "selectionLength": u16len(inner)}


def line_range(units: list[int], start: int, length: int) -> tuple[int, int]:
    newline = to_units("\n")[0]
    begin = max(0, min(start, len(units)))
    finish = max(begin, min(start + length, len(units)))
    while begin > 0 and units[begin - 1] != newline:
        begin -= 1
    while finish < len(units) and units[finish] != newline:
        finish += 1
    if finish > begin and length > 0 and units[finish - 1] == newline:
        finish -= 1
    return begin, finish


def toggle_code(text: str, start: int, length: int) -> dict:
    """코드 단추 (166) — 한 줄 안이면 역따옴표, 여러 줄이면 울타리, 빈 줄에 커서만이면
    울타리를 세우고 가운데에 커서."""
    units = to_units(text)
    newline = to_units("\n")[0]
    begin = max(0, min(start, len(units)))
    finish = max(begin, min(start + length, len(units)))
    spans_lines = newline in units[begin:finish]
    l_begin, l_end = line_range(units, start, 0)
    line_blank = not from_units(units[l_begin:l_end]).strip()
    fence = "```"
    if length == 0 and line_blank:
        return {"start": l_begin, "length": l_end - l_begin, "text": fence + "\n\n" + fence,
                "selectionStart": l_begin + 4, "selectionLength": 0}
    if not spans_lines:
        return toggle_wrap("code", text, start, length)
    b_begin, b_end = line_range(units, start, length)
    lines = from_units(units[b_begin:b_end]).split("\n")
    opens = lines[0].strip().startswith(fence)
    closes = len(lines) >= 2 and lines[-1].strip() == fence
    if opens and closes:
        inner = "\n".join(lines[1:-1])
        return {"start": b_begin, "length": b_end - b_begin, "text": inner,
                "selectionStart": b_begin, "selectionLength": u16len(inner)}
    # 울타리 안쪽만 골랐다 — 위아래 줄이 울타리면 그 둘을 걷어낸다.
    if b_begin >= 1 and b_end < len(units):
        above_start = b_begin - 1
        while above_start > 0 and units[above_start - 1] != newline:
            above_start -= 1
        below_end = b_end + 1
        while below_end < len(units) and units[below_end] != newline:
            below_end += 1
        above = from_units(units[above_start:b_begin - 1]).strip()
        below = from_units(units[b_end + 1:below_end]).strip()
        if above.startswith(fence) and below == fence:
            inner = from_units(units[b_begin:b_end])
            return {"start": above_start, "length": below_end - above_start, "text": inner,
                    "selectionStart": above_start, "selectionLength": u16len(inner)}
    body = from_units(units[b_begin:b_end])
    return {"start": b_begin, "length": b_end - b_begin, "text": fence + "\n" + body + "\n" + fence,
            "selectionStart": b_begin + 4, "selectionLength": u16len(body)}


def unquote(line: str) -> str:
    lead = line[:len(line) - len(line.lstrip(" \t"))]
    rest = line[len(lead):]
    if not rest.startswith(">"):
        return line
    rest = rest[1:]
    if rest.startswith(" "):
        rest = rest[1:]
    return lead + rest


def toggle_quote(text: str, start: int, length: int) -> dict:
    units = to_units(text)
    begin, finish = line_range(units, start, length)
    lines = from_units(units[begin:finish]).split("\n")
    meaningful = [line for line in lines if line.strip()]
    all_quoted = bool(meaningful) and all(line.strip().startswith(">") for line in meaningful)

    def quoted(line: str) -> str:
        if not line.strip():
            return ">"
        # 이미 인용인 줄에 또 걸지 않는다 — `> > 첫 줄` 이 되면 인용 속 인용이다.
        return line if line.lstrip(" \t").startswith(">") else "> " + line

    changed = [unquote(line) if all_quoted else quoted(line) for line in lines]
    joined = "\n".join(changed)
    return {"start": begin, "length": finish - begin, "text": joined,
            "selectionStart": begin, "selectionLength": u16len(joined)}


def make_table(text: str, start: int, rows: int = 3, columns: int = 3, header: str = "제목") -> dict:
    """`header` — 머리 칸의 말. 앱이 앱 언어로 넘긴다 (222 — 영어에서 `제목 1` 이 파일에 들어갔다)."""
    units = to_units(text)
    begin, finish = line_range(units, start, 0)
    current = from_units(units[begin:finish])
    empty_line = not current.strip()

    word = header
    header = "| " + " | ".join(f"{word} {n}" for n in range(1, columns + 1)) + " |"
    rule = "| " + " | ".join(["---"] * columns) + " |"
    body = ["|" + "  |" * columns] * max(1, rows - 1)
    table = "\n".join([header, rule] + body)

    insert_at = begin if empty_line else finish
    before = "" if empty_line else "\n\n"
    after = "\n" if insert_at >= len(units) else "\n\n"
    piece = before + table + after
    lead = u16len(before + "| ")
    return {"start": insert_at, "length": 0, "text": piece,
            "selectionStart": insert_at + lead, "selectionLength": u16len(f"{word} 1")}


def apply_edit(text: str, edit: dict) -> str:
    units = to_units(text)
    head = units[:edit["start"]]
    tail = units[edit["start"] + edit["length"]:]
    return from_units(head) + edit["text"] + from_units(tail)


def check_with_markdown(op: str, applied: str, edit: dict) -> None:
    """**결과가 정말 그 마크다운인가.** 우리 규칙이 맞다고 우기지 않고 파서에게 묻는다."""
    md = make_parser()
    # 형광펜(343)은 표준 마크다운에 없어 심판을 따로 부른다 — `mark_html` (`<s>` 가 곧 형광펜).
    html = mark_html(applied) if op == "highlight" else md.render(applied)
    # **건 것만 본다.** 푸는 쪽은 표시가 사라지는 것이 맞으므로 파서에게 물을 것이 없다.
    added = u16len(edit["text"]) > edit["length"]
    if op in WRAP_TAG and added:
        inner = from_units(to_units(applied)[edit["selectionStart"]:
                                             edit["selectionStart"] + edit["selectionLength"]])
        if not inner.strip():
            return
        tag = WRAP_TAG[op]
        if f"<{tag}>" not in html:
            raise SystemExit(f"::error::{op} 를 걸었는데 <{tag}> 가 안 나온다: {applied!r}")
    if op == "quote" and ">" in edit["text"] and "<blockquote>" not in html:
        raise SystemExit(f"::error::인용을 걸었는데 blockquote 가 안 나온다: {applied!r}")
    if op == "table" and "<table>" not in html:
        raise SystemExit(f"::error::표를 넣었는데 table 이 안 나온다: {applied!r}")


def build_format_cases() -> list[dict]:
    spec = json.loads(FORMAT_CASES.read_text(encoding="utf-8"))
    out: list[dict] = []
    for case in spec["cases"]:
        op, text = case["op"], case["text"]
        start, length = case["start"], case.get("length", 0)
        if op == "code":
            edit = toggle_code(text, start, length)
        elif op in WRAPS:
            edit = toggle_wrap(op, text, start, length)
        elif op == "quote":
            edit = toggle_quote(text, start, length)
        elif op == "table":
            edit = make_table(text, start, header=case.get("header", "제목"))
        else:
            raise SystemExit(f"::error::모르는 도구 {op!r}")
        applied = apply_edit(text, edit)
        check_with_markdown(op, applied, edit)
        # 355 — **켜졌다고 판정한 것은 파서도 그 서식으로 그려야 한다.** 판정이 제 규칙으로 우기지 않게.
        before = active_at(text, start, length)
        if op in WRAP_TAG and before[op]:
            drawn = mark_html(text) if op == "highlight" else make_parser().render(text)
            if f"<{WRAP_TAG[op]}>" not in drawn:
                raise SystemExit(f"::error::[{case['name']}] {op} 가 켜졌다는데 파서는 <{WRAP_TAG[op]}> 를 안 그린다: {text!r}")
        out.append({"name": case["name"], "op": op, "text": text,
                    "start": start, "length": length, "edit": edit, "applied": applied,
                    **({"header": case["header"]} if "header" in case else {}),
                    # **누르기 전과 누른 뒤에 무엇이 걸려 있나** (128). 눌린 모습과 실제
                    # 동작이 갈리지 않는지를 이 두 값이 지킨다.
                    "activeBefore": active_at(text, start, length),
                    "activeAfter": active_at(applied, edit["selectionStart"],
                                             edit["selectionLength"])})
    return out


# ── 겹침이 너무 깊은 글 (182) ───────────────────────────────────────────────────
#
# 마크다운 라이브러리(swift-markdown)는 cmark 가 읽은 트리를 **재귀로** 옮기고 · 걷고 · 지운다.
# `> > > …` 가 수천 겹이면 스택이 넘쳐 앱이 꺼진다. 그래서 파서에 넘기기 전에 **한 번 훑어**
# 겹침 깊이의 **위쪽 한계**를 잰다 — 실제 깊이보다 **작게 말하면 안 된다** (그러면 막지 못한다).
# 아래 `build_nesting_cases` 가 cmark 가 실제로 만든 HTML 의 깊이와 견주어 그것을 확인한다.
#
# 한 줄의 값 = 앞머리(`>` 1 · 목록 표시 2 · 빈칸 1 · 탭 4) + 잎 블록 4 + 줄 안 표시 + 여유 2.
# 줄 안 표시(`*` `~` `[` · 낱말 가운데가 아닌 `_`)는 **문단이 이어지는 동안 더해 간다** — 기울임은
# 줄을 넘어 이어질 수 있다. 빈 줄 · 제목 · 새 목록 항목 · 코드 울타리에서 새로 센다. `|` 가 든 줄
# (표의 한 줄)은 저 혼자 센다 — 표의 칸은 줄을 넘지 않는다. 울타리 안은 줄 안 표시를 안 센다.

NESTING_LIMIT = 256
NESTING_LEAF = 4
NESTING_SLACK = 2


def _wordish(ch: str) -> bool:
    o = ord(ch)
    return (48 <= o <= 57) or (65 <= o <= 90) or (97 <= o <= 122) or (0xAC00 <= o <= 0xD7A3)


def nesting_depth(text: str) -> int:
    deepest = 0
    carried = 0
    fence = None          # (글자, 길이) — 코드 울타리 안이면
    for raw in text.split("\n"):
        line = raw.replace("\r", "")
        n = len(line)
        i = 0
        container = 0
        item = False
        while i < n:
            c = line[i]
            if c == " ":
                container += 1
                i += 1
            elif c == "\t":
                container += 4
                i += 1
            elif c == ">":
                container += 1
                i += 1
            elif c in "-+*" and (i + 1 == n or line[i + 1] in " \t"):
                container += 2
                item = True
                i += 1
            elif "0" <= c <= "9":
                j = i
                while j < n and "0" <= line[j] <= "9" and j - i < 9:
                    j += 1
                if j < n and line[j] in ".)" and (j + 1 == n or line[j + 1] in " \t"):
                    container += 2
                    item = True
                    i = j + 1
                else:
                    break
            else:
                break
        rest = line[i:]
        stripped = rest.strip(" \t")
        if fence is not None:
            mark, length = fence
            run = len(stripped) - len(stripped.lstrip(mark))
            if run >= length and stripped[run:].strip(" \t") == "":
                fence = None
            deepest = max(deepest, container + NESTING_LEAF)
            carried = 0
            continue
        if stripped == "":
            carried = 0
            continue
        if stripped[0] in "`~":
            mark = stripped[0]
            run = len(stripped) - len(stripped.lstrip(mark))
            if run >= 3 and not (mark == "`" and "`" in stripped[run:]):
                fence = (mark, run)
                deepest = max(deepest, container + NESTING_LEAF)
                carried = 0
                continue
        hashes = len(stripped) - len(stripped.lstrip("#"))
        if item or (1 <= hashes <= 6 and (hashes == len(stripped) or stripped[hashes] in " \t")):
            carried = 0
        marks = 0
        for k, ch in enumerate(rest):
            if ch in "*~[":
                marks += 1
            elif ch == "_":
                inside = 0 < k < len(rest) - 1 and _wordish(rest[k - 1]) and _wordish(rest[k + 1])
                if not inside:
                    marks += 1
        if "|" in stripped:
            unit = marks
            carried = 0
        else:
            carried += marks
            unit = carried
        deepest = max(deepest, container + NESTING_LEAF + unit + NESTING_SLACK)
    return deepest


_VOID_TAGS = {"br", "hr", "img", "input", "meta", "link", "col", "area", "base", "embed", "source", "wbr"}


def html_depth(html: str) -> int:
    """HTML 의 태그가 몇 겹까지 들어가나 — cmark 가 **실제로** 만든 트리의 깊이."""
    from html.parser import HTMLParser

    class Depth(HTMLParser):
        def __init__(self):
            super().__init__()
            self.now = 0
            self.most = 0

        def handle_starttag(self, tag, attrs):
            if tag in _VOID_TAGS:
                return
            self.now += 1
            self.most = max(self.most, self.now)

        def handle_endtag(self, tag):
            if tag not in _VOID_TAGS:
                self.now -= 1

    parser = Depth()
    parser.feed(html)
    return parser.most


def build_nesting_cases() -> list[dict]:
    spec = json.loads(NESTING_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        if "text" in case:
            text = case["text"]
        else:
            text = case.get("head", "") + case["repeat"] * case["count"] + case.get("tail", "")
        depth = nesting_depth(text)
        # **위쪽 한계여야 한다** — cmark 가 실제로 만든 깊이보다 작게 말하면 막지 못한다.
        real = html_depth(cmark_html(text))
        if real > depth:
            raise SystemExit(f"::error::[{case['name']}] 겹침을 작게 셌다 — 셈 {depth} · cmark {real}")
        deep = depth > NESTING_LIMIT
        want = case.get("expectDeep")
        if want is not None and want != deep:
            raise SystemExit(f"::error::[{case['name']}] 너무 깊은가: 뜻 {want} · 셈 {deep} (깊이 {depth})")
        out.append({"name": case["name"], "text": text, "depth": depth, "tooDeep": deep, "cmark": real})
    return out


# ── 목록 모양 바꾸기 — 번호 · 글머리표 · 체크상자 · 없음 (193) ──────────────────────
#
# 도구 띠의 목록 단추. 줄의 **마커만** 갈아 끼운다 — 앞 빈칸과 글은 그대로다. `1. ` 은 세 칸, `- ` 는 두 칸이라
# 글이 시작하는 칸(자식이 들어가야 할 칸)이 바뀐다. 그대로 두면 딸린 줄이 **겹침에서 빠진다** (141 과 같은 뿌리).
# 그래서 바꾼 줄에 딸린 줄들을 그 차이만큼 함께 민다. 번호는 모두 `1.` 로 두고 다시 매기기(104)가 맞춘다.
# 문자 개요(`가.` · `a.`)는 마크다운 목록이 아니다 — 다른 앱에서 글자로 보인다. 넣지 않는다.

RESTYLE_MARKERS = {"bullet": "- ", "number": "1. ", "checkbox": "- [ ] ", "plain": ""}


def split_marker(line: str):
    """(앞 빈칸, 모양, 글). 모양은 bullet · number · checkbox · plain."""
    indent = line[:len(line) - len(line.lstrip(" \t"))]
    rest = line[len(indent):]
    m = re.match(r"^[-*+] \[[ xX]\] ", rest)
    if m:
        return indent, "checkbox", rest[m.end():]
    m = re.match(r"^[-*+] ", rest)
    if m:
        return indent, "bullet", rest[m.end():]
    m = re.match(r"^[0-9]{1,9}[.)] ", rest)
    if m:
        return indent, "number", rest[m.end():]
    return indent, "plain", rest


def toggle_target(line: str) -> str:
    """단추를 **눌렀을 때** 갈 모양 — 번호 ↔ 글머리표. 체크상자는 번호로, 목록이 아니면 글머리표로."""
    kind = split_marker(line)[1]
    return "bullet" if kind == "number" else ("number" if kind in ("bullet", "checkbox") else "bullet")


def restyle_lines(lines: list[str], first: int, count: int, to: str) -> list[str]:
    out = list(lines)
    last = min(len(out), first + max(count, 1))
    for i in range(first, last):
        line = out[i]
        if not line.strip():
            continue
        indent, kind, body = split_marker(line)
        if kind == to or (kind == "plain" and to == "plain"):
            continue
        new_line = indent + RESTYLE_MARKERS[to] + body
        old_col = content_column(line) if kind != "plain" else leading_width(line)
        new_col = content_column(new_line) if to != "plain" else leading_width(new_line)
        if old_col is None:
            old_col = leading_width(line)
        if new_col is None:
            new_col = leading_width(new_line)
        delta = new_col - old_col
        end = subtree_end(i, out) if kind != "plain" else i + 1
        out[i] = new_line
        if delta:
            for j in range(i + 1, end):
                child = out[j]
                if not child.strip():
                    continue
                if delta > 0:
                    out[j] = " " * delta + child
                else:
                    take = min(-delta, len(child) - len(child.lstrip(" ")))
                    out[j] = child[take:]
    return out


def build_restyle_cases() -> list[dict]:
    spec = json.loads(RESTYLE_CASES.read_text(encoding="utf-8"))
    out = []
    for case in spec["cases"]:
        lines = case["lines"]
        to = case["to"] if case["to"] != "toggle" else toggle_target(lines[case["first"]])
        got = restyle_lines(lines, case["first"], case["count"], to)
        selected = [l for l in lines[case["first"]:case["first"] + case["count"]] if l.strip()]
        # **단계가 그대로다** — 목록 줄끼리 모양만 바꿨으면 파서가 세는 깊이가 한 줄도 안 바뀐다.
        if to != "plain" and all(is_list_item(l) for l in selected):
            if depths_in(lines) != depths_in(got):
                raise SystemExit(f"::error::[{case['name']}] 단계가 바뀌었다:\n{lines}\n→ {got}")
            check_depths(case["name"], got)
        out.append({"name": case["name"], "lines": lines, "first": case["first"], "count": case["count"],
                    "to": case["to"], "resolved": to, "restyled": got})
    return out


def tally(loaded: dict) -> str:
    """세어 보여 줄 것들 — **한 군데에만 적는다.** 두 벌로 갈라 두었더니 새 사례를 넣을
    때마다 한쪽만 고쳐져 셈이 빠졌다."""
    parts = [
        ("사례", "cases"), ("줄 모양", "styleCases"), ("들여쓰기", "indentCases"),
        ("단계", "depthCases"), ("개요", "outlineCases"), ("목록 덩이", "spanCases"), ("엔터", "enterCases"), ("지우기", "backspaceCases"), ("줄바꿈 고치기", "lineBreakCases"), ("메모 가져오기", "notesExportCases"), ("옮길 때 같이 갈 첨부", "moveAttachmentCases"), ("번호", "renumberCases"),
        ("상대 링크", "linkCases"), ("태그", "tagCases"), ("옮기기", "rebaseCases"),
        ("고정", "pinCases"), ("편집 도구", "formatCases"), ("줄 지도", "lineMapCases"), ("첨부 셈", "attachmentCases"), ("폴더 이름 링크", "retargetCases"), ("겹침 깊이", "nestingCases"), ("강조 여닫기", "emphasisCases"), ("줄 문맥", "contextCases"), ("제목 앞 주석", "firstLineCases"), ("폴더 나무", "folderTreeCases"), ("스크롤 막대", "scrollGaugeCases"), ("목록 모양", "restyleCases"), ("공유로 받은 글", "shareCases"),
        ("노트 연결", "linkTriggerCases"), ("붙여넣기", "pasteCases"), ("깨진 링크", "brokenCases"), ("고른 글 감싸기", "wrapCases"), ("매달린 들여쓰기", "hangingCases"), ("노트 세기", "countCases"), ("받은 글 폴더", "inboxCases"), ("글로 온 주소", "sharedAddressCases"), ("제목 창구", "titleServiceCases"), ("덧붙일 항목", "shareEntryCases"), ("덧붙이기", "shareAppendCases"), ("평가 부탁", "reviewCases"), ("보이는 줄", "previewCases"),
    ]
    counted = [f"{name} {len(loaded[key])}건" for name, key in parts]
    files = loaded.get("pastedFileCases")
    if files:
        counted.append(f"붙여넣은 첨부 {len(files['kinds'])}·{len(files['labels'])}·{len(files['matches'])}건")
    trash = loaded.get("trashGroupCases")
    if trash:
        counted.append(f"휴지통 폴더 {len(trash['groups'])}·{len(trash['purges'])}건")
    maps = loaded.get("mapCases")
    if maps:
        counted.append(f"지도 장소 {len(maps)}건")
    note_map = loaded.get("noteMapCases")
    if note_map:
        counted.append(f"노트 지도 {len(note_map['terms'])}·{len(note_map['folders'])}·{len(note_map['created'])}·{len(note_map['layout'])}건")
    stats_cases = loaded.get("noteStatsCases")
    if stats_cases:
        counted.append(f"노트 통계 {len(stats_cases)}건")
    fit = loaded.get("imageFitCases")
    if fit:
        counted.append(f"사진 줄이기 {len(fit)}건")
    heads = loaded.get("headingCases")
    if heads:
        counted.append(f"머리글 {len(heads)}건")
    initials = loaded.get("initialsCases")
    if initials:
        counted.append(f"제목 초성 {len(initials['initials'])}·{len(initials['queries'])}·{len(initials['matches'])}건"
                       f" · 본문 초성 {len(initials['bodies'])}건")
    # **바꿔 붙이기는 셋이 한 묶음**이다 (157 · 158 · 159) — 안쪽까지 세어 보여 준다.
    convert = loaded.get("pasteConvertCases")
    if convert:
        counted.append("바꿔 붙이기 "
                       + "·".join(str(len(convert[key]))
                                  for key in ("numbering", "webLink", "htmlTable")) + "건")
    return " · ".join(counted)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true",
                        help="다시 계산한 것과 커밋된 것이 다르면 실패한다")
    args = parser.parse_args()

    fresh = json.dumps(build(), ensure_ascii=False, indent=2, sort_keys=True) + "\n"

    if args.check:
        if not OUT.exists():
            print(f"::error::{OUT} 가 없습니다. generate.py 를 돌려 커밋하세요.")
            return 1
        current = OUT.read_text(encoding="utf-8")
        if current != fresh:
            print("::error::기댓값이 어긋납니다. `python3 Tools/golden/generate.py` 를 돌리고 커밋하세요.")
            return 1
        loaded = json.loads(current)
        print("기댓값 " + tally(loaded) + " — 커밋된 것과 같습니다.")
        return 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(fresh, encoding="utf-8")
    loaded = json.loads(fresh)
    print(f"{OUT.relative_to(ROOT)} — " + tally(loaded))
    return 0


if __name__ == "__main__":
    sys.exit(main())
