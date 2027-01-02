PROJECT = BeanUnderTheBed.xcodeproj
CONFIG ?= Debug
APP = build/Build/Products/$(CONFIG)/BeanUnderTheBed.app
XCODEBUILD = xcodebuild -project $(PROJECT) -scheme BeanUnderTheBed -derivedDataPath build -quiet

# Build the app (Debug by default; `make build CONFIG=Release` for Release).
build: $(PROJECT)
	$(XCODEBUILD) -configuration $(CONFIG) build

# Quit any running copy and launch a fresh build.
run: build quit
	open $(APP)

# Release build, replaces /Applications/BeanUnderTheBed.app and relaunches it.
install:
	$(MAKE) build CONFIG=Release
	$(MAKE) quit
	rm -rf /Applications/BeanUnderTheBed.app
	ditto build/Build/Products/Release/BeanUnderTheBed.app /Applications/BeanUnderTheBed.app
	open /Applications/BeanUnderTheBed.app

# Quit BeanUnderTheBed and wait until it has exited, so `open` starts a new copy.
quit:
	-pkill -x BeanUnderTheBed
	while pgrep -x BeanUnderTheBed >/dev/null; do sleep 0.2; done

# Release build, zipped to build/BeanUnderTheBed.zip.
release:
	$(MAKE) build CONFIG=Release
	ditto -c -k --keepParent build/Build/Products/Release/BeanUnderTheBed.app build/BeanUnderTheBed.zip

# Run the unit tests.
test: $(PROJECT)
	$(XCODEBUILD) test

# Open the project in Xcode.
open: $(PROJECT)
	xed .

lint:
	swiftlint

# Install xcodegen and swiftlint.
setup:
	brew bundle

clean:
	rm -rf build $(PROJECT)

# The Xcode project is generated from project.yml and not checked in.
$(PROJECT): project.yml
	xcodegen

.PHONY: build run install quit release test open lint setup clean
