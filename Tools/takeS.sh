#!/bin/bash
# Take S: the fix. Cursor Blip ON: outline hops between sessions, mic goes live (real mic-in-use), stops, words land.
T=/Users/stuartkerr/Code/CursorFinder/Tools
B=/Users/stuartkerr/Code/CursorFinder/build/stg
rm -f /tmp/stg/mic.go /tmp/stg/mic.stop /tmp/stg/dictate.txt /tmp/stg/takeS.mov /tmp/stg/mic.log
open "/Users/stuartkerr/Applications/Cursor Blip.app"; sleep 3.5
/opt/homebrew/opt/python@3.11/bin/python3.11 $T/micuse.py > /tmp/stg/mic.log 2>&1 &
for i in $(seq 1 100); do grep -q ready /tmp/stg/mic.log 2>/dev/null && break; sleep 0.2; done
osascript -l JavaScript $T/pre.js
sleep 0.6
/usr/sbin/screencapture -v -V 19 -R100,100,1280,720 /tmp/stg/takeS.mov &
osascript -l JavaScript $T/hop.js          # ~6.4 s
sleep 0.6
touch /tmp/stg/mic.go                      # mic goes live
osascript -l JavaScript $T/drift.js &      # pointer drifts while listening (~5.4 s)
sleep 4.6
touch /tmp/stg/mic.stop                    # mic off
sleep 1.0
cp $B/dictation.txt /tmp/stg/dictate.txt   # the words land
wait
echo done
