---
name: connect-developer-id
description: Set up this repo to sign BeanUnderTheBed with a person's own Apple Developer ID instead of ad hoc signing, without committing their signing details. Use when the user says "connect developer id", "sign the app", "use my Apple developer account", "set up code signing", or wants the Accessibility permission to survive rebuilds.
---

# Connect a Developer ID and sign the app

Signing settings come from `Configs/Signing.xcconfig` (tracked; ad hoc by default). That file includes `Configs/Signing.local.xcconfig` when it exists. The local file is git-ignored by the `*.local.xcconfig` rule in `.gitignore`, so each person keeps their own team there and nothing personal reaches GitHub. Both `make` and Xcode builds use it.

## 1. Find the identity
```shell
security find-identity -v -p codesigning
```
Look for a line like `"Developer ID Application: Jane Doe (ABCDE12345)"`. The 10 characters in parentheses are the Team ID.

- **Several Developer ID identities:** ask the user which one to use.
- **No Developer ID Application identity:** stop and tell the user how to get one. It needs a paid Apple Developer Program membership. In Xcode, open Settings → Accounts, add the Apple ID, select the team, choose Manage Certificates, click +, and pick "Developer ID Application". Then run the command again. An "Apple Development" identity also works for local use, but apps signed with it only run on registered Macs.

## 2. Write the local signing file
Create `Configs/Signing.local.xcconfig`, using the exact identity name and Team ID from step 1:
```
CODE_SIGN_IDENTITY = Developer ID Application: Jane Doe (ABCDE12345)
DEVELOPMENT_TEAM = ABCDE12345
CODE_SIGN_STYLE = Manual
OTHER_CODE_SIGN_FLAGS = --timestamp
```
Confirm git ignores it: `git check-ignore -v Configs/Signing.local.xcconfig` must print the `.gitignore` rule. If it prints nothing, add `*.local.xcconfig` to `.gitignore` before going on.

Never put the Team ID or identity in `project.yml`, `Configs/Signing.xcconfig`, or any other tracked file. Never commit `.p12`, `.cer` or `.provisionprofile` files; `.gitignore` blocks these too.

## 3. Build and check the signature
```shell
make clean && make release
codesign -dv --verbose=2 build/Build/Products/Release/BeanUnderTheBed.app 2>&1 | grep -E 'Authority|TeamIdentifier|flags|Timestamp'
```
Expect `Authority=Developer ID Application: …`, the right `TeamIdentifier`, `flags=…(runtime)`, and a `Timestamp`. The hardened runtime is now active; with ad hoc signing it was turned off.

Next, run `make install` (the `install-app` skill). Grant Accessibility permission once more. The permission now survives later builds.

## 4. Sharing builds with others (optional)
Signing alone gets the app past Gatekeeper only on this Mac. Other Macs also need notarization. `spctl -a -vv` reports "Unnotarized Developer ID" until the app is notarized. Notarization is not set up here. If the user wants it, store credentials with `xcrun notarytool store-credentials` (they live in the keychain, not the repo). Then zip the app, submit it with `xcrun notarytool submit --wait`, and staple the ticket with `xcrun stapler staple`.

## Undo
Delete `Configs/Signing.local.xcconfig` and run `make clean`. Builds go back to ad hoc signing.
