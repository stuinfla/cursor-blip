#!/usr/bin/env python3
"""Render docs/video.html to frames. Usage: render-video.py [seconds] [outdir]"""
import pathlib, sys
from playwright.sync_api import sync_playwright

root = pathlib.Path(__file__).resolve().parent.parent / "docs"
secs = float(sys.argv[1]) if len(sys.argv) > 1 else 30
out = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "/tmp/cbframes")
only = [float(x) for x in sys.argv[3].split(",")] if len(sys.argv) > 3 else None
out.mkdir(parents=True, exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome")
    pg = b.new_page(viewport={"width": 1280, "height": 720})
    pg.goto((root / "video.html").as_uri())
    pg.wait_for_selector("body[data-ready]")
    pg.wait_for_timeout(600)
    n = int(secs * 30)
    for i in range(n):
        t = i / 30
        pg.evaluate(f"step({t})")
        if only is None or any(abs(t - o) < 1 / 60 for o in only):
            pg.screenshot(path=str(out / f"f{i:04d}.jpg"), type="jpeg", quality=92)
        if i % 150 == 0:
            print("frame", i, flush=True)
    b.close()
print("done")
