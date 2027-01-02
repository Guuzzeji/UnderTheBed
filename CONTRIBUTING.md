# Contributing to BeanUnderTheBed

Bug reports, ideas and pull requests are welcome.

## Bug reports
Open an issue and mention your BeanUnderTheBed version and macOS version.

## Code
```shell
git clone https://github.com/Guuzzeji/BeanUnderTheBed
cd BeanUnderTheBed
make setup   # installs xcodegen and swiftlint
make run     # builds and launches the app
make test    # runs the unit tests
```
`project.yml` defines the Xcode project; `BeanUnderTheBed.xcodeproj` is generated and not checked in. See `CLAUDE.md` for the code layout and `docs/` for notes.

## Pull requests
Summarize what changed, link related issues (`Fixes #100`), and tick one Release box in the template. Unless it is "none", add an entry under `## [Unreleased]` in `CHANGELOG.md`.
