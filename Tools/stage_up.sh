#!/bin/bash
# Put up the backdrop and three demo coding sessions (own windows only) in screen region 100,100 1280x720.
# Usage: stage_up.sh   |   stage_up.sh down
S=/tmp/stg
T=/Users/stuartkerr/Code/CursorFinder/build/stg
PIDS=$S/pids
if [ -f $PIDS ]; then xargs kill < $PIDS 2>/dev/null; rm -f $PIDS; fi
[ "$1" = "down" ] && exit 0
rm -f $S/dictate.txt
# backdrop level 1; demo windows level 2 (above it, below nothing of the user's apps being touched)
$S/backdrop 100 100 1280 720 900 & echo $! >> $PIDS
sleep 1
# title x y w h style text level reply dictation   (y is Cocoa: 1890 - (top + height))
$S/a/Ghostty  api-server 150  1380 640 360 dark $T/api.txt   2 & echo $! >> $PIDS
sleep 0.5
$S/b/Warp     web-app    700  1330 640 360 dark $T/web.txt   2 & echo $! >> $PIDS
sleep 0.5
$S/c/Terminal infra      380  1130 700 360 dark $T/infra.txt 2 $T/reply.txt $S/dictate.txt & echo $! >> $PIDS
sleep 1.5
echo staged
