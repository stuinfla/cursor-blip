#!/usr/bin/env python3
"""Assemble the 30-second Cursor Blip video from real screen recordings, real Settings
screenshots and the narration in build/audio. Run: render-final.py"""
import pathlib, subprocess, sys
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
B = ROOT / "build"
F = B / "final"
F.mkdir(parents=True, exist_ok=True)
FF = "/opt/homebrew/bin/ffmpeg"
MG = "/opt/homebrew/bin/magick"
W, H = 1920, 1080
PX, PW = 620, 1240

FONT = '<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,800&family=Instrument+Sans:wght@500;600&display=swap" rel="stylesheet">'
BASE = FONT + """<style>html,body{margin:0}body{width:1920px;height:1080px;position:relative;overflow:hidden;font-family:'Instrument Sans',sans-serif;color:#12201a}
.brand{position:absolute;left:80px;top:62px;display:flex;align-items:center;gap:16px;font:800 34px 'Bricolage Grotesque';letter-spacing:-.01em}
.brand i{width:38px;height:38px;border-radius:50%;border:5px solid #22d98a;box-shadow:0 0 0 9px rgba(34,217,138,.22)}
.cap{position:absolute;left:80px;width:490px;top:50%;transform:translateY(-50%);font:800 66px/1.03 'Bricolage Grotesque';letter-spacing:-.035em}
.big{position:absolute;inset:0;display:flex;flex-direction:column;justify-content:center;padding-left:200px;font:800 150px/.98 'Bricolage Grotesque';letter-spacing:-.045em}
.mute{position:absolute;right:230px;top:50%;transform:translateY(-50%);width:300px;height:300px;border-radius:50%;background:#18241f;display:flex;align-items:center;justify-content:center;box-shadow:0 40px 80px -30px rgba(0,0,0,.5)}
.mute:after{content:'';position:absolute;right:20px;top:20px;width:46px;height:46px;border-radius:50%;background:#ff4b4b;box-shadow:0 0 0 8px #18241f}
</style>"""

def png(page, name, body, bg=True, transparent=True):
    page.set_content(BASE + (f"<body style='background:{'linear-gradient(135deg,#f4f7f3,#e6eee8)' if bg else 'transparent'}'>" if bg else "<body style='background:transparent'>") + body)
    page.evaluate("document.fonts.ready")
    page.wait_for_timeout(700)
    page.screenshot(path=str(F / name), omit_background=not bg)

BRAND = "<div class='brand'><i></i>Cursor Blip</div>"
MIC = "<svg viewBox='0 0 24 24' width='150' height='150' fill='none' stroke='#fff' stroke-width='1.6' stroke-linecap='round'><rect x='9' y='3' width='6' height='11' rx='3' fill='#fff'/><path d='M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M8.5 21h7'/></svg>"
with sync_playwright() as p:
    br = p.chromium.launch(channel="chrome")
    pg = br.new_page(viewport={"width": W, "height": H})
    png(pg, "bg.png", BRAND)
    png(pg, "c1.png", "<div class='cap'>Six coding sessions open. Which one gets your words?</div>", bg=False)
    png(pg, "c2.png", "<div class='cap'>Which one is listening? Is dictation even on?</div>", bg=False)
    png(pg, "c3.png", "<div class='big'>Your best idea,<br>explained to a mic<br>that was off.</div><div class='mute'>" + MIC + "</div>", bg=False)
    png(pg, "c4.png", "<div class='cap'>The session you're typing in glows.</div>", bg=False)
    png(pg, "c5.png", "<div class='cap'>Mic on? Your pointer becomes a microphone.</div>", bg=False)
    png(pg, "c6.png", "<div class='cap'>Outline, caret and pointer. Always where you're typing.</div>", bg=False)
    end = BRAND.replace("<div class='brand'>", "<div class='brand' style='display:none'>") + """
<div style='position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:34px'>
<div style="display:flex;align-items:center;gap:36px;font:800 170px 'Bricolage Grotesque';letter-spacing:-.045em"><i style='width:150px;height:150px;border-radius:50%;border:16px solid #22d98a;box-shadow:0 0 0 30px rgba(34,217,138,.22)'></i>Cursor Blip</div>
<div style='font-size:48px;font-weight:600;color:#33433b'>Know where your words are going.</div>
<div style='margin-top:14px;background:#22d98a;border-radius:28px;padding:26px 56px;font-size:54px;font-weight:600'>stuinfla.github.io/cursor-blip</div>
<div style='font-size:34px;color:#52605a'>Free for Mac. Open source.</div></div>"""
    png(pg, "end.png", end)
    br.close()

def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        print(" ".join(map(str, cmd)), r.stderr[-1500:], file=sys.stderr)
        sys.exit(1)

def panel_assets(name, w, h):
    run([MG, "-size", f"{w}x{h}", "xc:black", "-fill", "white", "-draw", f"roundrectangle 0,0,{w-1},{h-1} 30,30", str(F / f"{name}_mask.png")])
    run([MG, "-size", f"{w+200}x{h+200}", "xc:none", "-fill", "black", "-draw", f"roundrectangle 100,130,{w+99},{h+129} 30,30", "-blur", "0x36", "-channel", "A", "-evaluate", "multiply", "0.38", "+channel", str(F / f"{name}_shadow.png")])

def scene(idx, dur, caps, footage=None, still=None, full=None):
    """caps: list of (png, start, end). footage: (file, ss, src_dur)."""
    out = F / f"s{idx}.tmp.mp4"
    args = [FF, "-y", "-loglevel", "error"]
    n = 0
    if full:
        args += ["-loop", "1", "-framerate", "30", "-t", str(dur), "-i", str(F / full)]
        fc = "[0:v]format=yuv420p[v]"
        n = 1
        args += ["-an", "-filter_complex", fc, "-map", "[v]"]
    else:
        args += ["-loop", "1", "-framerate", "30", "-t", str(dur), "-i", str(F / "bg.png")]
        fc = []
        n = 1
        last = "[0:v]"
        if footage or still:
            if footage:
                f, ss, sd = footage
                ph = round(PW * 640 / 1040)
                pname = "foot"
                panel_assets(pname, PW, ph)
                args += ["-ss", str(ss), "-t", str(sd), "-i", str(f)]
                src = f"[{n}:v]fps=30,setpts=(PTS-STARTPTS)*{dur/sd:.5f},scale={PW}:{ph}:flags=lanczos,format=rgba[ft]"
            else:
                ph = round(PW * 540 / 1160)
                pname = "still"
                panel_assets(pname, PW, ph)
                args += ["-loop", "1", "-framerate", "30", "-t", str(dur), "-i", str(still)]
                src = f"[{n}:v]scale={PW}:{ph}:flags=lanczos,format=rgba[ft]"
            n += 1
            args += ["-loop", "1", "-framerate", "30", "-t", str(dur), "-i", str(F / f"{pname}_mask.png")]
            mi = n; n += 1
            args += ["-loop", "1", "-framerate", "30", "-t", str(dur), "-i", str(F / f"{pname}_shadow.png")]
            si = n; n += 1
            py = round((H - ph) / 2) + 6
            fc.append(src)
            fc.append(f"[{mi}:v]format=gray[mk]")
            fc.append("[ft][mk]alphamerge[fm]")
            fc.append(f"{last}[{si}:v]overlay={PX-100}:{py-100}:format=auto[b1]")
            fc.append(f"[b1][fm]overlay={PX}:{py}:format=auto[b2]")
            last = "[b2]"
        for k, (cp, s, e) in enumerate(caps):
            args += ["-loop", "1", "-framerate", "30", "-t", str(dur), "-i", str(F / cp)]
            fc.append(f"[{n}:v]format=rgba,fade=t=in:st={s}:d=0.4:alpha=1,fade=t=out:st={e-0.4}:d=0.4:alpha=1[c{k}]")
            fc.append(f"{last}[c{k}]overlay=0:0:format=auto[o{k}]")
            last = f"[o{k}]"
            n += 1
        fc.append(f"{last}format=yuv420p[v]")
        args += ["-an", "-filter_complex", ";".join(fc), "-map", "[v]"]
    args += ["-t", str(dur), "-r", "30", "-c:v", "libx264", "-crf", "18", "-preset", "veryfast", "-pix_fmt", "yuv420p", str(out)]
    run(args)
    out.rename(F / f"s{idx}.mp4")
    print("scene", idx, "ok", flush=True)

A, BB = "/tmp/takeA.mov", "/tmp/takeB.mov"
scene(1, 8.2, [("c1.png", 0.2, 3.9), ("c2.png", 4.2, 8.0)], footage=(A, 0.4, 7.6))
scene(2, 4.0, [("c3.png", 0.1, 3.9)])
scene(3, 4.6, [("c4.png", 0.2, 4.4)], footage=(BB, 2.6, 4.6))
run([MG, str(B / "shots" / "settings.png"), "-crop", "1160x540+40+672", "+repage", str(F / "mic.png")])
scene(4, 4.8, [("c5.png", 0.2, 4.6)], still=F / "mic.png")
scene(5, 3.9, [("c6.png", 0.2, 3.7)], footage=(BB, 10.0, 3.9))
scene(6, 4.5, [], full="end.png")

lst = F / "list.txt"
lst.write_text("".join(f"file 's{i}.mp4'\n" for i in range(1, 7)))
run([FF, "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-c", "copy", str(F / "silent.mp4")])
A_ = B / "audio"
cues = [("v1", 0.4), ("v2", 4.0), ("v3", 8.4), ("v4", 12.4), ("v5", 17.0), ("v6", 25.9)]
ins, fl = [], []
for i, (v, t) in enumerate(cues):
    ins += ["-i", str(A_ / f"{v}.mp3")]
    fl.append(f"[{i}]adelay={int(t*1000)}|{int(t*1000)}[a{i}]")
mix = "".join(f"[a{i}]" for i in range(len(cues)))
fl.append(f"{mix}amix=inputs={len(cues)}:normalize=0,apad=whole_dur=30,atrim=0:30,loudnorm=I=-16:TP=-1.5[o]")
run([FF, "-y", "-loglevel", "error", *ins, "-filter_complex", ";".join(fl), "-map", "[o]", "-ar", "44100", "-ac", "2", str(F / "voice.m4a")])
run([FF, "-y", "-loglevel", "error", "-i", str(F / "silent.mp4"), "-i", str(F / "voice.m4a"), "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", "-shortest", str(F / "cursor-blip.mp4")])
print("done")
