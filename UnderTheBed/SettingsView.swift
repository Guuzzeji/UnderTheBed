/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import SwiftUI
import Defaults
import LaunchAtLogin
import MASShortcut

enum SettingsPane: CaseIterable, Identifiable {
    case general, menuBar, shortcut, apps, about

    var id: Self { self }

    var title: String {
        switch self {
        case .general: "General"
        case .menuBar: "Menu Bar"
        case .shortcut: "Shortcut"
        case .apps: "Hidden Apps"
        case .about: "About"
        }
    }

    var summary: String {
        switch self {
        case .general: "When UnderTheBed starts and when it tucks icons away"
        case .menuBar: "How the bed icon looks and behaves in the menu bar"
        case .shortcut: "Show or hide menu bar icons from any app"
        case .apps: "Hidden apps live in the bed menu. Pick one there to open its menu"
        case .about: ""
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .menuBar: "menubar.rectangle"
        case .shortcut: "command"
        case .apps: "eye.slash.fill"
        case .about: "info"
        }
    }

    /// The Hidden Apps pane only exists where macOS hides by app (macOS 27+).
    static var visible: [Self] {
        allCases.filter { $0 != .apps || NativeHiding.isNeeded }
    }
}

/// The one settings window. An agent app has no SwiftUI `Settings` scene, so AppKit hosts the view.
@Observable
final class SettingsWindow {
    static let shared = SettingsWindow()
    var pane: SettingsPane? = .general
    @ObservationIgnored private var window: NSWindow?

    static func show(_ pane: SettingsPane) {
        shared.pane = pane
        if shared.window == nil {
            let hosting = NSHostingController(rootView: SettingsView())
            hosting.sceneBridgingOptions = .all
            let window = NSWindow(contentViewController: hosting)
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.toolbarStyle = .unified
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 760, height: 560))
            window.center()
            shared.window = window
        }
        NSApp.activate()
        shared.window?.makeKeyAndOrderFront(nil)
    }
}

/// A white SF Symbol on a rounded square in the app's one tile color, the System Settings icon style.
private struct SymbolTile: View {
    let symbol: String
    var size: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
            .fill(Color.indigo.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.55, weight: .semibold))
                    .foregroundStyle(.white)
            }
    }
}

struct SettingsView: View {
    @Bindable private var settings = SettingsWindow.shared

    var body: some View {
        NavigationSplitView {
            List(selection: $settings.pane) {
                HStack(spacing: 10) {
                    SymbolTile(symbol: "bed.double.fill", size: 32)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("UnderTheBed").font(.headline)
                        Text("Version \(AppInfo.releaseVersionNumber ?? "?")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
                .selectionDisabled()

                Section {
                    ForEach(SettingsPane.visible) { pane in
                        Label {
                            Text(pane.title)
                        } icon: {
                            SymbolTile(symbol: pane.symbol)
                        }
                        .tag(pane)
                    }
                }
            }
            .toolbar(removing: .sidebarToggle)
            .navigationSplitViewColumnWidth(220)
        } detail: {
            let pane = settings.pane ?? .general
            Group {
                switch pane {
                case .general: GeneralPane()
                case .menuBar: MenuBarPane()
                case .shortcut: ShortcutPane()
                case .apps: AppsPane()
                case .about: AboutPane()
                }
            }
            .formStyle(.grouped)
            .navigationTitle(pane.title)
            // Each pane opens with its own header, so the toolbar title would only repeat it.
            .toolbar(removing: .title)
        }
        .frame(minWidth: 700, minHeight: 480)
    }
}

/// The first section of every pane: tile, title and one line on what the pane is for.
private struct PaneHeader: View {
    let pane: SettingsPane
    var detail: String?

    var body: some View {
        Section {
            HStack(spacing: 12) {
                SymbolTile(symbol: pane.symbol, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(pane.title).font(.title3.weight(.semibold))
                    Text(detail ?? pane.summary)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// Controls write Defaults through `@Default`; `.onChange` hands the value to the `BedIcons`
// setter that owned the side effect before (timers, icon size, extra icons).

private struct GeneralPane: View {
    @Default(.hideAtLaunchEnabled) private var hideAtLaunch
    @Default(.hideAfterDelayEnabled) private var hideAfterDelay
    @Default(.hideAfterDelay) private var delay
    @Default(.showIconAndMenuEnabled) private var showIconAndMenu

    var body: some View {
        Form {
            PaneHeader(pane: .general)
            Section("Startup") {
                LaunchAtLogin.Toggle("Open at login")
                // macOS 27+ always starts hidden.
                if !NativeHiding.isNeeded {
                    Toggle("Hide menu bar icons at launch", isOn: $hideAtLaunch)
                        .onChange(of: hideAtLaunch) { BedIcons.shared.hideStatusBarIconsAtLaunch = $1 }
                }
            }
            Section {
                Toggle("Hide icons automatically", isOn: $hideAfterDelay)
                    .onChange(of: hideAfterDelay) { BedIcons.shared.hideStatusBarIconsAfterDelay = $1 }
                Picker("Hide after", selection: $delay) {
                    ForEach([3, 5, 10, 15, 20, 30], id: \.self) { Text("\($0) seconds").tag(TimeInterval($0)) }
                }
                .disabled(!hideAfterDelay)
                .onChange(of: delay) { BedIcons.shared.resetTimer() }
            } header: {
                Text("Automatic hiding")
            } footer: {
                Text("The timer restarts whenever you use the menu bar.")
            }
            Section("Display") {
                Toggle(isOn: $showIconAndMenu) {
                    Text("Use the full menu bar width")
                    Text("Shown icons get the space of the app menu, and UnderTheBed appears in the Dock until they hide.")
                }
                .onChange(of: showIconAndMenu) { BedIcons.shared.enableIconAndMenu = $1 }
            }
        }
    }
}

private struct MenuBarPane: View {
    @Default(.iconSize) private var iconSize
    @Default(.buttonPadding) private var width
    @Default(.noIconMode) private var hideBoth
    @Default(.removeBedIconEnabled) private var removeIcon
    @Default(.isShortcutSet) private var isShortcutSet

    var body: some View {
        Form {
            PaneHeader(pane: .menuBar)
            Section("Bed icon") {
                MenuBarPreview(iconSize: CGFloat(iconSize), width: width)
                LabeledContent("Size") {
                    SliderWithValue(value: Binding { Double(iconSize) } set: { iconSize = Int($0) }, range: 8...20, step: 1)
                }
                .onChange(of: iconSize) { BedIcons.shared.iconFontSize = $1 }
                LabeledContent("Width") {
                    SliderWithValue(value: Binding { Double(width) } set: { width = CGFloat($0) }, range: 10...40, step: 5)
                }
                .onChange(of: width) { BedIcons.shared.buttonPadding = $1 }
            }
            Section("Behavior") {
                Toggle(isOn: $hideBoth) {
                    Text("Hide the bed icon too")
                    Text(isShortcutSet ? "Bring icons back with your shortcut." : "Needs a shortcut, so you can bring icons back.")
                }
                .disabled(!isShortcutSet)
                .onChange(of: hideBoth) { BedIcons.shared.hideBothBedIcons = $1 }
                // macOS 27+ has no remove icon: the Hidden Apps pane replaces its always-hidden section.
                if !NativeHiding.isNeeded {
                    Toggle(isOn: $removeIcon) {
                        Text("Add a second hiding section")
                        Text("Option-click a bed icon to show or hide icons you rarely use.")
                    }
                    .onChange(of: removeIcon) { BedIcons.shared.enableRemoveBedIcon = $1 }
                }
            }
        }
    }
}

/// A slice of menu bar showing the bed icon at the chosen size, inside a box as wide as its status item.
private struct MenuBarPreview: View {
    let iconSize: CGFloat
    let width: CGFloat

    var body: some View {
        HStack(spacing: 14) {
            Spacer()
            Image(systemName: "bed.double.fill")
                .font(.system(size: iconSize))
                .frame(width: width, height: 22)
                .background(.tint.opacity(0.18), in: .rect(cornerRadius: 5))
            Group {
                Image(systemName: "wifi")
                Image(systemName: "battery.75percent")
                Image(systemName: "switch.2")
                Text("Tue 9:41").monospacedDigit()
            }
            .foregroundStyle(.secondary)
        }
        .font(.system(size: 13))
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(.bar, in: .rect(cornerRadius: 8))
        .padding(.vertical, 4)
        .animation(.snappy(duration: 0.2), value: iconSize)
        .animation(.snappy(duration: 0.2), value: width)
        .accessibilityHidden(true)
    }
}

private struct SliderWithValue: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    var body: some View {
        HStack(spacing: 12) {
            // Rounded here instead of `step:`, which draws a tick mark per step.
            Slider(value: Binding { value } set: { value = ($0 / step).rounded() * step }, in: range)
                .frame(width: 200)
            Text("\(Int(value)) pt")
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
        }
    }
}

private struct ShortcutPane: View {
    var body: some View {
        Form {
            PaneHeader(pane: .shortcut)
            Section {
                // HStack, not LabeledContent: the AppKit recorder has no ideal width, so LabeledContent wraps it.
                HStack {
                    Text("Show or hide icons")
                    Spacer()
                    ShortcutRecorder().frame(width: 160, height: 24)
                }
            } header: {
                Text("Keyboard shortcut")
            } footer: {
                Text("Works everywhere, even when the bed icon is hidden.")
            }
        }
    }
}

private struct ShortcutRecorder: NSViewRepresentable {
    func makeNSView(context: Context) -> MASShortcutView {
        let view = MASShortcutView()
        view.associatedUserDefaultsKey = UserDefaultKeys.Shortcuts.ToggleMenuItems
        Self.sync(view)
        view.shortcutValueChange = Self.sync
        return view
    }

    func updateNSView(_: MASShortcutView, context: Context) {}

    /// "Hide both icons" needs a shortcut to bring the icons back. Writes only on change, since
    /// `BedIcons` re-shows its icons whenever this key is written.
    private static func sync(_ view: MASShortcutView) {
        let isSet = view.shortcutValue != nil
        if Defaults[.isShortcutSet] != isSet {
            Defaults[.isShortcutSet] = isSet
        }
    }
}

private struct AppsPane: View {
    private struct Entry: Identifiable {
        enum Kind { case menuBar, app, system }
        let id: String
        let name: String
        let icon: NSImage
        let kind: Kind
    }

    @Default(.hiddenApps) private var hiddenApps
    @State private var entries: [Entry] = []
    @State private var query = ""
    @State private var showSystem = false

    var body: some View {
        Form {
            PaneHeader(pane: .apps, detail: "\(hiddenApps.count) hidden. Pick one from the bed menu to open its menu")
            // In the page, not the toolbar: a toolbar search field appears and disappears as panes switch.
            Section {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search apps", text: $query, prompt: Text("Search apps"))
                        .textFieldStyle(.plain)
                        .labelsHidden()
                    if !query.isEmpty {
                        Button("Clear search", systemImage: "xmark.circle.fill") { query = "" }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            section("Menu bar apps", .menuBar)
            section("Other apps", .app)
            let system = shown(.system)
            if !system.isEmpty {
                Section {
                    // Searching opens the group, so matches inside it are not hidden.
                    DisclosureGroup("System (\(system.count))", isExpanded: Binding { showSystem || !query.isEmpty } set: { showSystem = $0 }) {
                        ForEach(system) { row($0) }
                    }
                } footer: {
                    Text("Apps without a menu bar icon are listed too. Hiding them does nothing.")
                }
            }
            if !query.isEmpty && [Entry.Kind.menuBar, .app, .system].allSatisfy({ shown($0).isEmpty }) {
                Section {
                    Text("No apps match \u{201C}\(query)\u{201D}").foregroundStyle(.secondary)
                }
            }
        }
        .onAppear(perform: load)
    }

    @ViewBuilder
    private func section(_ title: String, _ kind: Entry.Kind) -> some View {
        let rows = shown(kind)
        if !rows.isEmpty {
            Section(title) {
                ForEach(rows) { row($0) }
            }
        }
    }

    private func row(_ entry: Entry) -> some View {
        Toggle(isOn: hiddenBinding(entry.id)) {
            Label {
                Text(entry.name)
            } icon: {
                Image(nsImage: entry.icon).resizable().frame(width: 20, height: 20)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
    }

    private func shown(_ kind: Entry.Kind) -> [Entry] {
        entries.filter { $0.kind == kind && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
    }

    private func load() {
        entries = NativeHiding.candidates(hidden: Set(hiddenApps)).map { candidate in
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: candidate.bundle).first
            let url = running?.bundleURL ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: candidate.bundle)
            let kind: Entry.Kind = if url?.path.hasPrefix("/System/") == true {
                .system
            } else if running?.activationPolicy == .regular {
                .app
            } else {
                // Agents without a Dock icon, and hidden apps that are not running now.
                .menuBar
            }
            let icon = url.map { NSWorkspace.shared.icon(forFile: $0.path) }
                ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil)!
            return Entry(id: candidate.bundle, name: candidate.name, icon: icon, kind: kind)
        }
    }

    private func hiddenBinding(_ bundle: String) -> Binding<Bool> {
        Binding {
            hiddenApps.contains(bundle)
        } set: { hide in
            var hidden = Set(hiddenApps)
            if hide {
                hidden.insert(bundle)
            } else {
                hidden.remove(bundle)
            }
            hiddenApps = hidden.sorted()
            NativeHiding.reapply()
        }
    }
}

private struct AboutPane: View {
    var body: some View {
        VStack(spacing: 0) {
            SymbolTile(symbol: "bed.double.fill", size: 96)
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
            Text("UnderTheBed")
                .font(.largeTitle.weight(.semibold))
                .padding(.top, 20)
            Text("Version \(AppInfo.releaseVersionNumber ?? "?") (\(AppInfo.buildVersionNumber ?? "?"))")
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            Text("Keeps menu bar icons out of sight until you need them")
                .font(.callout)
                .multilineTextAlignment(.center)
                .padding(.top, 16)
            Text("A fork of Dozer by Mortennn")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            Button("Quit UnderTheBed") { NSApp.terminate(nil) }
                .buttonStyle(.glass)
                .controlSize(.large)
                .padding(.top, 24)
        }
        .padding(40)
        .frame(width: 400)
        .glassEffect(in: .rect(cornerRadius: 28))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
