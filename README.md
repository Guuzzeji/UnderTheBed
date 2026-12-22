<h1 align="center">UnderTheBed</h1>
<p align="center">Hide menu bar icons to give your Mac a cleaner look.</p>
<p align="center">
	<a href="https://img.shields.io/badge/platform-macOS-lightgrey.svg">
 		<img src="https://img.shields.io/badge/platform-macOS-lightgrey.svg" alt="platform">
	</a>
	<a href="https://img.shields.io/badge/requirements-macOS 26+-lightgrey.svg">
 		<img src="https://img.shields.io/badge/requirements-macOS 26+-lightgrey.svg" alt="systemrequirements">
	</a>
	<a href="https://opensource.org/licenses/MPL-2.0">
 		<img src="https://img.shields.io/badge/License-MPL%202.0-orange.svg" alt="license">
	</a>
</p>

UnderTheBed is a fork of [Dozer](https://github.com/Mortennn/Dozer) by Mortennn.

## Why

> Anton just sits there and does his job. He doesn't complain.
>
> — Bertram Gilfoyle, on his server Anton, *Silicon Valley* (paraphrased)

That's the whole idea. UnderTheBed has one job: get your menu bar icons out of sight. No accounts, no dashboard, no onboarding, no random crap, and it doesn't bitch about it.

```text
 What other menu bar apps ship          What UnderTheBed ships
 ─────────────────────────────          ──────────────────────
 AI assistant                           hides icons
 cloud sync                             hides icons
 "What's new in 3.0" popup              hides icons
 subscription                           hides icons, quietly
```

## ⚙️ Build

```shell
make setup    # install xcodegen and swiftlint (Homebrew)
make run      # build and launch
make install  # replace /Applications/UnderTheBed.app with a Release build and relaunch
make release  # Release build zipped to build/UnderTheBed.zip
make open     # open the generated project in Xcode
```

## 🛏 UnderTheBed Icons

On macOS 27 and later there is one bed icon. Pick the apps to hide in Settings → Hidden Apps. Click the bed to list the hidden apps; pick one to open its menu.

On earlier macOS there are 2 or 3 bed icons, numbered from right to left:

1. this can be positioned anywhere you prefer, it is only a point of interaction
2. this and everything to its left will be hidden/shown by clicking any bed icon
3. (Optional) the "remove" icon and everything to its left will be hidden/shown by option-clicking any bed icon

## 👨‍💻 Usage

* Move the icons you want to hide until clicked to the left of the second bed icon
* Move the icons you want to hide until option-clicked to the left of the third bed icon

**N.B. hold command (`⌘`) then drag to move the menu bar icons.**

## 👇 Interactions
* Left-click one of the bed icons to hide/show the first group of menu bar icons
* Option-Left-click one of the bed icons to show the second group of menu bar icons (optional)
* Right-click one of the bed icons to open the settings

## 📄 Requirements
macOS 26+
