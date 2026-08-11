#!/usr/bin/osascript

# @raycast.schemaVersion 1
# @raycast.title Window: Full Screen: Exit
# @raycast.mode silent
# @raycast.packageName Window Management
# @raycast.icon ../assets/icons/window-management/window-manager-restore-16.png
# @raycast.description Apply the Full Screen: Exit window layout.
tell application "System Events"
  set raycastIsFrontmost to false
  if exists application process "Raycast" then set raycastIsFrontmost to frontmost of application process "Raycast"
end tell
if raycastIsFrontmost then tell application "Raycast" to hide

tell application "System Events"
  set targetProcess to missing value
  repeat 40 times
    set candidateProcess to first application process whose frontmost is true
    if name of candidateProcess is not "Raycast" and (count of windows of candidateProcess) > 0 then
      set targetProcess to candidateProcess
      exit repeat
    end if
    delay 0.002
  end repeat
  if targetProcess is missing value then error "No active application window found."
end tell

try
  tell application "System Events"
    set value of attribute "AXFullScreen" of window 1 of targetProcess to false
  end tell
  on error errorMessage number errorNumber
    error errorMessage number errorNumber
  end try
return "Done"
