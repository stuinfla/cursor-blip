#!/usr/bin/env python3
"""Generate the Cursor Blip narration lines in Stuart's own ElevenLabs cloned voice.
The API key is read from the environment or from IsoVision-AI/.env and never printed.
Usage: narrate.py [only-line-id ...]   -> build/audio2/<id>.mp3 and a durations table."""
import json, os, pathlib, subprocess, sys, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "audio2"
OUT.mkdir(parents=True, exist_ok=True)
VOICE = "gUDeylATGBuSpKdg8H8h"  # "Stuart Kerr", cloned

LINES = {
    "n1": "I run a lot of AI coding sessions at once. And every window looks exactly the same.",
    "n2": "So you type the perfect instruction... and send it to the wrong project.",
    "n3": "Every developer has done this.",
    "n4": "Or you start talking. Three minutes. Your whole idea, explained perfectly.",
    "n5": "Then you look up... and the mic was never on.",
    "n6": "Gone. All of it.",
    "n7": "Cursor Blip fixes both.",
    "n8": "The window you're typing in lights up. You always know where your words are going.",
    "n9": "And when your mic goes live, your pointer turns into a microphone. You can see it listening.",
    "n10": "When you stop... your words land right where you were.",
    "n11": "Cursor Blip. Free for Mac.",
}

key = os.environ.get("ELEVENLABS_API_KEY")
if not key:
    for ln in (pathlib.Path.home() / "Code/IsoVision-AI/.env").read_text().splitlines():
        if ln.startswith("ELEVENLABS_API_KEY="):
            key = ln.split("=", 1)[1].strip().strip('"').strip("'")
assert key, "no ElevenLabs key"

only = sys.argv[1:] or list(LINES)
for k in only:
    body = json.dumps({
        "text": LINES[k],
        "model_id": "eleven_multilingual_v2",
        "voice_settings": {"stability": 0.38, "similarity_boost": 0.85, "style": 0.35, "use_speaker_boost": True},
    }).encode()
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE}?output_format=mp3_44100_128",
        data=body, headers={"xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    with urllib.request.urlopen(req, timeout=60) as r:
        (OUT / f"{k}.mp3").write_bytes(r.read())
    d = subprocess.run(["/opt/homebrew/bin/ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(OUT / f"{k}.mp3")],
                       capture_output=True, text=True).stdout.strip()
    print(k, d, flush=True)
