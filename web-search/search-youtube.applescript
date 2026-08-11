#!/usr/bin/osascript

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Search YouTube
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🎥
# @raycast.packageName Web Search

try
	-- Save existing clipboard data
	try
		set oldClipboardText to the clipboard as text
	on error
		set oldClipboardText to ""
	end try
	set oldClipboard to the clipboard as record
	
	-- Clear clipboard and simulate Cmd+C to get selected text
	set the clipboard to ""
	tell application "System Events"
		keystroke "c" using command down
		delay 0.15
	end tell
	
	try
		set theText to the clipboard as text
	on error
		set theText to ""
	end try
	
	-- Fallback to old clipboard if no text was copied
	if theText is "" then
		set theText to oldClipboardText
	end if
	
	-- Restore original clipboard data
	try
		set the clipboard to oldClipboard
	end try
	
	if theText is not "" then
		set encodedText to do shell script "python3 -c 'import urllib.parse, sys; print(urllib.parse.quote(sys.argv[1]))' " & quoted form of theText
		set youtubeUrl to "https://www.youtube.com/results?search_query=" & encodedText
		open location youtubeUrl
	else
		display notification "No text selected and clipboard is empty" with title "Search YouTube"
	end if
on error errMsg
	display notification "Error: " & errMsg with title "Search YouTube"
end try
