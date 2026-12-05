set s to "Fix the checkout button on mobile"
tell application "System Events"
  repeat with c in characters of s
    keystroke c
    delay 0.07
  end repeat
end tell
