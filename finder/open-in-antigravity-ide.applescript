#!/usr/bin/osascript

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Open in Antigravity IDE
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🚀
# @raycast.packageName Finder Tools
# @raycast.description Open selected item(s) or active Finder window folder in Antigravity IDE.

use AppleScript version "2.4"
use framework "AppKit"
use scripting additions

property appBundleID : "com.google.antigravity-ide"
property appName : "Antigravity IDE"

on run
	set itemPaths to {}
	
	tell application "Finder"
		set selectedItems to selection as list
		
		if selectedItems is not {} then
			-- User selected one or more files/folders in Finder
			repeat with itemRef in selectedItems
				set end of itemPaths to POSIX path of (itemRef as alias)
			end repeat
		else if (count of Finder windows) > 0 then
			-- Nothing selected: use the folder of the active Finder window
			try
				set currentTarget to target of Finder window 1
				set end of itemPaths to POSIX path of (currentTarget as alias)
			end try
		end if
	end tell
	
	if itemPaths is not {} then
		my openInAntigravity(itemPaths)
	else
		display notification "No item selected or active Finder window found." with title "Antigravity IDE"
	end if
end run

on open droppedItems
	set itemPaths to {}
	repeat with itemRef in droppedItems
		set end of itemPaths to POSIX path of (itemRef as alias)
	end repeat
	
	if itemPaths is not {} then
		my openInAntigravity(itemPaths)
	end if
end open

on openInAntigravity(pathList)
	set quotedPaths to ""
	repeat with p in pathList
		set quotedPaths to quotedPaths & " " & quoted form of p
	end repeat
	
	try
		do shell script "open -b " & quoted form of appBundleID & quotedPaths
	on error
		try
			do shell script "open -a " & quoted form of appName & quotedPaths
		on error errMsg
			display notification "Error opening Antigravity IDE: " & errMsg with title "Antigravity IDE"
		end try
	end try
end openInAntigravity
