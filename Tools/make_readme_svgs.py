#!/usr/bin/env python3
"""Generate the animated SVGs used in README.md (assets/*.svg).
Pure SVG + CSS keyframes: no scripts, no external fonts, so they animate inside GitHub's <img>.
Run: make_readme_svgs.py"""
import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets"
OUT.mkdir(exist_ok=True)

SANS = "-apple-system,BlinkMacSystemFont,'Segoe UI',Helvetica,Arial,sans-serif"
MONO = "ui-monospace,SFMono-Regular,Menlo,Consolas,monospace"
BG = "#17211c"

COMMON_CSS = f"""
text{{font-family:{SANS}}}
.m{{font-family:{MONO};font-size:13.5px;fill:#c9f5df}}
.dim{{fill:#7fa595}}
.ttl{{font-size:12px;fill:#8fa89d;text-anchor:middle}}
.cap{{font-size:19px;font-weight:600;fill:#1d2b3a;text-anchor:middle}}
.tg{{font-size:12.5px;font-weight:600;fill:#fff}}
@keyframes bl{{0%,49%{{opacity:1}}50%,100%{{opacity:0}}}}
.bl{{animation:bl 1.05s infinite}}
"""

DEFS = """<defs>
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#b9cfe6"/><stop offset=".5" stop-color="#cfd1ed"/><stop offset="1" stop-color="#e3cfe8"/></linearGradient>
<filter id="glow" x="-8%" y="-12%" width="116%" height="124%"><feGaussianBlur stdDeviation="4.5" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="sh" x="-10%" y="-10%" width="120%" height="130%"><feDropShadow dx="0" dy="14" stdDeviation="14" flood-color="#1d2b3a" flood-opacity=".28"/></filter>
</defs>"""


def win(x, y, w, h, title, lines, extra=""):
    s = f'<g filter="url(#sh)"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="12" fill="{BG}"/></g>'
    s += f'<path d="M{x},{y+12} a12,12 0 0 1 12,-12 h{w-24} a12,12 0 0 1 12,12 v16 h-{w} z" fill="#24332c"/>'
    for i, c in enumerate(("#ff5f57", "#febc2e", "#28c840")):
        s += f'<circle cx="{x+18+i*18}" cy="{y+14}" r="5.5" fill="{c}"/>'
    s += f'<text class="ttl" x="{x+w/2}" y="{y+18}">{title}</text>'
    for (lx, ly, txt, dim) in lines:
        s += f'<text class="m{" dim" if dim else ""}" x="{x+lx}" y="{y+ly}" xml:space="preserve">{txt}</text>'
    return s + extra


def tag(x, y, label, dot="#3b82f6", cls="", style=""):
    w = 30 + len(label) * 6.9
    return (f'<g class="{cls}" style="{style}"><rect x="{x}" y="{y-11}" width="{w:.0f}" height="22" rx="11" fill="#0f1b16"/>'
            f'<circle cx="{x+13}" cy="{y}" r="4.5" fill="{dot}"/><text class="tg" x="{x+24}" y="{y+4.3}">{label}</text></g>')


ARROW = ('<circle cx="5" cy="8" r="21" fill="rgba(59,130,246,.16)" stroke="rgba(59,130,246,.5)" stroke-width="1.5"/>'
         '<polygon points="0,0 0,27 7,21 12,32 17,30 12,19 21,19" fill="#3b82f6" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>')


def svg(w, h, title, desc, css, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-labelledby="t d">'
            f'<title id="t">{title}</title><desc id="d">{desc}</desc>{DEFS}<style>{COMMON_CSS}{css}</style>'
            f'<rect width="{w}" height="{h}" rx="22" fill="url(#bg)"/>{body}</svg>')


# ---------------------------------------------------------------- hero: the outline follows your keyboard
def hero():
    css = """
.oa,.ob{opacity:0}.oc{opacity:1}
@keyframes oa{0%,15%{opacity:0}19%,43%{opacity:1}46%,100%{opacity:0}}
@keyframes ob{0%,43%{opacity:0}47%,71%{opacity:1}74%,100%{opacity:0}}
@keyframes oc{0%,71%{opacity:0}75%,95%{opacity:1}98%,100%{opacity:0}}
.oa{animation:oa 12s infinite}.ob{animation:ob 12s infinite}.oc{animation:oc 12s infinite}
.p{transform:translate(470px,330px)}
@keyframes ptr{0%,8%{transform:translate(480px,350px)}16%,36%{transform:translate(190px,120px)}44%,64%{transform:translate(740px,150px)}72%,94%{transform:translate(470px,330px)}100%{transform:translate(480px,350px)}}
.p{animation:ptr 12s infinite cubic-bezier(.55,0,.25,1)}
@keyframes rp{0%,15.5%{opacity:0;transform:scale(.3)}16%{opacity:.85;transform:scale(.3)}22%{opacity:0;transform:scale(1.7)}22.1%,43.5%{opacity:0}44%{opacity:.85;transform:scale(.3)}50%{opacity:0;transform:scale(1.7)}50.1%,71.5%{opacity:0}72%{opacity:.85;transform:scale(.3)}78%{opacity:0;transform:scale(1.7)}100%{opacity:0}}
.rp{opacity:0;animation:rp 12s infinite}
@media (prefers-reduced-motion:reduce){*{animation:none!important}.p{transform:translate(470px,330px)}}
"""
    A = (40, 40, 400, 210)
    B = (500, 70, 420, 210)
    C = (230, 190, 460, 210)

    def lines(a, b, c):
        return [(18, 52, a, False), (18, 82, b, True), (18, 104, c, True)]

    def outline(box, cls, label):
        x, y, w, h = box
        return (f'<g class="{cls}"><rect x="{x-4}" y="{y-4}" width="{w+8}" height="{h+8}" rx="15" fill="none" stroke="#3b82f6" stroke-width="3.5" filter="url(#glow)"/>'
                + tag(x + 14, y, f"Typing → {label}") + "</g>")

    def caret(box, cls, ly):
        x, y, w, h = box
        return f'<g class="{cls}"><rect class="bl" x="{x+36}" y="{y+ly-13}" width="8" height="17" fill="#c9f5df"/></g>'

    body = ""
    body += win(*A, "api-server", lines("&gt; add rate limiting to /v1/orders", "● Editing src/middleware/limit.ts", "● Running tests… 38 passed")
                + [(18, 136, "&gt;", False)]) + caret(A, "oa", 136) + outline(A, "oa", "Ghostty")
    body += win(*B, "web-app", lines("&gt; style the cart page for mobile", "● Editing styles/cart.css", "● Running tests… 112 passed")
                + [(18, 136, "&gt;", False)]) + caret(B, "ob", 136) + outline(B, "ob", "Warp")
    body += win(*C, "infra", lines("&gt; bump the staging cluster to 4 nodes", "● Planning terraform changes", "● Waiting for your approval")
                + [(18, 136, "&gt;", False)]) + caret(C, "oc", 136) + outline(C, "oc", "Terminal")
    body += f'<g class="p"><circle class="rp" r="26" fill="none" stroke="#3b82f6" stroke-width="3"/>{ARROW}</g>'
    body += '<text class="cap" x="480" y="436">The window you\'re typing in always glows.</text>'
    return svg(960, 460, "Cursor Blip outlines the window that has your keyboard",
               "Three coding sessions. As the pointer clicks each one, a glowing outline and a Typing tag move to it.", css, body)


# ---------------------------------------------------------------- mic: pointer becomes a microphone
def mic():
    D = 14
    css = f"""
.arrow{{animation:arrow {D}s infinite}}
@keyframes arrow{{0%,11%{{opacity:1}}13%,57%{{opacity:0}}59%,100%{{opacity:1}}}}
.micg{{opacity:0;animation:micg {D}s infinite}}
@keyframes micg{{0%,11%{{opacity:0;transform:scale(.5)}}13%{{opacity:1;transform:scale(1.1)}}14.5%,57%{{opacity:1;transform:scale(1)}}59%,100%{{opacity:0;transform:scale(.5)}}}}
.p{{transform:translate(470px,150px);animation:ptr {D}s infinite ease-in-out}}
@keyframes ptr{{0%,11%{{transform:translate(470px,150px)}}30%{{transform:translate(540px,172px)}}45%{{transform:translate(440px,158px)}}58%{{transform:translate(480px,162px)}}100%{{transform:translate(470px,150px)}}}}
.t1{{animation:t1 {D}s infinite}}.t2{{opacity:0;animation:t2 {D}s infinite}}
@keyframes t1{{0%,11%{{opacity:1}}12.5%,57.5%{{opacity:0}}59%,100%{{opacity:1}}}}
@keyframes t2{{0%,12%{{opacity:0}}13.5%,57%{{opacity:1}}58.5%,100%{{opacity:0}}}}
.ring{{transform-box:fill-box;transform-origin:center;animation:ring 1.4s infinite ease-out}}
.ring.b{{animation-delay:.7s}}
@keyframes ring{{0%{{transform:scale(.75);opacity:.8}}100%{{transform:scale(2.1);opacity:0}}}}
.bar{{transform-box:fill-box;transform-origin:center bottom;animation:bar .55s infinite alternate ease-in-out}}
@keyframes bar{{from{{transform:scaleY(.25)}}to{{transform:scaleY(1)}}}}
.rec{{animation:recd 1s infinite alternate}}
@keyframes recd{{from{{opacity:1}}to{{opacity:.35}}}}
.c1{{animation:c1 {D}s infinite}}.c2{{opacity:0;animation:c2 {D}s infinite}}.c3{{opacity:0;animation:c3 {D}s infinite}}
@keyframes c1{{0%,10%{{opacity:1}}12%,100%{{opacity:0}}}}
@keyframes c2{{0%,12%{{opacity:0}}14%,56%{{opacity:1}}58%,100%{{opacity:0}}}}
@keyframes c3{{0%,58%{{opacity:0}}60%,98%{{opacity:1}}100%{{opacity:0}}}}
.rv{{transform-box:fill-box;transform-origin:right center}}
.rv1{{animation:rv1 {D}s infinite steps(47,end)}}
.rv2{{animation:rv2 {D}s infinite steps(32,end)}}
@keyframes rv1{{0%,60%{{transform:scaleX(1)}}76%,100%{{transform:scaleX(0)}}}}
@keyframes rv2{{0%,77%{{transform:scaleX(1)}}88%,100%{{transform:scaleX(0)}}}}
@media (prefers-reduced-motion:reduce){{*{{animation:none!important}}.rv{{transform:scaleX(0)}}}}
"""
    x, y, w, h = 110, 60, 740, 270
    body = win(x, y, w, h, "infra", [(18, 62, "&gt; bump the staging cluster to 4 nodes", False), (18, 88, "● Planning terraform changes", True),
                                      (18, 110, "● Waiting for your approval", True), (18, 150, "&gt;", False)])
    body += f'<text class="m" x="{x+36}" y="{y+150}">Also keep a spare node for the payment service,</text>'
    body += f'<text class="m" x="{x+36}" y="{y+174}">and alert me if the apply fails.</text>'
    body += f'<rect class="rv rv1" x="{x+34}" y="{y+134}" width="410" height="22" fill="{BG}"/>'
    body += f'<rect class="rv rv2" x="{x+34}" y="{y+158}" width="290" height="22" fill="{BG}"/>'
    body += tag(x + 18, y, "Typing → Terminal", cls="t1") + tag(x + 18, y, "Dictating → Terminal", dot="#ef4444", cls="t2")
    micicon = ('<g transform="translate(14,18)"><circle r="24" fill="#2563eb" stroke="#fff" stroke-width="2.5"/>'
               '<rect x="-4.5" y="-12" width="9" height="15" rx="4.5" fill="#fff"/>'
               '<path d="M-9,-1 a9,9 0 0 0 18,0 M0,8 v5 M-4.5,13 h9" stroke="#fff" stroke-width="2" fill="none" stroke-linecap="round"/>'
               '<circle cx="17" cy="-17" r="6.5" fill="#ef4444" stroke="#fff" stroke-width="2" class="rec"/></g>')
    rings = '<circle class="ring" cx="14" cy="18" r="24" fill="none" stroke="#3b82f6" stroke-width="3"/><circle class="ring b" cx="14" cy="18" r="24" fill="none" stroke="#3b82f6" stroke-width="3"/>'
    bars = "".join(f'<rect class="bar" x="{52+i*9}" y="{2}" width="5" height="{22 if i in (1,3) else 16}" rx="2.5" fill="#2563eb" style="animation-delay:{i*0.11:.2f}s"/>' for i in range(5))
    body += f'<g class="p"><g class="arrow">{ARROW}</g><g class="micg">{rings}{micicon}<g transform="translate(0,6)">{bars}</g></g></g>'
    body += '<text class="cap c1" x="480" y="372">Not listening. Your pointer looks normal.</text>'
    body += '<text class="cap c2" x="480" y="372">Any app listening? Your pointer becomes a microphone.</text>'
    body += '<text class="cap c3" x="480" y="372">You stop. It switches back, and your words land where you were typing.</text>'
    return svg(960, 400, "Cursor Blip turns your pointer into a microphone while an app is listening",
               "The pointer becomes a pulsing microphone and the window tag says Dictating. When the mic stops it turns back and the dictated words appear.", css, body)


# ---------------------------------------------------------------- problem: what goes wrong without it
def problem():
    D = 12
    ticks = [("0:00", 0, 14), ("0:35", 14, 28), ("1:20", 28, 42), ("2:10", 42, 56), ("3:07", 56, 100)]
    css = f"""
.rv{{transform-box:fill-box;transform-origin:right center}}
.ty{{animation:ty {D}s infinite steps(33,end)}}
@keyframes ty{{0%,8%{{transform:scaleX(1)}}34%,100%{{transform:scaleX(0)}}}}
.r1{{animation:r1 {D}s infinite steps(40,end)}}
@keyframes r1{{0%,40%{{transform:scaleX(1)}}52%,100%{{transform:scaleX(0)}}}}
.r2{{animation:r2 {D}s infinite steps(28,end)}}
@keyframes r2{{0%,52%{{transform:scaleX(1)}}60%,100%{{transform:scaleX(0)}}}}
.oops{{opacity:0;animation:oops {D}s infinite}}
@keyframes oops{{0%,62%{{opacity:0;transform:translateY(6px)}}67%,96%{{opacity:1;transform:none}}99%,100%{{opacity:0}}}}
.wv{{animation:wv {D}s infinite}}
@keyframes wv{{0%,5%{{opacity:0}}8%,54%{{opacity:1}}58%,100%{{opacity:0}}}}
.b{{transform-box:fill-box;transform-origin:center;animation:b .62s infinite alternate ease-in-out}}
@keyframes b{{from{{transform:scaleY(.2)}}to{{transform:scaleY(1)}}}}
.gone{{opacity:0;animation:gone {D}s infinite}}
@keyframes gone{{0%,64%{{opacity:0}}70%,96%{{opacity:1}}99%,100%{{opacity:0}}}}
.mic0{{animation:mic0 {D}s infinite}}
@keyframes mic0{{0%,58%{{opacity:.55}}62%,96%{{opacity:1}}99%,100%{{opacity:.55}}}}
.slash{{opacity:0;animation:gone {D}s infinite}}
@media (prefers-reduced-motion:reduce){{*{{animation:none!important}}.rv{{transform:scaleX(0)}}.oops,.gone,.slash{{opacity:1}}}}
"""
    for i, (_, a, b) in enumerate(ticks):
        if a == 0:
            kf = f"0%,{b-0.1}%{{opacity:1}}{b}%,100%{{opacity:0}}"
        elif b == 100:
            kf = f"0%,{a-0.1}%{{opacity:0}}{a}%,100%{{opacity:1}}"
        else:
            kf = f"0%,{a-0.1}%{{opacity:0}}{a}%,{b-0.1}%{{opacity:1}}{b}%,100%{{opacity:0}}"
        css += f".k{i}{{opacity:0;animation:k{i} {D}s infinite}}@keyframes k{i}{{{kf}}}\n"
    # left card ---------------------------------------------------------
    lx, ly, lw, lh = 30, 84, 440, 250
    left = win(lx, ly, lw, lh, "infra", [(18, 56, "&gt; bump the staging cluster to 4 nodes", False), (18, 80, "● Planning terraform changes", True),
                                         (18, 100, "● Waiting for your approval", True), (18, 140, "&gt;", False)])
    left += f'<text class="m" x="{lx+36}" y="{ly+140}">Fix the checkout button on mobile</text>'
    left += f'<rect class="rv ty" x="{lx+34}" y="{ly+124}" width="300" height="22" fill="{BG}"/>'
    left += f'<text class="m" x="{lx+18}" y="{ly+172}">● I don\'t see a checkout button anywhere</text>'
    left += f'<rect class="rv r1" x="{lx+16}" y="{ly+156}" width="360" height="22" fill="{BG}"/>'
    left += f'<text class="m" x="{lx+34}" y="{ly+194}">in this infrastructure repo.</text>'
    left += f'<rect class="rv r2" x="{lx+16}" y="{ly+178}" width="300" height="22" fill="{BG}"/>'
    left += ('<g class="oops"><rect x="%d" y="%d" width="150" height="26" rx="13" fill="#ef4444"/>'
             '<text class="tg" x="%d" y="%d" text-anchor="middle">Wrong project</text></g>') % (lx + lw - 164, ly + 208, lx + lw - 89, ly + 225)
    # right card --------------------------------------------------------
    rx, ry, rw, rh = 490, 84, 440, 250
    right = win(rx, ry, rw, rh, "infra", [(18, 56, "&gt;", False)])
    right += f'<rect class="bl" x="{rx+36}" y="{ry+43}" width="8" height="17" fill="#c9f5df"/>'
    # timer
    for i, (t, a, b) in enumerate(ticks):
        right += f'<text class="k{i}" x="{rx+rw/2}" y="{ry+142}" text-anchor="middle" style="font-size:62px;font-weight:700;fill:#e9fbf3;font-family:{SANS}">{t}</text>'
    right += f'<text x="{rx+rw/2}" y="{ry+168}" text-anchor="middle" style="font-size:13px;fill:#8fa89d">talking</text>'
    bars = "".join(f'<rect class="b" x="{rx+40+i*13.5}" y="{ry+190}" width="6" height="34" rx="3" fill="#5eead4" style="animation-delay:{(i*37 % 11)*0.06:.2f}s"/>' for i in range(28))
    right += f'<g class="wv">{bars}</g>'
    right += f'<text class="gone" x="{rx+rw/2}" y="{ry+216}" text-anchor="middle" style="font-size:20px;font-weight:700;fill:#ff7b7b;font-family:{SANS}">Nothing was captured.</text>'
    # mic icon in the title bar
    right += (f'<g class="mic0" transform="translate({rx+rw-26},{ry+14})"><rect x="-3" y="-7" width="6" height="10" rx="3" fill="#cbd5d0"/>'
              '<path d="M-6,0 a6,6 0 0 0 12,0 M0,6 v3" stroke="#cbd5d0" stroke-width="1.5" fill="none" stroke-linecap="round"/></g>')
    right += f'<g class="slash"><path d="M{rx+rw-34},{ry+22} l16,-16" stroke="#ef4444" stroke-width="2.6" stroke-linecap="round"/></g>'
    body = ('<text class="cap" x="250" y="52">Right instruction. Wrong project.</text>'
            '<text class="cap" x="710" y="52">Brilliant idea. Mic was off.</text>' + left + right
            + '<text class="cap" x="480" y="388" style="font-size:17px;font-weight:500;fill:#3b4a5c">Every developer running more than one session has done both.</text>')
    return svg(960, 420, "Two mistakes Cursor Blip prevents",
               "Left: an instruction typed into the wrong coding session. Right: three minutes of talking while dictation was off, so nothing was captured.", css, body)


for name, fn in (("hero", hero), ("mic", mic), ("problem", problem)):
    p = OUT / f"{name}.svg"
    p.write_text(fn(), encoding="utf-8")
    print(name, p.stat().st_size, "bytes")
