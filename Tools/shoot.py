#!/usr/bin/env python3
"""Render the share card and a page preview. Usage: python3 Tools/shoot.py"""
import pathlib, sys
from playwright.sync_api import sync_playwright

root = pathlib.Path(__file__).resolve().parent.parent / "docs"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome")
    pg = b.new_page(viewport={"width": 1200, "height": 630})
    pg.goto((root / "og.html").as_uri())
    pg.wait_for_selector("body[data-ready]")
    pg.wait_for_timeout(500)
    pg.screenshot(path=str(root / "og.png"))
    pg2 = b.new_page(viewport={"width": 1280, "height": 900})
    pg2.goto((root / "index.html").as_uri())
    pg2.wait_for_timeout(2500)
    pg2.screenshot(path="/tmp/page-top.jpg", type="jpeg", quality=80)
    pg2.screenshot(path="/tmp/page-full.jpg", type="jpeg", quality=70, full_page=True)
    b.close()
print("ok")
