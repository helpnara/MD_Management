#!/usr/bin/env python3
"""두 화면 사진이 **같은 화면인가** 본다 (371).

빈 화면 검사(`not-blank.py`)는 *글이 있나* 만 본다. 노트를 여는 장(`16` · `18`)은 느린 기계에서 **넘어가기 전 화면**
(찾기 결과 · 최근 고친 노트)이 찍혀도 글이 있어 통과했다. 넘어가기 전 화면은 바로 앞 장에 이미 찍혀 있으니 그것과 견준다.

  python3 Tools/ci/not-same.py 찍은.png 넘어가기-전.png     # 같으면 1, 다르면 0
"""
import sys

from PIL import Image, ImageChops

# 이만큼 다른 화소가 이 비율을 넘으면 다른 화면이다. 같은 화면도 커서 깜빡임 · 시각 글자로 조금은 다르다.
DELTA = 24
MIN_CHANGED = 0.03
# 볼 띠 (0~1 비율) — 상태 줄 아래부터 찾기 칸 아래까지.
TOP, BOTTOM = 0.06, 0.19


def changed(a: str, b: str) -> float:
    one = Image.open(a).convert("L")
    two = Image.open(b).convert("L")
    if one.size != two.size:
        return 1.0
    # **맨 위 띠만 본다** — 도구 줄과 그 바로 아래(찾기 칸 · 출처 줄). 넘어갔으면 뒤로 단추가 서고 찾기 칸이 없어진다.
    # 아래쪽은 견주지 않는다: 자판 · 자판 안내 창 · 고친 시각처럼 같은 화면에서도 달라지는 것이 거기 있다.
    box = (0, int(one.height * TOP), one.width, int(one.height * BOTTOM))
    one, two = one.crop(box), two.crop(box)
    width = 200
    size = (width, max(1, one.height * width // one.width))
    diff = ImageChops.difference(one.resize(size, Image.BOX), two.resize(size, Image.BOX))
    histogram = diff.histogram()
    return sum(histogram[DELTA:]) / (size[0] * size[1])


if __name__ == "__main__":
    ratio = changed(sys.argv[1], sys.argv[2])
    same = ratio < MIN_CHANGED
    print(f"{'같은 화면' if same else '다른 화면'} — {ratio * 100:.1f}% 가 다릅니다: {sys.argv[1]} · {sys.argv[2]}")
    sys.exit(1 if same else 0)
