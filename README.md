<p align="center"><img src="docs/images/app-icon.png" alt="UnderTheBed app icon: Bean, a white ragdoll cat, asleep on a cardboard box" width="128"></p>
<h1 align="center">UnderTheBed: hide menu bar icons on macOS 27</h1>
<p align="center"><strong>A cat who keeps your Mac menu bar tidy.</strong><br>A free, open-source menu bar manager that lives in the notch.</p>
<p align="center">
	<a href="https://github.com/Guuzzeji/UnderTheBed/actions/workflows/ci.yml"><img src="https://github.com/Guuzzeji/UnderTheBed/actions/workflows/ci.yml/badge.svg" alt="CI status"></a>
	<a href="https://github.com/Guuzzeji/UnderTheBed/actions/workflows/nightly.yml"><img src="https://github.com/Guuzzeji/UnderTheBed/actions/workflows/nightly.yml/badge.svg" alt="Nightly build status"></a>
	<img src="https://img.shields.io/badge/macOS-27%2B-lightgrey.svg" alt="Requires macOS 27 or later">
	<img src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-orange.svg" alt="Written in Swift with SwiftUI and AppKit">
	<a href="LICENSE"><img src="https://img.shields.io/badge/License-MPL%202.0-blue.svg" alt="License: MPL 2.0"></a>
</p>

<p align="center"><img src="docs/images/bean-demo.gif" alt="Bean drops out of the MacBook notch onto his box of hidden menu bar apps, looks at an app that is off, gets petted and hops back up" width="520"></p>

Bean lives under the bed, and the bed is the notch at the top of your screen. He hides the menu bar icons you rarely use. Point at the top center of the screen and he comes out with those apps and shows which are running. On a screen without a notch, he brings his own.

UnderTheBed does the same job as Bartender, Ice, Hidden Bar and [Dozer](https://github.com/Mortennn/Dozer), which it was originally based on.

## Meet Bean

<p align="center"><img src="docs/images/bean.jpg" alt="Bean, a white ragdoll cat, asleep on a cardboard box under the bed with one paw hanging over the edge" width="520"></p>

The real Bean, asleep on a box under the bed.

## At a glance

| | |
|---|---|
| **See what is running** | Bean shows your hidden apps and marks the ones that are off. |
| **Start, open, restart** | Click an app that is off to start it, or one that is on to open its menu. Point at a running app to restart it. |
| **Pick apps to hide** | Choose apps in Settings, searchable and grouped into menu bar apps, other apps and parts of macOS. |
| **Choose who hides them** | Bean hides the icons, or you turn them off in System Settings and Bean only keeps an eye on the apps. |
| **Call him by keyboard** | One shortcut brings Bean out and sends him back. |
| **Auto-hide** | After Show All Icons, icons hide again in 3 to 30 seconds. The timer restarts while you use the menu bar. |
| **Open at login** | Starts with your Mac. |
| **Private** | No account and no network requests. Hiding needs no special permission. |

## Install

You need a Mac with macOS 27.

1. Download `UnderTheBed.zip` from [Releases](https://github.com/Guuzzeji/UnderTheBed/releases). The [nightly](https://github.com/Guuzzeji/UnderTheBed/releases/tag/nightly) is rebuilt every day from the newest changes and may be broken.
2. Unzip it and move the app to Applications.
3. Open it. The app is not notarized by Apple, so macOS blocks it the first time. Go to **System Settings → Privacy & Security** and choose **Open Anyway**.

Or build it yourself with Xcode and [Homebrew](https://brew.sh):

```shell
git clone https://github.com/Guuzzeji/UnderTheBed.git
cd UnderTheBed
make setup     # installs xcodegen and swiftlint
make install   # builds UnderTheBed into /Applications and opens it
```

## How to use

1. Open UnderTheBed. Settings opens by itself the first time.
2. In **Apps**, turn on the apps whose icons you want hidden. They land in Bean's box.
3. Point at the top center of any screen to call Bean:
   - Click an app to start it or open its menu.
   - Point at a running app and click the round arrow to restart it. If it does not quit, the button becomes **Force Quit**.
   - **Show All Icons** and **Hide Icons** switch everything at once.
   - Point at Bean to pet him.

There is no icon in the menu bar. To get back to Settings, choose **Settings…** in Bean's box or open UnderTheBed again.

Opening a hidden app's menu needs Accessibility permission. Without it, UnderTheBed only shows that app's icon, and you click the icon yourself.

## Settings

- **Apps:** the apps to hide.
- **Hiding:** whether Bean or macOS hides the icons, and the auto-hide delay.
- **General:** open at login, the shortcut that calls Bean, and Quit.

### Bean or macOS

| | Bean hides | macOS hides |
|---|---|---|
| Open an app's menu from the box | Yes | Not while its icon is off |
| Start and restart apps, see what is running | Yes | Yes |
| Timers and other Live Activities in the menu bar | Hidden | Shown |
| Stop button while recording the screen | Shown, with all hidden icons | Shown |

## FAQ

**How do I hide menu bar icons on macOS 27?**
Install UnderTheBed, open its Settings and turn on the apps you want hidden. Their icons leave the menu bar until you call Bean.

**Why does it need Accessibility permission?**
Hiding works without it. It is only used to open a hidden app's menu for you from Bean's box.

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
make test      # unit tests
make open      # open the generated Xcode project
```

The Xcode project is generated from `project.yml` with XcodeGen. See [CONTRIBUTING.md](CONTRIBUTING.md) and [CLAUDE.md](CLAUDE.md) for the code layout.

## Credits and license

- Originally based on [Dozer](https://github.com/Mortennn/Dozer) by Mortennn.
- The macOS 27 hiding shim is adapted from [Hidden Bar](https://github.com/consolelabs/hidden) by Console Labs (MIT).
- Licensed under the [Mozilla Public License 2.0](LICENSE).
