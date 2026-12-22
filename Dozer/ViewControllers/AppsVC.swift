/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Preferences
import Defaults

/// macOS 27+ pane: the apps whose menu bar icons the Dozer icon hides.
final class Apps: NSViewController, PreferencePane {
    let preferencePaneIdentifier = Preferences.PaneIdentifier.apps
    let preferencePaneTitle: String = "Apps"
    let toolbarItemIcon = NSImage(systemSymbolName: "eye.slash", accessibilityDescription: "Apps")!

    private let list = NSStackView()

    override func loadView() {
        let note = NSTextField(wrappingLabelWithString:
            "Checked apps are hidden from the menu bar and listed in the Dozer menu. Pick one there to open its menu. Apps without a menu bar icon are listed too; checking them does nothing.")
        list.orientation = .vertical
        list.alignment = .leading
        list.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let clip = FlippedClipView()
        scroll.contentView = clip
        scroll.documentView = list
        list.translatesAutoresizingMaskIntoConstraints = false
        list.widthAnchor.constraint(equalTo: clip.widthAnchor).isActive = true

        let stack = NSStackView(views: [note, scroll])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        scroll.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40).isActive = true
        note.preferredMaxLayoutWidth = 380
        stack.frame = NSRect(x: 0, y: 0, width: 420, height: 420)
        stack.widthAnchor.constraint(equalToConstant: 420).isActive = true
        stack.heightAnchor.constraint(equalToConstant: 420).isActive = true
        view = stack
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        list.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let hidden = Set(Defaults[.hiddenApps])
        for (bundle, name) in Self.candidates(hidden: hidden) {
            let checkbox = NSButton(checkboxWithTitle: name, target: self, action: #selector(toggled(_:)))
            checkbox.identifier = NSUserInterfaceItemIdentifier(bundle)
            checkbox.isChecked = hidden.contains(bundle)
            list.addArrangedSubview(checkbox)
        }
    }

    /// Running apps that can own a menu bar icon, plus hidden apps that are not running now.
    static func candidates(hidden: Set<String>) -> [(bundle: String, name: String)] {
        var names: [String: String] = [:]
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy != .prohibited {
            guard let bundle = app.bundleIdentifier, bundle != AppInfo.bundleIdentifier else { continue }
            names[bundle] = app.localizedName ?? bundle
        }
        for bundle in hidden where names[bundle] == nil {
            names[bundle] = bundle
        }
        return names.map { ($0.key, $0.value) }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    @objc private func toggled(_ sender: NSButton) {
        guard let bundle = sender.identifier?.rawValue else { return }
        var hidden = Set(Defaults[.hiddenApps])
        if sender.isChecked {
            hidden.insert(bundle)
        } else {
            hidden.remove(bundle)
        }
        Defaults[.hiddenApps] = hidden.sorted()
        NativeHiding.reapply()
    }
}

/// Keeps the list pinned to the top of the scroll view.
private final class FlippedClipView: NSClipView {
    override var isFlipped: Bool { true }
}
