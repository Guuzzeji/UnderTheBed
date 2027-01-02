# Changelog

Notable changes to BeanUnderTheBed. The version lives in `project.yml`. Running the Release workflow moves
"Unreleased" into a new version section.

## [Unreleased]

The first release, originally based on Dozer 4.2.0.
* The app is now called BeanUnderTheBed. Settings from UnderTheBed carry over.
* macOS 27: hides chosen apps through the system menu bar allow-list, since the old wide-icon trick no longer works there.
* Bean, a cat, lives in the notch and replaces the bed icon. Point at the top center of any screen to see which hidden apps are running, and start, open or restart them. Screens without a notch get a drawn one.
* The keyboard shortcut now calls Bean instead of showing all icons.
* New setting: let macOS hide the icons, so timers and other Live Activities stay visible.
* The stop button of a screen recording is no longer hidden.
* Apps whose icon belongs to a helper inside them, such as Docker, now hide too.
* Settings rebuilt in SwiftUI with three tabs: Apps, Hiding and General. The bed icon's size, width and "hide the bed too" settings are gone.
* Opening BeanUnderTheBed again opens Settings and shows all icons.
* New app icon: Bean on his box.
* Built with Swift Package Manager; Sparkle, Carthage and SwiftGen removed.
* Requires macOS 27. The macOS 26 mode (two or three bed icons, option-click section, hide at launch setting) is gone.
* New bundle identifier `com.guuzzeji.UnderTheBed`, so it runs next to Dozer. Dozer settings do not carry over.
* "Use the full menu bar width" is removed.

## Dozer versions

BeanUnderTheBed started from Dozer. These versions came before it.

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
