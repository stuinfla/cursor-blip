#!/usr/bin/env python3
"""Cursor Blip video v2, act 2 ("three minutes of talking, mic was off") plus the bridge title.
Renders build/final2/act2/f_%04d.jpg at 30 fps, 11.8 s. Run with python3.11 (Playwright)."""
import pathlib, sys
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "final2"
FR = OUT / "act2"
FR.mkdir(parents=True, exist_ok=True)
FONTS = "../../docs/fonts"
DUR, FPS = 11.8, 30

HTML = """<!doctype html><meta charset=utf-8><style>
@font-face{font-family:CG;src:url(%(f)s/cormorant-garamond-v1.woff2);font-weight:300 700}
@font-face{font-family:CG;font-style:italic;src:url(%(f)s/cormorant-garamond-italic-v1.woff2);font-weight:300 700}
@font-face{font-family:DM;src:url(%(f)s/dm-sans-v2.woff2);font-weight:300 700}
html,body{margin:0}
body{width:1920px;height:1080px;position:relative;overflow:hidden;background:#0a0a0a;color:#f5f2ed;font-family:DM,sans-serif}
.glow{position:absolute;inset:0;background:radial-gradient(900px 560px at 50% 52%,rgba(201,162,39,.13),transparent 70%),radial-gradient(700px 500px at 88% 96%,rgba(45,212,191,.07),transparent 70%)}
.vig{position:absolute;inset:0;background:radial-gradient(ellipse at center,transparent 55%,rgba(0,0,0,.55) 100%)}
.brand{position:absolute;left:80px;top:62px;display:flex;align-items:center;gap:16px;font:600 30px DM;letter-spacing:.01em;color:#f5f2ed}
.brand i{width:30px;height:30px;border-radius:50%;border:4px solid #2dd4bf;box-shadow:0 0 0 7px rgba(45,212,191,.2)}
#timer{position:absolute;left:0;right:0;top:130px;text-align:center;font:500 150px CG;letter-spacing:.02em;font-variant-numeric:lining-nums tabular-nums}
#tl{position:absolute;left:0;right:0;top:300px;text-align:center;font:italic 400 34px CG;color:#b8b2a6}
.ph{position:absolute;white-space:nowrap;transform:translate(-50%,-50%);font:italic 500 42px CG;color:#f5f2ed;text-shadow:0 0 30px rgba(201,162,39,.35)}
#bars{position:absolute;left:0;right:0;top:760px;height:240px}
.b{position:absolute;width:10px;border-radius:5px;transform:translateY(-50%)}
#mic{position:absolute;left:810px;top:360px;width:300px;height:300px;opacity:0}
#mt{position:absolute;left:0;right:0;top:690px;text-align:center;font:600 38px DM;color:#ff6b6b;opacity:0;letter-spacing:.02em}
#zero{position:absolute;left:0;right:0;top:430px;text-align:center;font:500 130px CG;opacity:0;font-variant-numeric:lining-nums}
#bridge{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;gap:44px;opacity:0;background:#0a0a0a}
#bridge i{width:96px;height:96px;border-radius:50%;border:11px solid #2dd4bf;box-shadow:0 0 0 20px rgba(45,212,191,.2),0 0 120px 30px rgba(45,212,191,.25)}
#bridge span{font:500 118px CG;letter-spacing:.005em}
</style><body><div class=glow></div><div class=brand><i></i>Cursor Blip</div>
<div id=timer>0:00</div><div id=tl>you, talking</div><div id=ph></div><div id=bars></div>
<svg id=mic viewBox="0 0 24 24" fill="none" stroke="#f5f2ed" stroke-width="1.1" stroke-linecap="round"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M8.5 21h7"/><path d="M4 4l16 16" stroke="#ff6b6b" stroke-width="1.5"/></svg>
<div id=mt>Mic off</div><div id=zero>0 words captured.</div><div class=vig></div>
<div id=bridge><i></i><span>Cursor Blip fixes both.</span></div>
<script>
const PH=[["the retry logic should back off, exponentially…",540,680,0.5,3.2],["keep a spare node for the payment service…",540,680,1.4,3.2],["split the checkout into two steps…",540,680,2.3,3.2],["…and write the tests first this time.",540,680,3.0,3.2],
["and cache the config so it never re-fetches…",1380,680,0.9,3.2],["alert me if the apply fails…",1380,680,1.8,3.2],["oh, and handle the timeout case…",1380,680,2.7,3.2],["…plus a rollback plan, too.",1380,680,3.5,3.2]];
const ph=document.getElementById('ph');PH.forEach((p,i)=>{const d=document.createElement('div');d.className='ph';d.id='p'+i;d.textContent=p[0];ph.appendChild(d)});
const bars=document.getElementById('bars');const N=64;for(let i=0;i<N;i++){const d=document.createElement('div');d.className='b';d.id='b'+i;d.style.left=(960+(i-31.5)*26-5)+'px';d.style.top='110px';bars.appendChild(d)}
const cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x));const ramp=(t,a,b)=>cl((t-a)/(b-a));
const mix=(a,b,k)=>a+(b-a)*k;
function render(t){
 const act=t<0.4?0.03:(t<5.0?1:(t<5.4?1-(t-5.0)/0.4:0));
 for(let i=0;i<N;i++){const e=Math.abs(Math.sin(i*0.55+t*9.1))*Math.abs(Math.sin(i*0.21-t*5.3+1.3));const env=Math.exp(-Math.pow((i-31.5)/22,2));
  const h=10+act*env*(24+190*e);const el=document.getElementById('b'+i);el.style.height=h+'px';
  const k=1-act;const r=mix(201,90,k),g=mix(162,90,k),b=mix(39,90,k);el.style.background='rgb('+r+','+g+','+b+')';el.style.opacity=mix(1,.7,k)}
 const x=ramp(t,0.4,5.0);const e=x*x*(3-2*x);const s=Math.round(192*e);
 const T=document.getElementById('timer');T.textContent=Math.floor(s/60)+':'+String(s%60).padStart(2,'0');
 const tOp=1-ramp(t,7.4,7.9);T.style.opacity=tOp;document.getElementById('tl').style.opacity=tOp*ramp(t,0.3,0.8);
 PH.forEach((p,i)=>{const d=document.getElementById('p'+i);const b=p[3],L=p[4];const o=cl(Math.min((t-b)/0.5,(b+L-t)/0.9));d.style.opacity=o;
  d.style.left=p[1]+'px';d.style.top=(p[2]-260*cl((t-b)/L))+'px';d.style.filter='blur('+(1-o)*3+'px)'});
 const mo=ramp(t,6.0,6.6)*(1-ramp(t,7.4,7.9));document.getElementById('mic').style.opacity=mo;document.getElementById('mt').style.opacity=mo;
 const z=ramp(t,8.1,8.7)*(1-ramp(t,9.2,9.7));document.getElementById('zero').style.opacity=z;
 document.getElementById('bars').style.opacity=1-ramp(t,7.4,7.9);
 const br=ramp(t,9.8,10.4);const B=document.getElementById('bridge');B.style.opacity=br;
}
</script>"""

page_html = OUT / "act2.html"
page_html.write_text(HTML.replace("%(f)s", FONTS))
n = int(round(DUR * FPS))
only = [int(a) for a in sys.argv[1:]]
with sync_playwright() as p:
    br = p.chromium.launch(channel="chrome")
    pg = br.new_page(viewport={"width": 1920, "height": 1080})
    pg.goto(page_html.as_uri())
    pg.evaluate("document.fonts.ready")
    pg.wait_for_timeout(800)
    for i in (only or range(n)):
        pg.evaluate(f"render({i / FPS})")
        pg.screenshot(path=str(FR / f"f_{i + 1:04d}.jpg"), type="jpeg", quality=92)
        if i % 30 == 0:
            print("frame", i, flush=True)
    br.close()
print("done", flush=True)
