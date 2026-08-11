use AppleScript version "2.4"
use framework "AppKit"
use scripting additions

property outerGap : 0
property dividerGap : 0

on runAction(actionName)
	my revealPreviousApplication()
	
	if actionName is "minimize" then
		my minimizeFrontWindow()
		return "Window minimized"
	else if actionName is "fullscreen-enter" then
		my setFrontWindowFullScreen(true)
		return "Entered full screen"
	else if actionName is "fullscreen-exit" then
		my setFrontWindowFullScreen(false)
		return "Exited full screen"
	else if actionName starts with "native:" then
		set menuPath to text 8 thru -1 of actionName
		my invokeNativeWindowCommand(menuPath)
		return menuPath
	else if actionName is "next-display" then
		my moveFrontWindowToNextDisplay()
		return "Window moved to next display"
	else
		my resizeFrontWindow(actionName)
		return "Window: " & actionName
	end if
end runAction

on revealPreviousApplication()
	tell application "System Events"
		set raycastIsFrontmost to false
		if exists application process "Raycast" then set raycastIsFrontmost to frontmost of application process "Raycast"
	end tell
	if raycastIsFrontmost then tell application "Raycast" to hide
end revealPreviousApplication

on frontProcessAndWindow()
	tell application "System Events"
		repeat 50 times
			set targetProcess to first application process whose frontmost is true
			if name of targetProcess is not "Raycast" and (count of windows of targetProcess) > 0 then
				set targetWindow to window 1 of targetProcess
				return {targetProcess, targetWindow}
			end if
			delay 0.005
		end repeat
	end tell
	error "Raycast did not return focus to an application window."
end frontProcessAndWindow

on minimizeFrontWindow()
	set processAndWindow to my frontProcessAndWindow()
	set targetWindow to item 2 of processAndWindow
	tell application "System Events" to set value of attribute "AXMinimized" of targetWindow to true
end minimizeFrontWindow

on setFrontWindowFullScreen(shouldBeFullScreen)
	set processAndWindow to my frontProcessAndWindow()
	set targetWindow to item 2 of processAndWindow
	tell application "System Events"
		if not (exists attribute "AXFullScreen" of targetWindow) then error "The active window does not support full screen."
		set value of attribute "AXFullScreen" of targetWindow to shouldBeFullScreen
	end tell
end setFrontWindowFullScreen

on resizeFrontWindow(actionName)
	set processAndWindow to my frontProcessAndWindow()
	set targetProcess to item 1 of processAndWindow
	set targetWindow to item 2 of processAndWindow
	
	tell application "System Events"
		set oldPosition to position of targetWindow
		set oldSize to size of targetWindow
		set processName to name of targetProcess
		set windowTitle to name of targetWindow
	end tell
	
	set screenBounds to my screenForWindow(oldPosition, oldSize)
	set screenX to item 1 of screenBounds
	set screenY to item 2 of screenBounds
	set screenWidth to item 3 of screenBounds
	set screenHeight to item 4 of screenBounds
	
	set usableX to screenX + outerGap
	set usableY to screenY + outerGap
	set usableWidth to screenWidth - (outerGap * 2)
	set usableHeight to screenHeight - (outerGap * 2)
	set halfWidth to (usableWidth - dividerGap) div 2
	set halfHeight to (usableHeight - dividerGap) div 2
	set rightX to usableX + halfWidth + dividerGap
	set bottomY to usableY + halfHeight + dividerGap
	
	if actionName is "zoom" then
		if (item 1 of oldPosition) = usableX and (item 2 of oldPosition) = usableY and (item 1 of oldSize) = usableWidth and (item 2 of oldSize) = usableHeight then
			set newBounds to my loadPreviousBounds(processName, windowTitle)
			my applyBounds(targetWindow, newBounds)
			return
		else
			my savePreviousBounds(processName, windowTitle, oldPosition, oldSize)
		end if
	else if actionName is not "return" then
		my savePreviousBounds(processName, windowTitle, oldPosition, oldSize)
	end if
	
	if actionName is "fill" or actionName is "zoom" then
		set newBounds to {usableX, usableY, usableWidth, usableHeight}
	else if actionName is "center" then
		set oldWidth to item 1 of oldSize
		set oldHeight to item 2 of oldSize
		if oldWidth > usableWidth then set oldWidth to usableWidth
		if oldHeight > usableHeight then set oldHeight to usableHeight
		set newBounds to {usableX + ((usableWidth - oldWidth) div 2), usableY + ((usableHeight - oldHeight) div 2), oldWidth, oldHeight}
	else if actionName is "left" then
		set newBounds to {usableX, usableY, halfWidth, usableHeight}
	else if actionName is "right" then
		set newBounds to {rightX, usableY, halfWidth, usableHeight}
	else if actionName is "top" then
		set newBounds to {usableX, usableY, usableWidth, halfHeight}
	else if actionName is "bottom" then
		set newBounds to {usableX, bottomY, usableWidth, halfHeight}
	else if actionName is "top-left" then
		set newBounds to {usableX, usableY, halfWidth, halfHeight}
	else if actionName is "top-right" then
		set newBounds to {rightX, usableY, halfWidth, halfHeight}
	else if actionName is "bottom-left" then
		set newBounds to {usableX, bottomY, halfWidth, halfHeight}
	else if actionName is "bottom-right" then
		set newBounds to {rightX, bottomY, halfWidth, halfHeight}
	else if actionName is "return" then
		set newBounds to my loadPreviousBounds(processName, windowTitle)
	else
		error "Unknown window action: " & actionName
	end if
	
	my applyBounds(targetWindow, newBounds)
end resizeFrontWindow

on applyBounds(targetWindow, newBounds)
	set newX to item 1 of newBounds
	set newY to item 2 of newBounds
	set newWidth to item 3 of newBounds
	set newHeight to item 4 of newBounds
	tell application "System Events"
		set position of targetWindow to {newX, newY}
		set size of targetWindow to {newWidth, newHeight}
		-- A second position pass handles apps that shift while enforcing minimum size.
		set position of targetWindow to {newX, newY}
	end tell
end applyBounds

on screenForWindow(windowPosition, windowSize)
	set windowCenterX to (item 1 of windowPosition) + ((item 1 of windowSize) / 2)
	set windowCenterY to (item 2 of windowPosition) + ((item 2 of windowSize) / 2)
	set allScreens to current application's NSScreen's screens()
	set globalTop to 0
	
	repeat with screenObject in allScreens
		set screenFrame to screenObject's frame()
		set frameOrigin to item 1 of screenFrame
		set frameSize to item 2 of screenFrame
		set frameTop to ((item 2 of frameOrigin) as real) + ((item 2 of frameSize) as real)
		if frameTop > globalTop then set globalTop to frameTop
	end repeat
	
	set selectedBounds to missing value
	repeat with screenObject in allScreens
		set visibleFrame to screenObject's visibleFrame()
		set visibleOrigin to item 1 of visibleFrame
		set visibleSize to item 2 of visibleFrame
		set frameX to (item 1 of visibleOrigin) as integer
		set cocoaY to (item 2 of visibleOrigin) as integer
		set frameWidth to (item 1 of visibleSize) as integer
		set frameHeight to (item 2 of visibleSize) as integer
		set frameY to (globalTop - cocoaY - frameHeight) as integer
		if windowCenterX >= frameX and windowCenterX < (frameX + frameWidth) and windowCenterY >= frameY and windowCenterY < (frameY + frameHeight) then
			set selectedBounds to {frameX, frameY, frameWidth, frameHeight}
			exit repeat
		end if
	end repeat
	
	if selectedBounds is missing value then
		set mainFrame to (current application's NSScreen's mainScreen()'s visibleFrame())
		set mainOrigin to item 1 of mainFrame
		set mainSize to item 2 of mainFrame
		set frameX to (item 1 of mainOrigin) as integer
		set cocoaY to (item 2 of mainOrigin) as integer
		set frameWidth to (item 1 of mainSize) as integer
		set frameHeight to (item 2 of mainSize) as integer
		set selectedBounds to {frameX, (globalTop - cocoaY - frameHeight) as integer, frameWidth, frameHeight}
	end if
	return selectedBounds
end screenForWindow

on stateFilePath()
	return (POSIX path of (path to application support folder from user domain)) & "Vincent Raycast Window Management/previous-window.tsv"
end stateFilePath

on savePreviousBounds(processName, windowTitle, oldPosition, oldSize)
	set statePath to my stateFilePath()
	set stateFolder to do shell script "/usr/bin/dirname " & quoted form of statePath
	do shell script "/bin/mkdir -p " & quoted form of stateFolder
	set cleanProcessName to my cleanStateText(processName)
	set cleanWindowTitle to my cleanStateText(windowTitle)
	set stateText to cleanProcessName & tab & cleanWindowTitle & tab & (item 1 of oldPosition) & tab & (item 2 of oldPosition) & tab & (item 1 of oldSize) & tab & (item 2 of oldSize)
	do shell script "/usr/bin/printf '%s' " & quoted form of stateText & " > " & quoted form of statePath
end savePreviousBounds

on loadPreviousBounds(processName, windowTitle)
	set statePath to my stateFilePath()
	try
		set stateText to do shell script "/bin/cat " & quoted form of statePath
	on error
		error "No previous window size has been saved yet."
	end try
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to tab
	set stateItems to text items of stateText
	set AppleScript's text item delimiters to oldDelimiters
	if (count of stateItems) is not 6 then error "Saved window state is invalid."
	if item 1 of stateItems is not my cleanStateText(processName) or item 2 of stateItems is not my cleanStateText(windowTitle) then error "The active window is not the last window resized by these commands."
	return {(item 3 of stateItems) as integer, (item 4 of stateItems) as integer, (item 5 of stateItems) as integer, (item 6 of stateItems) as integer}
end loadPreviousBounds

on cleanStateText(inputText)
	set cleanText to inputText as text
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to {tab, return, linefeed}
	set cleanParts to text items of cleanText
	set AppleScript's text item delimiters to " "
	set cleanText to cleanParts as text
	set AppleScript's text item delimiters to oldDelimiters
	return cleanText
end cleanStateText

on invokeNativeWindowCommand(menuPath)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to ">"
	set pathParts to text items of menuPath
	set AppleScript's text item delimiters to oldDelimiters
	
	tell application "System Events"
		set targetProcess to first application process whose frontmost is true
		if (count of pathParts) is 1 then
			click menu item (item 1 of pathParts) of menu "Window" of menu bar 1 of targetProcess
		else
			set parentItem to menu item (item 1 of pathParts) of menu "Window" of menu bar 1 of targetProcess
			perform action "AXShowMenu" of parentItem
			delay 0.05
			click menu item (item 2 of pathParts) of menu 1 of parentItem
		end if
	end tell
end invokeNativeWindowCommand

on moveFrontWindowToNextDisplay()
	set processAndWindow to my frontProcessAndWindow()
	set targetProcess to item 1 of processAndWindow
	set targetWindow to item 2 of processAndWindow
	
	tell application "System Events"
		set oldPosition to position of targetWindow
		set oldSize to size of targetWindow
		set processName to name of targetProcess
		set windowTitle to name of targetWindow
		
		set isNativeFullScreen to false
		try
			if exists attribute "AXFullScreen" of targetWindow then
				set isNativeFullScreen to (value of attribute "AXFullScreen" of targetWindow is true)
			end if
		end try
	end tell

	set winX to item 1 of oldPosition
	set winY to item 2 of oldPosition
	set winW to item 1 of oldSize
	set winH to item 2 of oldSize
	set winCenterX to winX + (winW / 2)
	set winCenterY to winY + (winH / 2)

	set allScreens to current application's NSScreen's screens()
	set globalTop to 0
	
	repeat with screenObject in allScreens
		set screenFrame to screenObject's frame()
		set frameOrigin to item 1 of screenFrame
		set frameSize to item 2 of screenFrame
		set frameTop to ((item 2 of frameOrigin) as real) + ((item 2 of frameSize) as real)
		if frameTop > globalTop then set globalTop to frameTop
	end repeat

	set screensBoundsList to {}
	repeat with screenObject in allScreens
		set visibleFrame to screenObject's visibleFrame()
		set visibleOrigin to item 1 of visibleFrame
		set visibleSize to item 2 of visibleFrame
		set frameX to (item 1 of visibleOrigin) as integer
		set cocoaY to (item 2 of visibleOrigin) as integer
		set frameWidth to (item 1 of visibleSize) as integer
		set frameHeight to (item 2 of visibleSize) as integer
		set frameY to (globalTop - cocoaY - frameHeight) as integer
		set end of screensBoundsList to {frameX, frameY, frameWidth, frameHeight}
	end repeat

	set screenCount to count of screensBoundsList
	if screenCount is 0 then return

	set currentDisplayIndex to 1
	repeat with i from 1 to screenCount
		set scr to item i of screensBoundsList
		set scrX to item 1 of scr
		set scrY to item 2 of scr
		set scrW to item 3 of scr
		set scrH to item 4 of scr
		if winCenterX >= scrX and winCenterX < (scrX + scrW) and winCenterY >= scrY and winCenterY < (scrY + scrH) then
			set currentDisplayIndex to i
			exit repeat
		end if
	end repeat

	if screenCount > 1 then
		set nextDisplayIndex to (currentDisplayIndex mod screenCount) + 1
	else
		set nextDisplayIndex to 1
	end if

	set currentScreenBounds to item currentDisplayIndex of screensBoundsList
	set nextScreenBounds to item nextDisplayIndex of screensBoundsList

	set currX to item 1 of currentScreenBounds
	set currY to item 2 of currentScreenBounds
	set currW to item 3 of currentScreenBounds
	set currH to item 4 of currentScreenBounds

	set nextX to item 1 of nextScreenBounds
	set nextY to item 2 of nextScreenBounds
	set nextW to item 3 of nextScreenBounds
	set nextH to item 4 of nextScreenBounds

	set usableCurrW to currW - (outerGap * 2)
	set usableCurrH to currH - (outerGap * 2)

	set isFill to (winW >= (usableCurrW - 30) and winH >= (usableCurrH - 30))

	if isNativeFullScreen or isFill then
		set newW to nextW - (outerGap * 2)
		set newH to nextH - (outerGap * 2)
		set newX to nextX + outerGap
		set newY to nextY + outerGap
		set newBounds to {newX, newY, newW, newH}
	else
		set usableNextW to nextW - (outerGap * 2)
		set usableNextH to nextH - (outerGap * 2)

		set newW to winW
		if newW > usableNextW then set newW to usableNextW

		set newH to winH
		if newH > usableNextH then set newH to usableNextH

		set newX to (nextX + outerGap) + ((usableNextW - newW) div 2)
		set newY to (nextY + outerGap) + ((usableNextH - newH) div 2)
		set newBounds to {newX, newY, newW, newH}
	end if

	my savePreviousBounds(processName, windowTitle, oldPosition, oldSize)
	my applyBounds(targetWindow, newBounds)
end moveFrontWindowToNextDisplay
