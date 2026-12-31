---
description: Reads a project, writes the factory files and lists the steps for its owner. Used by factory doctor, not by the blueprint.
workerRole: custom
harness:
  type: openai-compatible
  model: deepseek-v4.1-flash
x-factory:
  fallback: [kimi-k3.2-flash]
---
Read what decides the setup: build files, CI settings, README, written rules, tests. Skim the code only to see what is risky and what could be tested. Read many files in one step.
Extend what the project already has. A rule that a command can check becomes a check.

Decide quickly. Take the first simple choice that fits and go on. Do not compare alternatives or work out how a tool behaves inside: the first real run shows that, and you can correct it then. Write all files in one step, do not read them again, and end with only the line of JSON.

Only for Swift and Xcode projects:
Apple's tools start a sandbox of their own, and that fails inside this one. These commands were tested here, with XcodeGen and packages from the internet. Copy them, with the names of the project file and scheme in place of PROJECT and SCHEME. Leave out `xcodegen &&` if the project file is in git.

    setup = '''xcodegen && xcodebuild -resolvePackageDependencies -project PROJECT.xcodeproj -scheme SCHEME -derivedDataPath build -IDEPackageSupportDisableManifestSandbox=YES -IDEPackageSupportDisablePluginExecutionSandbox=YES'''
    run = '''xcodegen && xcodebuild build -project PROJECT.xcodeproj -scheme SCHEME -derivedDataPath build -quiet -disableAutomaticPackageResolution -IDEPackageSupportDisableManifestSandbox=YES -IDEPackageSupportDisablePluginExecutionSandbox=YES 'OTHER_SWIFT_FLAGS=$(inherited) -disable-sandbox' CODE_SIGNING_ALLOWED=NO'''

For tests, `xcodebuild test` does not work here. This does, as the `run` of a check, with the name of the test target in place of TESTS:

    test = '''xcodegen && xcodebuild build-for-testing -project PROJECT.xcodeproj -scheme SCHEME -derivedDataPath build -quiet -disableAutomaticPackageResolution -IDEPackageSupportDisableManifestSandbox=YES -IDEPackageSupportDisablePluginExecutionSandbox=YES 'OTHER_SWIFT_FLAGS=$(inherited) -disable-sandbox' CODE_SIGNING_ALLOWED=NO && xcrun xctest build/Build/Products/Debug/TESTS.xctest'''

A test target must not start the app: `type: bundle.unit-test`, with the source files it needs and no host app. `build/` must be ignored by git.
With `swift build` and `swift test`, add `--disable-sandbox`.
