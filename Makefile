PROJECT = UnderTheBed.xcodeproj
CONFIG ?= Debug
APP = build/Build/Products/$(CONFIG)/UnderTheBed.app
XCODEBUILD = xcodebuild -project $(PROJECT) -scheme UnderTheBed -derivedDataPath build -quiet

# Build the app (Debug by default; `make build CONFIG=Release` for Release).
build: $(PROJECT)
	$(XCODEBUILD) -configuration $(CONFIG) build

# Quit any running copy and launch a fresh build.
run: build
	-pkill -x UnderTheBed
	open $(APP)

# Release build, zipped to build/UnderTheBed.zip.
release:
	$(MAKE) build CONFIG=Release
	ditto -c -k --keepParent build/Build/Products/Release/UnderTheBed.app build/UnderTheBed.zip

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

.PHONY: build run release open lint setup clean
