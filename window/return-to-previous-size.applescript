#!/usr/bin/osascript

# @raycast.schemaVersion 1
# @raycast.title Window: Return to Previous Size
# @raycast.mode silent
# @raycast.packageName Window Management
# @raycast.icon ../assets/icons/window-management/window-manager-restore-16.png
# @raycast.description Apply the Return to Previous Size window layout.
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
    if not (exists menu item "Move & Resize" of menu "Window" of menu bar 1 of targetProcess) then error "Native Window submenu unavailable"
    if not (exists menu item "Return to Previous Size" of menu 1 of menu item "Move & Resize" of menu "Window" of menu bar 1 of targetProcess) then error "Native Window command unavailable"
    click menu item "Return to Previous Size" of menu 1 of menu item "Move & Resize" of menu "Window" of menu bar 1 of targetProcess
  end tell
  on error
    set fallbackPath to do shell script "for p in \"/Volumes/Meaw/Code Repositories/Tools Scripts I Made/eezaatee-fav-raycast-applescript/assets/window-management-geometry-engine.scpt\" \"$HOME/Library/Mobile Documents/com~apple~ScriptEditor2/Documents/raycast/assets/window-management-geometry-engine.scpt\"; do if [ -f \"$p\" ]; then echo \"$p\"; break; fi; done"
    set fallbackEngine to load script POSIX file fallbackPath
    return fallbackEngine's runAction("return")
  end try
return "Done"
