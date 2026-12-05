#!/usr/bin/env python3
"""Open the real microphone on command (audio is discarded) so Cursor Blip's mic pointer shows for real.
Waits for /tmp/stg/mic.go to appear, opens the mic, closes it when /tmp/stg/mic.stop appears. Nothing is recorded."""
import os, time
from playwright.sync_api import sync_playwright
G, S = "/tmp/stg/mic.go", "/tmp/stg/mic.stop"
for f in (G, S):
    try: os.remove(f)
    except FileNotFoundError: pass
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True, args=["--use-fake-ui-for-media-stream"])
    ctx = b.new_context(permissions=["microphone"])
    pg = ctx.new_page()
    pg.goto("https://example.com")
    print("ready", flush=True)
    t0 = time.time()
    while not os.path.exists(G) and time.time() - t0 < 120: time.sleep(0.02)
    pg.evaluate("async () => { window.__s = await navigator.mediaDevices.getUserMedia({audio:true}); }")
    print("mic on", flush=True)
    t0 = time.time()
    while not os.path.exists(S) and time.time() - t0 < 60: time.sleep(0.02)
    pg.evaluate("() => { window.__s.getTracks().forEach(t => t.stop()); }")
    print("mic off", flush=True)
    time.sleep(0.5)
    b.close()
