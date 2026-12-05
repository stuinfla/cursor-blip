#!/bin/bash
# Take P: the problem. Cursor Blip OFF; the instruction meant for web-app is typed into the infra window.
T=/Users/stuartkerr/Code/CursorFinder/Tools
pkill -f "Cursor Blip.app/Contents/MacOS"; sleep 1
osascript -l JavaScript $T/pre.js
sleep 0.5
rm -f /tmp/stg/takeP.mov
/usr/sbin/screencapture -v -V 13 -R100,100,1280,720 /tmp/stg/takeP.mov &
sleep 1.8
osascript $T/typeP.scpt
sleep 0.6
osascript -e 'tell application "System Events" to key code 36'
wait
echo done
