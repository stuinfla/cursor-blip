#!/usr/bin/env python3
"""Assemble the ~47 s Cursor Blip video (v2): real footage of the wrong-project mistake and the fix,
the dark "mic was off" scene from Tools/video2_act2.py, captions, and Stuart's cloned-voice narration
(build/audio2/n1..n11.mp3). Run with python3.11 after video2_act2.py has rendered build/final2/act2.
Usage: render-v2.py [assets|scenes|audio|all]"""
import pathlib, subprocess, sys
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
B = ROOT / "build"
F = B / "final2"
F.mkdir(parents=True, exist_ok=True)
FF, MG = "/opt/homebrew/bin/ffmpeg", "/opt/homebrew/bin/magick"
W, H = 1920, 1080
PW, PH_, PX, PY = 1280, 720, 320, 70
FONTS = "../../docs/fonts"
TAKE_P, TAKE_S = B / "takeP.mov", B / "takeS.mov"
total = 47.0

CSS = """<style>
@font-face{font-family:CG;src:url(%(f)s/cormorant-garamond-v1.woff2);font-weight:300 700}
@font-face{font-family:CG;font-style:italic;src:url(%(f)s/cormorant-garamond-italic-v1.woff2);font-weight:300 700}
@font-face{font-family:DM;src:url(%(f)s/dm-sans-v2.woff2);font-weight:300 700}
html,body{margin:0}body{width:1920px;height:1080px;position:relative;overflow:hidden;color:#f5f2ed;font-family:DM,sans-serif}
.glow{position:absolute;inset:0;background:radial-gradient(1000px 620px at 50% 40%,rgba(201,162,39,.13),transparent 70%),radial-gradient(800px 520px at 90% 100%,rgba(45,212,191,.09),transparent 70%),#0a0a0a}
.brand{position:absolute;left:80px;top:62px;display:flex;align-items:center;gap:16px;font:600 30px DM;letter-spacing:.01em}
.brand i{width:30px;height:30px;border-radius:50%;border:4px solid #2dd4bf;box-shadow:0 0 0 7px rgba(45,212,191,.2)}
.cap{position:absolute;left:0;right:0;top:838px;text-align:center;font:italic 500 62px/1.1 CG;letter-spacing:.005em;text-shadow:0 2px 30px rgba(0,0,0,.8)}
</style>""".replace("%(f)s", FONTS)

CAPS = {
    "c1": "Six coding sessions. Every window looks the same.",
    "c2": "You type the perfect instruction. Into the wrong project.",
    "c3": "Every developer has done this.",
    "c4": "The window you’re typing in lights up.",
    "c5": "Mic goes live. Your pointer becomes a microphone.",
    "c6": "You stop. Your words land where you were.",
}
END = """<div class=glow></div><div style='position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:30px'>
<div style="display:flex;align-items:center;gap:44px;font:500 190px CG;letter-spacing:-.005em"><i style='width:128px;height:128px;border-radius:50%;border:15px solid #2dd4bf;box-shadow:0 0 0 26px rgba(45,212,191,.2),0 0 140px 30px rgba(45,212,191,.22)'></i>Cursor Blip</div>
<div style='font:italic 400 58px CG;color:#d9d3c7'>Know where your words are going.</div>
<div style='margin-top:26px;background:#c9a227;color:#0a0a0a;border-radius:60px;padding:24px 62px;font:600 46px DM'>stuinfla.github.io/cursor-blip</div>
<div style='font:400 32px DM;color:#9d978b;margin-top:6px'>Free for Mac. Open source.</div></div>"""


def run(cmd):
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True)
    if r.returncode:
        print(" ".join(map(str, cmd))[:400], r.stderr[-1500:], file=sys.stderr)
        sys.exit(1)


def assets():
    with sync_playwright() as p:
        br = p.chromium.launch(channel="chrome")
        pg = br.new_page(viewport={"width": W, "height": H})

        def shot(name, body, transparent):
            f = F / f"{name}.html"
            f.write_text("<!doctype html><meta charset=utf-8>" + CSS + f"<body style='background:{'transparent' if transparent else '#0a0a0a'}'>" + body)
            pg.goto(f.as_uri())
            pg.evaluate("document.fonts.ready")
            pg.wait_for_timeout(500)
            pg.screenshot(path=str(F / f"{name}.png"), omit_background=transparent)

        shot("bg", "<div class=glow></div><div class=brand><i></i>Cursor Blip</div>", False)
        for k, t in CAPS.items():
            shot(k, f"<div class=cap>{t}</div>", True)
        shot("end", END, False)
        br.close()
    run([MG, "-size", f"{PW}x{PH_}", "xc:black", "-fill", "white", "-draw", f"roundrectangle 0,0,{PW-1},{PH_-1} 26,26", F / "mask.png"])
    run([MG, "-size", f"{PW+200}x{PH_+200}", "xc:none", "-fill", "black", "-draw", f"roundrectangle 100,135,{PW+99},{PH_+134} 26,26", "-blur", "0x40", "-channel", "A", "-evaluate", "multiply", "0.7", "+channel", F / "shadow.png"])
    print("assets ok", flush=True)


def scene(name, dur, caps, src=None, ss=0, sd=0, ps=0.0, pe=0.0, fin=0.0, fout=0.0, frames=None, still=None):
    out = F / f"{name}.tmp.mp4"
    a = [FF, "-y", "-loglevel", "error"]
    fc = []
    if frames:
        a += ["-framerate", "30", "-i", F / "act2" / "f_%04d.jpg"]
        last = "[0:v]"
        n = 1
    elif still:
        a += ["-loop", "1", "-framerate", "30", "-t", dur, "-i", F / still]
        last = "[0:v]"
        n = 1
    else:
        a += ["-loop", "1", "-framerate", "30", "-t", dur, "-i", F / "bg.png"]
        a += ["-ss", ss, "-t", sd, "-i", src]
        a += ["-loop", "1", "-framerate", "30", "-t", dur, "-i", F / "mask.png"]
        a += ["-loop", "1", "-framerate", "30", "-t", dur, "-i", F / "shadow.png"]
        tp = f"tpad=start_duration={ps}:start_mode=clone:stop_duration={pe}:stop_mode=clone," if (ps or pe) else ""
        fc.append(f"[1:v]{tp}fps=30,scale={PW}:{PH_}:flags=lanczos,format=rgba[ft]")
        fc.append("[2:v]format=gray[mk]")
        fc.append("[ft][mk]alphamerge[fm]")
        fc.append(f"[0:v][3:v]overlay={PX-100}:{PY-100}:format=auto[b1]")
        fc.append(f"[b1][fm]overlay={PX}:{PY}:format=auto[b2]")
        last = "[b2]"
        n = 4
    for k, (cp, s, e) in enumerate(caps):
        a += ["-loop", "1", "-framerate", "30", "-t", dur, "-i", F / f"{cp}.png"]
        fc.append(f"[{n}:v]format=rgba,fade=t=in:st={s}:d=0.45:alpha=1,fade=t=out:st={e-0.45}:d=0.45:alpha=1[c{k}]")
        fc.append(f"{last}[c{k}]overlay=0:0:format=auto[o{k}]")
        last = f"[o{k}]"
        n += 1
    tail = "format=yuv420p"
    if fin:
        tail += f",fade=t=in:st=0:d={fin}"
    if fout:
        tail += f",fade=t=out:st={dur-fout}:d={fout}"
    fc.append(f"{last}{tail}[v]")
    a += ["-filter_complex", ";".join(fc), "-map", "[v]", "-t", dur, "-r", "30", "-c:v", "libx264", "-crf", "18", "-preset", "veryfast", "-pix_fmt", "yuv420p", "-an", out]
    run(a)
    out.rename(F / f"{name}.mp4")
    print("scene", name, "ok", flush=True)


def scenes():
    scene("s1", 13.2, [("c1", 0.4, 4.8), ("c2", 5.4, 9.9), ("c3", 10.6, 13.0)], src=TAKE_P, ss=0, sd=8.6, ps=3.2, pe=1.4, fin=0.6)
    scene("s2", 11.8, [], frames=True)
    scene("s3", 16.2, [("c4", 0.3, 4.4), ("c5", 6.8, 10.9), ("c6", 12.2, 16.0)], src=TAKE_S, ss=0, sd=16.2, fin=0.5, fout=0.4)
    scene("s4", 5.8, [], still="end.png", fin=0.6, fout=0.8)
    (F / "list.txt").write_text("".join(f"file 's{i}.mp4'\n" for i in range(1, 5)))
    run([FF, "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", F / "list.txt", "-c", "copy", F / "silent.mp4"])
    print("silent ok", flush=True)


def audio():
    A = B / "audio2"
    cues = [("n1", 0.4), ("n2", 5.4), ("n3", 10.6), ("n4", 13.7), ("n5", 18.2), ("n6", 21.0), ("n7", 23.0), ("n8", 25.3), ("n9", 31.8), ("n10", 37.2), ("n11", 41.8)]
    a = [FF, "-y", "-loglevel", "error"]
    fc = []
    for i, (v, t) in enumerate(cues):
        a += ["-i", A / f"{v}.mp3"]
        ms = int(t * 1000)
        fc.append(f"[{i}]adelay={ms}|{ms}[a{i}]")
    mix = "".join(f"[a{i}]" for i in range(len(cues)))
    fc.append(f"{mix}amix=inputs={len(cues)}:normalize=0,apad=whole_dur={total},atrim=0:{total},loudnorm=I=-16:TP=-1.5,aformat=sample_rates=44100:channel_layouts=stereo[v]")
    k = len(cues)
    for j, f in enumerate((110, 165, 220)):
        a += ["-f", "lavfi", "-t", total, "-i", f"sine=f={f}:r=44100"]
    fc.append(f"[{k}][{k+1}][{k+2}]amix=inputs=3:normalize=0,lowpass=f=500,tremolo=f=0.18:d=0.35,volume=0.05,afade=t=in:d=3,afade=t=out:st={total-4}:d=4,aformat=channel_layouts=stereo[pad]")
    a += ["-f", "lavfi", "-t", 0.5, "-i", "sine=f=1175:r=44100", "-f", "lavfi", "-t", 0.5, "-i", "sine=f=880:r=44100"]
    c1, c2 = k + 3, k + 4
    fc.append(f"[{c1}]afade=t=out:st=0.03:d=0.45,volume=0.14,adelay=33400|33400,apad=whole_dur={total},atrim=0:{total},aformat=channel_layouts=stereo[ch1]")
    fc.append(f"[{c2}]afade=t=out:st=0.03:d=0.45,volume=0.12,adelay=37700|37700,apad=whole_dur={total},atrim=0:{total},aformat=channel_layouts=stereo[ch2]")
    fc.append("[v][pad][ch1][ch2]amix=inputs=4:normalize=0[o]")
    a += ["-filter_complex", ";".join(fc), "-map", "[o]", "-ar", "44100", "-ac", "2", F / "audio.m4a"]
    run(a)
    run([FF, "-y", "-loglevel", "error", "-i", F / "silent.mp4", "-i", F / "audio.m4a", "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", "-shortest", F / "cursor-blip.mp4"])
    print("audio ok", flush=True)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("assets", "all"):
        assets()
    if what in ("scenes", "all"):
        scenes()
    if what in ("audio", "all"):
        audio()
    print("done", flush=True)
