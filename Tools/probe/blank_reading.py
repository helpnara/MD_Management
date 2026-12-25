"""368 — 읽기 화면이 비는 것을 시뮬레이터에서 잰다. 앱은 고치지 않는다.

① 켜 둔 채 여러 번 찍는다 — 늦게라도 그려지나, 끝내 비나.
② 앞에 있을 때 웹 화면 프로세스를 끝낸다.   ③ 뒤로 보낸 동안 끝낸다.   ④ 뒤에 있는 동안 거듭 끝낸다.
"""
import importlib.util, os, subprocess, sys, time

UDID, BUNDLE, OUT = sys.argv[1], "com.helpnara.markdown", "probe-shots"
os.makedirs(OUT, exist_ok=True)
spec = importlib.util.spec_from_file_location("nb", "Tools/ci/not-blank.py")
nb = importlib.util.module_from_spec(spec); spec.loader.exec_module(nb)
KO = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
MODES = {"첨부": ["-sampleFolder", "-attachmentTest"],
         "읽기": ["-sampleFolder", "-readingMode"],
         "최근": ["-sampleFolder", "-folderSearch", "-openFirstRecent", "-mode.reading", "YES"]}


def sim(*a, timeout=60):
    try:
        return subprocess.run(["xcrun", "simctl", *a], capture_output=True, text=True, timeout=timeout).stdout
    except subprocess.TimeoutExpired:
        return "(시간 넘김)"


def shot(name):
    path = f"{OUT}/{name}.png"
    sim("io", UDID, "screenshot", path)
    try:
        return round(nb.ink_ratio(path, (0, 0.17, 1, 0.75)) * 100, 2)
    except Exception as e:  # noqa: BLE001
        return f"못 찍음 {e}"


def start(mode):
    sim("terminate", UDID, BUNDLE); time.sleep(1)
    sim("launch", UDID, BUNDLE, *MODES[mode], *KO)


def web():
    out = subprocess.run(["pgrep", "-f", "com.apple.WebKit.WebContent"], capture_output=True, text=True).stdout
    return out.split()


def kill_web():
    pids = web()
    for p in pids:
        subprocess.run(["kill", "-9", p])
    return pids


def wait_drawn(name, limit=60):
    t = time.time()
    while time.time() - t < limit:
        ink = shot(name)
        if isinstance(ink, float) and ink >= 0.5:
            return round(time.time() - t, 1), ink
        time.sleep(1)
    return None, 0


print("== ① 켜 둔 채 — 글이 보일 때까지 걸린 초 (없음 = 60초 동안 빔)", flush=True)
for i in range(18):
    mode = list(MODES)[i % 3]
    start(mode)
    t, ink = wait_drawn(f"1-{i:02d}-{mode}")
    print(f"① {i:02d} {mode} 그려짐={t} 글={ink}% 웹={web()}", flush=True)

for n in range(3):
    print(f"== 끝내기 {n}", flush=True)
    start("첨부"); print("  준비", wait_drawn(f"2-{n}-a"), flush=True)
    time.sleep(3)
    print("② 앞에서 끝냄", kill_web(), "바로", shot(f"2-{n}-b"), flush=True)
    time.sleep(6); print("   6초 뒤", shot(f"2-{n}-c"), "웹", web(), flush=True)

    start("첨부"); print("  준비", wait_drawn(f"3-{n}-a"), flush=True)
    time.sleep(3)
    sim("launch", UDID, "com.apple.Preferences"); time.sleep(5)
    print("③ 뒤에서 끝냄", kill_web(), flush=True); time.sleep(5)
    sim("launch", UDID, BUNDLE); time.sleep(3); print("   돌아와 3초", shot(f"3-{n}-b"), flush=True)
    time.sleep(7); print("   10초", shot(f"3-{n}-c"), "웹", web(), flush=True)

    start("첨부"); print("  준비", wait_drawn(f"4-{n}-a"), flush=True)
    time.sleep(3)
    sim("launch", UDID, "com.apple.Preferences"); time.sleep(5)
    for _ in range(12):      # 되살아나는 족족 — 빠르게 여러 번
        k = kill_web()
        if k:
            print("④ 뒤에서 끝냄", k, flush=True)
        time.sleep(0.4)
    sim("launch", UDID, BUNDLE); time.sleep(3); print("   돌아와 3초", shot(f"4-{n}-b"), flush=True)
    time.sleep(12); print("   15초", shot(f"4-{n}-c"), "웹", web(), flush=True)
