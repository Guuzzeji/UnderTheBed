<p align="center"><img src="docs/images/app-icon.png" alt="UnderTheBed app icon: a white bed on an indigo tile" width="128"></p>
<h1 align="center">UnderTheBed</h1>
<p align="center"><strong>Hide menu bar icons on macOS.</strong><br>A free, open-source menu bar manager for macOS 27.</p>
<p align="center">
	<img src="https://img.shields.io/badge/macOS-27%2B-lightgrey.svg" alt="Requires macOS 27 or later">
	<img src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-orange.svg" alt="Written in Swift with SwiftUI and AppKit">
	<a href="LICENSE"><img src="https://img.shields.io/badge/License-MPL%202.0-blue.svg" alt="License: MPL 2.0"></a>
</p>

<p align="center"><img src="docs/images/menu-bar-demo.gif" alt="Clicking the bed icon opens its menu; Show All Icons brings hidden icons back and Hide Icons tucks them away" width="728"></p>

UnderTheBed tucks the menu bar icons you don't need under a small bed icon. Click the bed or press your shortcut, and they come back. It was originally based on [Dozer](https://github.com/Mortennn/Dozer).

## At a glance

| | |
|---|---|
| **Hide icons** | One click on the bed, or a global keyboard shortcut, hides or shows your menu bar icons. |
| **Pick apps to hide** | Choose apps in Settings, searchable and grouped into menu bar apps, other apps and system apps. |
| **Open one hidden app** | The bed menu lists your hidden apps, running or not. Pick one to show only its icon and open its menu; a hidden app that is not running is dimmed, and picking it opens the app. It hides again when you're done. |
| **Auto-hide** | Hide icons again after 3 to 30 seconds. The timer restarts while you use the menu bar. |
| **Hide the bed too** | Keep the menu bar completely clean and bring icons back with your shortcut. |
| **Your bed, your size** | Set the bed icon's size and width, with a live preview. |
| **Open at login** | Starts with your Mac. |
| **Private** | No account and no network requests. Hiding needs no special permission. |

## Install

There is no prebuilt download yet. Build it from source with Xcode and [Homebrew](https://brew.sh):

```shell
git clone https://github.com/Guuzzeji/UnderTheBed.git
cd UnderTheBed
make setup     # installs xcodegen and swiftlint
make install   # builds UnderTheBed into /Applications and opens it
```

## How to use

1. Click the bed and choose **Settings…**, then open **Hidden Apps**.
2. Turn on the apps whose icons you want hidden.
3. Click the bed any time:
   - Pick a hidden app to open its menu without showing every other icon.
   - **Show All Icons** and **Hide Icons** switch everything at once.
   - **Add App** hides another running app in one step.

Opening a hidden app's menu from the bed needs Accessibility permission. Without it, UnderTheBed only shows that app's icon, and you click the icon yourself.

## Settings

<p align="center">
	<img src="docs/images/settings-general.png" alt="UnderTheBed General settings: open at login and automatic hiding" width="49%">
	<img src="docs/images/settings-menu-bar.png" alt="UnderTheBed Menu Bar settings: bed icon size and width with a live preview" width="49%">
</p>

- **General:** open at login and the auto-hide delay.
- **Menu Bar:** bed icon size and width, and whether the bed hides too.
- **Shortcut:** one global shortcut to show or hide icons.
- **Hidden Apps:** the apps to hide.

## FAQ

**Why does it need Accessibility permission?**
Hiding works without it. It is only used to open a hidden app's menu for you from the bed menu.

**How does hiding work?**
The trick Dozer used, a very wide icon that pushes the others off screen, no longer works on macOS 27. UnderTheBed asks macOS directly which apps to keep visible, through a private system framework. A future macOS update could break this.

**Does it work on macOS 26 or earlier?**
No. UnderTheBed needs macOS 27. On older macOS, use [Dozer](https://github.com/Mortennn/Dozer).

## Build from source

```shell
make           # Debug build
make run       # build and launch from build/
make install   # Release build into /Applications, then relaunch
make release   # Release build zipped to build/UnderTheBed.zip
make open      # open the generated Xcode project
```

The Xcode project is generated from `project.yml` with XcodeGen. See [CONTRIBUTING.md](CONTRIBUTING.md) and [CLAUDE.md](CLAUDE.md) for the code layout.

## Credits and license

- Originally based on [Dozer](https://github.com/Mortennn/Dozer) by Mortennn.
- The macOS 27 hiding shim is adapted from [Hidden Bar](https://github.com/consolelabs/hidden) by Console Labs (MIT).
- Licensed under the [Mozilla Public License 2.0](LICENSE).
