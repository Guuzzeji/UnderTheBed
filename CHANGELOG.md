# Changelog

## UnderTheBed
Forked from Dozer 4.2.0 and renamed.
* macOS 27: hides chosen apps through the system menu bar allow-list, since the old wide-icon trick no longer works there. The bed icon opens a menu of hidden apps.
* Settings rebuilt in SwiftUI, with a Hidden Apps pane and a live icon preview.
* Bed icon (SF Symbol `bed.double.fill`) replaces the dot.
* Built with Swift Package Manager; Sparkle, Carthage and SwiftGen removed. Requires macOS 26.
* Bundle identifier stays `com.mortennn.Dozer`, so Dozer settings carry over.

## Version 4.2.0
New features:
* Configure amount of seconds to hide the icons after #104. @blakedgordon
* Resize icons and padding capability added #101. @blakedgordon

Fixed:
* Fix both dozer icons from being hidden #105. @blakedgordon

Thank you @blakedgordon for the contributions🙌

## Version 4.1.0
New features:
* Hide status bar icons at launch #78. @aonez

Fixed:
* Reduce CPU usage when "Hide status bar icons after 10 seconds" is checked #78. @aonez

Thank you @aonez for the contributions🙌

## Version 4
New features:
* ”Remove”-icon. Additional icon to hide/show icons with `option+click`
* Auto-hide status bar icons #22
* ”No Icon”-mode. Hide/show only using keyboard shortcut

Other:
* Improved UI in preferences
