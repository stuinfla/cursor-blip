#!/usr/bin/env python3
"""Build isovision.ai/cursor-blip from the Cursor Blip GitHub Pages page and wire it into the
isovision.ai site (rewrite, sitemap, llms.txt, playbooks card, version bump). Does NOT commit or push."""
import pathlib, re, shutil

SRC = pathlib.Path("/Users/stuartkerr/Code/CursorFinder/docs")
SITE = pathlib.Path("/Users/stuartkerr/Code/ISO Vision AI new Site")
NEW, OLD_PAGES, OLD_IDX = "4.8.0", "4.6.3", "4.6.5"
TODAY_ISO, TODAY_LONG = "2026-12-05", "December 5, 2026"

# 1. the page
h = (SRC / "index.html").read_text()
h = h.replace("https://stuinfla.github.io/cursor-blip/og.png", "https://isovision.ai/cursor-blip/og.png")
h = h.replace("https://stuinfla.github.io/cursor-blip/", "https://isovision.ai/cursor-blip")
h = h.replace('href="fonts/', 'href="/assets/fonts/').replace("url(fonts/", "url(/assets/fonts/")
h = h.replace('poster="poster.jpg"', 'poster="/cursor-blip/poster.jpg"').replace('src="cursor-blip.mp4"', 'src="/cursor-blip/cursor-blip.mp4"')
h = h.replace('<meta name="color-scheme" content="dark">', f'<meta name="color-scheme" content="dark"><meta name="version" content="{NEW}">', 1)
h = h.replace("<span>&copy; 2026 ISO Vision LLC. Cursor Blip is open source under the MIT license.</span>",
              f'<span>&copy; 2026 ISO Vision LLC &middot; v{NEW} &middot; Last updated <time datetime="{TODAY_ISO}">{TODAY_LONG}</time>. Cursor Blip is open source under the MIT license.</span>')
assert "stuinfla.github.io" not in h.replace("https://github.com/stuinfla", ""), "leftover github.io ref"
(SITE / "cursor-blip.html").write_text(h)
d = SITE / "cursor-blip"
d.mkdir(exist_ok=True)
for f in ("cursor-blip.mp4", "poster.jpg", "og.png"):
    shutil.copy(SRC / f, d / f)

# 2. vercel.json rewrites (textual insert, keeps formatting)
vj = (SITE / "vercel.json").read_text()
if '"/cursor-blip"' not in vj:
    ins = ('"rewrites": [\n    {\n      "source": "/cursor-blip",\n      "destination": "/cursor-blip.html"\n    },\n'
           '    {\n      "source": "/cursor-blip/",\n      "destination": "/cursor-blip.html"\n    },\n')
    assert vj.count('"rewrites": [\n') == 1
    vj = vj.replace('"rewrites": [\n', ins, 1)
    (SITE / "vercel.json").write_text(vj)

# 3. sitemap + llms.txt
sm = (SITE / "sitemap.xml").read_text()
if "/cursor-blip" not in sm:
    entry = f"  <url>\n    <loc>https://isovision.ai/cursor-blip</loc>\n    <lastmod>{TODAY_ISO}</lastmod>\n    <changefreq>monthly</changefreq>\n    <priority>0.7</priority>\n  </url>\n"
    sm = sm.replace("</urlset>", entry + "</urlset>")
    (SITE / "sitemap.xml").write_text(sm)
ll = (SITE / "llms.txt").read_text().split("\n")
if not any("cursor-blip" in l for l in ll):
    i = next(k for k, l in enumerate(ll) if "ai-routing.html" in l)
    ll.insert(i + 1, "- [Cursor Blip](https://isovision.ai/cursor-blip): Free, open-source Mac app for people who run many AI coding sessions at once. Outlines the window that has your keyboard, highlights the caret, and turns the pointer into a microphone while any app is listening. Signed DMG or one-line install; source at https://github.com/stuinfla/cursor-blip (MIT).")
    (SITE / "llms.txt").write_text("\n".join(ll))

# 4. index.html: card in #playbooks, footer link, 2x2 grid, version
ix = (SITE / "index.html").read_text()
if "pb_cursor_blip" not in ix:
    card = '''                <article class="svc reveal">
                    <div class="svc-ico"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="7"/><circle cx="12" cy="12" r="2.2"/></svg></div>
                    <h3>Cursor Blip</h3>
                    <div class="for">Free Mac app &middot; open source</div>
                    <p>For anyone running many AI coding sessions at once. See which window has your keyboard, and whether your mic is live, right at the pointer.</p>
                    <ul>
                        <li>Outlines the window you are typing into</li>
                        <li>Pointer becomes a microphone while dictating</li>
                        <li>Stays on your Mac: no network code, no recording</li>
                    </ul>
                    <a class="tlink" href="/cursor-blip" data-cta="pb_cursor_blip">Get Cursor Blip</a>
                </article>
'''
    anchor = '                    <a class="tlink" href="/ai-ui-bakeoff" data-cta="pb_ui_bakeoff">Open AI UI Bakeoff</a>\n                </article>\n'
    assert ix.count(anchor) == 1
    ix = ix.replace(anchor, anchor + card)
    ix = ix.replace('<a href="/ai-ui-bakeoff">AI UI Bakeoff</a>\n', '<a href="/ai-ui-bakeoff">AI UI Bakeoff</a>\n                    <a href="/cursor-blip">Cursor Blip</a>\n', 1)
    css = "        @media (min-width:775px){#playbooks .svc-grid{grid-template-columns:repeat(2,1fr)}}\n"
    marker = "        .svc-grid{perspective:1400px}"
    assert ix.count(marker) == 1
    ix = ix.replace(marker, marker + "\n" + css.rstrip("\n"))
ix = ix.replace(f'<meta name="version" content="{OLD_IDX}">', f'<meta name="version" content="{NEW}">')
ix = ix.replace(f"v{OLD_IDX} &middot;", f"v{NEW} &middot;").replace(f"· v{OLD_IDX} ·", f"· v{NEW} ·")
ix = ix.replace('<time datetime="2026-12-03">December 3, 2026</time>', f'<time datetime="{TODAY_ISO}">{TODAY_LONG}</time>')
(SITE / "index.html").write_text(ix)

# 5. versions everywhere else
for p in SITE.glob("*.html"):
    if p.name in ("index.html", "cursor-blip.html"):
        continue
    t = p.read_text()
    if OLD_PAGES in t:
        p.write_text(t.replace(OLD_PAGES, NEW))
for name in ("package.json", "package-lock.json"):
    p = SITE / name
    t = p.read_text()
    t = t.replace(f'"version": "{OLD_PAGES}"', f'"version": "{NEW}"')
    p.write_text(t)
c = (SITE / "CLAUDE.md").read_text()
c = c.replace(f"Version {OLD_PAGES}", f"Version {NEW}", 1).replace("Updated: 2026-11-13", f"Updated: {TODAY_ISO}", 1)
(SITE / "CLAUDE.md").write_text(c)
print("done")
