# 화면 사진 찍는 함수 — `build.yml` 의 *시뮬레이터 스크린샷* 단계가 불러 쓴다 (`UDID` · `BUNDLE_ID` 를 그쪽이 정한다).

# **심판과 같은 것을 본다** (빌드 49). `SHOOT_REGION` 이 있으면 그 칸에 글이
# 있는지 `not-blank.py` 로 본다 — 뒤에서 도는 심판과 **같은 도구 · 같은 칸**이다.
# 예전에는 크기만 보고 통과시켜, 빈 칸을 뒤에서야 잡고 다시 찍지도 못했다.
region_is_blank() {
  local region
  region=$(awk -v f="$1" '$1 == f { print $2 }' Tools/ci/screens.txt)
  [ -n "$region" ] || return 1          # 표에 없으면 안 본다
  ! .ci-venv/bin/python Tools/ci/not-blank.py "screenshots/$1:$region" >/dev/null 2>&1
}

# **넘어가기 전 화면이 찍혔나** (371) — 표의 셋째 칸에 적힌 앞 장과 맨 위 띠가 같으면 아직 안 넘어간 것이다.
still_before() {
  local before
  before=$(awk -v f="$1" '$1 == f { print $3 }' Tools/ci/screens.txt)
  [ -n "$before" ] && [ -f "screenshots/$before" ] || return 1
  ! .ci-venv/bin/python Tools/ci/not-same.py "screenshots/$1" "screenshots/$before" >/dev/null 2>&1
}

# 아직 볼 것이 안 찍혔나 — 비었거나, 넘어가기 전 화면이거나.
not_ready() { region_is_blank "$1" || still_before "$1"; }

# 못 찍은 것보다 **못 찍은 줄 모르는 것**이 훨씬 나쁘다.
# 그래서 두 가지를 확인하고 아니면 다시 찍는다.
shoot() {
  local file="$1"; shift
  # **언어를 말하지 않은 장은 한국어로 띄운다** (262). 시뮬레이터는 영어로 떠서 한국어 장이 영어 화면이었다 —
  # `13-search` (`회의`) 는 2026-10-10 뒤로 *결과 없음* 이었는데 칸 안에 글자가 있어 빈 화면 심판을 지났다.
  case " $* " in *" -AppleLanguages "*) ;; *) set -- "$@" -AppleLanguages "(ko)" -AppleLocale ko_KR ;; esac
  local attempt pid size previous=0
  for attempt in $(seq 1 "${SHOOT_ATTEMPTS:-3}"); do
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
    pid=$(xcrun simctl launch "$UDID" "$BUNDLE_ID" "$@" | awk '{print $NF}')
    # **다시 찍을수록 더 기다린다.** 읽기 모드의 웹뷰는 첫 그림이 늦고,
    # 갓 켠 아이패드는 더 늦다. 같은 시간으로 세 번 찍으면 세 번 다 빈다.
    sleep $(( ${SHOOT_WAIT:-7} + (attempt - 1) * 6 ))
    # (1) 앱이 살아 있나
    if ! kill -0 "$pid" 2>/dev/null; then
      echo "  앱이 떠 있지 않습니다 (pid $pid). 다시 ($attempt/${SHOOT_ATTEMPTS:-3})"
      sleep 3
      continue
    fi
    xcrun simctl io "$UDID" screenshot "screenshots/$file"
    size=$(stat -f%z "screenshots/$file")
    # (2) 홈 화면은 벽지 때문에 PNG 가 유난히 크다 (3MB 안팎).
    if [ "$size" -ge 2000000 ]; then
      echo "  홈 화면 같습니다 ($size 바이트). 다시 ($attempt/${SHOOT_ATTEMPTS:-3})"
      sleep 5
      continue
    fi
    # (3) 아직 안 그려진 화면은 단색이라 PNG 가 유난히 작다.
    #     **기기마다 다르다** — 화소 수가 다르기 때문이다. 빌드 4 에서
    #     아이패드의 빈 읽기 화면이 119,762바이트로 50,000 문턱을 그냥
    #     넘어갔다. 실제 값: 아이폰 목록 124KB · 아이패드 3단 307KB ·
    #     아이패드 빈 화면 119KB. 그래서 아이패드는 250,000 을 쓴다.
    if [ "$size" -ge "${SHOOT_MIN:-100000}" ]; then
      # **켜 둔 채 기다린다** (368). 앱을 새로 켜 다시 찍으면 *늦음* 과 *끝내 빔* 이 안 갈린다 — 느린 기계에서
      # 읽기 화면은 11 ~ 38초에 그려졌다 (실험 51814404340). 그래도 비면 그때 새로 켠다.
      local more
      for more in 1 2 3 4 5 6; do
        not_ready "$file" || break
        echo "  아직 비었거나 넘어가기 전 화면입니다. 켜 둔 채 기다립니다 ($more/6)"
        sleep 5
        xcrun simctl io "$UDID" screenshot "screenshots/$file"
        size=$(stat -f%z "screenshots/$file")
      done
      if not_ready "$file"; then
        echo "  내용 칸이 비었거나 넘어가기 전 화면입니다. 다시 ($attempt/${SHOOT_ATTEMPTS:-3})"
        sleep 3
        continue
      fi
      echo "찍음: $file ($size 바이트) $*"
      return 0
    fi
    # (4) **같은 크기가 두 번 나오면 다시 찍어도 같다.**
    #     아직 안 그려진 화면은 찍을 때마다 크기가 달라진다. 바이트까지
    #     똑같다는 것은 화면이 멎었다는 뜻이고, 그러면 작은 것은 시간
    #     탓이 아니라 **내용 탓**이다 — 큰 글씨는 글자가 크고 수가 적어
    #     PNG 가 작아진다.
    #
    #     빌드 7 에서 아이패드 큰 글씨가 239,561 바이트로 **세 번 똑같이**
    #     나왔는데 문턱(250,000)만 보고 20분을 다시 찍었다. 문턱을 낮추는
    #     것으로는 못 고친다 — 같은 실행에서 덜 그려진 화면이 203,852,
    #     다 그려진 큰 글씨가 239,561 이라 숫자 하나로는 안 갈린다.
    #     **갈리는 것은 크기가 아니라 "멎었는가" 다.**
    if [ "$attempt" -gt 1 ] && [ "$size" -eq "$previous" ] \
       && [ "$size" -ge "${SHOOT_FLOOR:-60000}" ] \
       && ! region_is_blank "$file"; then
      echo "찍음: $file ($size 바이트 · 두 번 똑같으므로 멎은 화면으로 본다) $*"
      return 0
    fi
    previous=$size
    echo "  빈 화면 같습니다 ($size 바이트). 다시 ($attempt/${SHOOT_ATTEMPTS:-3})"
    sleep 3
  done
  echo "::error::$file — 여러 번 찍었지만 화면이 비어 있습니다"
  echo "$file" >> /tmp/shoot-failures
}
