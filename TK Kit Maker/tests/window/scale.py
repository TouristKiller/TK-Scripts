"""The window at 75% to 200% against the window at 100%: every item has to be in
the same place, give or take the rounding to whole pixels. That adds up over a
page of rows, so at 200%, where nothing has to be rounded, it is held to less.

    python tests/window/scale.py
"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))


def run(kind, scale, w, h, view, mode):
    kit = os.path.dirname(os.path.dirname(HERE)).replace("\\", "/")
    out = subprocess.run(["lua", "scale.lua", kit, kind, str(scale), str(w), str(h), "-", view, mode],
                         cwd=HERE, capture_output=True, text=True, encoding="utf-8", errors="replace")
    items, last = {}, None
    for line in out.stdout.splitlines():
        part = line.split("\t")
        if part[0] == "R":
            items[part[1]] = [float(v) for v in part[2:]]
        elif part[0] == "E":
            last = part[1:]
    noise = [l for l in out.stdout.splitlines() + out.stderr.splitlines() if l[:2] not in ("R\t", "E\t")]
    return items, last, noise


PAGES = [("one", 1280, 900, "machine", "step"), ("tracks", 1280, 900, "machine", "euclid"), ("rs5k", 900, 640, "machine", "step"),
         ("one", 1280, 900, "browser", "step"), ("one", 1280, 900, "builder", "step"), ("one", 1280, 900, "explosion", "step")]
SCALES = [75, 90, 110, 125, 150, 200]
jobs = [(p, s) for p in PAGES for s in [100] + SCALES]
with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) - 3)) as pool:
    done = dict(zip(jobs, pool.map(lambda j: run(j[0][0], j[1], *j[0][1:]), jobs)))
bad = 0
for page in PAGES:
    base, end, noise = done[(page, 100)]
    if noise or not base:
        print("100%", page, noise[:4])
        bad += 1
    for s in SCALES:
        got, end, noise = done[(page, s)]
        off = sorted(((max(abs(a - b) for a, b in zip(base[k], got[k])), k) for k in base if k in got), reverse=True)
        far = [(round(d, 1), k, base[k], got[k]) for d, k in off if d > (1.5 if s == 200 else 24)]
        w, h = page[1], page[2]
        out = [k for k, q in got.items() if (q[0] < -2 or q[0] + q[2] > w + 2) and base.get(k, [0])[0] >= 0 and k in base and base[k][0] + base[k][2] <= w]
        lost = [k for k in base if k not in got] + ["+" + k for k in got if k not in base]
        ok = not noise and not far and not lost and not out and end == ["0", str(s)]
        bad += not ok
        print(f"{page[3]:9} {page[4]:6} {page[0]:6} {s:3}%  {len(base)} items, furthest off {off[0][0] if off else 0:.1f}  {'ok' if ok else 'WRONG'}")
        if not ok:
            for line in noise[:5] + [str(f) for f in far[:6]] + [f"not in both: {lost[:8]} ({len(lost)})"] * bool(lost) + [f"past the edge: {out[:8]}"] * bool(out) + [str(end)]:
                print("     ", line[:220])
print("ALL SIZES THE SAME" if not bad else f"{bad} WRONG")
sys.exit(1 if bad else 0)
