/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import SwiftUI
import Defaults
import LaunchAtLogin
import MASShortcut

enum SettingsPane: String, CaseIterable, Identifiable {
    case apps = "Apps", hiding = "Hiding", general = "General"

    var id: Self { self }
}

/// The one settings window. An agent app has no SwiftUI `Settings` scene, so AppKit hosts the view.
@Observable
final class SettingsWindow {
    static let shared = SettingsWindow()
    var pane = SettingsPane.apps
    @ObservationIgnored private var window: NSWindow?

    static func show(_ pane: SettingsPane) {
        shared.pane = pane
        if shared.window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            // The bed reaches up to the window's top edge, behind the window buttons.
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.title = "BeanUnderTheBed Settings"
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 560, height: 680))
            window.center()
            shared.window = window
        }
        NSApp.activate()
        shared.window?.makeKeyAndOrderFront(nil)
    }
}

// Controls write Defaults through `@Default`; `HiddenIcons` observes the keys and applies the side effects.

struct SettingsView: View {
    @Bindable private var settings = SettingsWindow.shared

    var body: some View {
        VStack(spacing: 0) {
            BedHeader()
            Picker("Settings", selection: $settings.pane) {
                ForEach(SettingsPane.allCases) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 280)
            .padding(.top, 16)

            Group {
                switch settings.pane {
                case .apps: AppsPane()
                case .hiding: HidingPane()
                case .general: GeneralPane()
                }
            }
            .formStyle(.grouped)
        }
        .tint(CardboardBox.accent)
        .frame(minWidth: 520, minHeight: 520)
        .ignoresSafeArea(edges: .top)
    }
}

/// Bean on his box, the same one as in the notch. Apps picked below land in it.
private struct BedHeader: View {
    private static let shown = 12
    @Default(.hiddenApps) private var hiddenApps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appearsActive) private var appearsActive
    @State private var apps = BeanApp.hidden()
    @State private var openedAt = Date.now
    @State private var isPetted = false
    /// Looking into the box, just after an app went in or out.
    @State private var isCurious = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                bean
                VStack(alignment: .leading, spacing: 4) {
                    Text(headline)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.white)
                    Text("Point at the top center of any screen to call Bean")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: BeanCat.boxEdge, alignment: .leading)
            }
            .frame(height: BeanCat.size.height, alignment: .top)
            .padding(.top, 28)
            .padding(.horizontal, 20)
            contents
        }
        .background { CardboardBox(cornerRadius: 0).padding(.top, 28 + BeanCat.boxEdge) }
        .background(alignment: .top) { UnderBedLight().frame(height: 28 + BeanCat.boxEdge) }
        .clipped()
        .task(id: hiddenApps) {
            let current = BeanApp.hidden()
            guard current != apps else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { apps = current }
            isCurious = true
            try? await Task.sleep(for: .seconds(1.1))
            if !Task.isCancelled {
                isCurious = false
            }
        }
    }

    private var bean: some View {
        // Still while another window is in use, so an open settings window costs nothing.
        TimelineView(.animation(minimumInterval: 1 / 60, paused: reduceMotion || !appearsActive)) { timeline in
            let time = max(timeline.date.timeIntervalSince(openedAt), 0)
            BeanCat(time: reduceMotion ? 0 : time, motion: reduceMotion ? .still : .at(time), mood: mood)
                .animation(.spring(duration: 0.35, bounce: 0.15), value: mood)
        }
        .onHover { isPetted = $0 }
    }

    private var mood: BeanMood {
        if isPetted { return BeanMood(petted: 1) }
        return isCurious ? BeanMood(leftEye: 1, rightEye: 1, look: 0.5, attention: 1) : BeanMood()
    }

    private var headline: String {
        switch apps.count {
        case 0: "Nothing under the bed yet"
        case 1: "1 app under the bed"
        default: "\(apps.count) apps under the bed"
        }
    }

    private var contents: some View {
        HStack(spacing: 8) {
            if apps.isEmpty {
                Text("Turn on an app below to put it in the box")
                    .font(.system(size: 13))
            }
            ForEach(apps.prefix(Self.shown)) { app in
                Image(nsImage: app.icon)
                    .resizable()
                    .frame(width: 28, height: 28)
                    .help(app.name)
                    .accessibilityLabel(app.name)
                    .transition(.offset(y: -12).combined(with: .opacity))
            }
            if apps.count > Self.shown {
                Text("+\(apps.count - Self.shown)").font(.system(size: 13)).monospacedDigit()
            }
        }
        .foregroundStyle(CardboardBox.ink)
        .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
}

private struct HidingPane: View {
    @Default(.macOSHidesIcons) private var macOSHides
    @Default(.hideAfterDelayEnabled) private var hideAfterDelay
    @Default(.hideAfterDelay) private var delay
    private static let menuBarSettings = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension")!

    var body: some View {
        Form {
            Section("Who hides the icons") {
                choice("Bean", isOn: !macOSHides, detail: """
                    Hides the apps in his box and can open their menus. Timers and other live items in the menu bar \
                    are hidden too. All icons show while you record the screen.
                    """) { macOSHides = false }
                choice("macOS", isOn: macOSHides, detail: """
                    You turn icons off in System Settings, and nothing else is hidden. Bean still shows what is \
                    running and can start and restart apps, but can't open the menu of an icon that is off.
                    """) { macOSHides = true }
                if macOSHides {
                    LabeledContent("Turn off each app in the Menu Bar list") {
                        Button("Open System Settings…") { NSWorkspace.shared.open(Self.menuBarSettings) }
                    }
                }
            }
            if !macOSHides {
                Section {
                    Toggle("Hide icons again automatically", isOn: $hideAfterDelay)
                    Picker("Hide after", selection: $delay) {
                        ForEach([3, 5, 10, 15, 20, 30], id: \.self) { Text("\($0) seconds").tag(TimeInterval($0)) }
                    }
                    .disabled(!hideAfterDelay)
                } header: {
                    Text("After Show All Icons")
                } footer: {
                    Text("The timer restarts whenever you use the menu bar")
                }
            }
        }
    }

    private func choice(_ title: String, isOn: Bool, detail: String, pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct GeneralPane: View {
    var body: some View {
        Form {
            Section {
                LaunchAtLogin.Toggle("Open at login")
            }
            Section {
                // HStack, not LabeledContent: the AppKit recorder has no ideal width, so LabeledContent wraps it.
                HStack {
                    Text("Call Bean")
                    Spacer()
                    ShortcutRecorder().frame(width: 160, height: 24)
                }
            } header: {
                Text("Keyboard shortcut")
            } footer: {
                Text("Works in any app. Press it again to send him back under the bed.")
            }
            Section("About") {
                LabeledContent("Version") {
                    Text("\(AppInfo.releaseVersionNumber ?? "?") (\(AppInfo.buildVersionNumber ?? "?"))").monospacedDigit()
                }
                LabeledContent("Originally based on", value: "Dozer by Mortennn")
                LabeledContent("No icon to click? Open BeanUnderTheBed again to get back here") {
                    Button("Quit") { NSApp.terminate(nil) }
                }
            }
        }
    }
}

private struct ShortcutRecorder: NSViewRepresentable {
    func makeNSView(context: Context) -> MASShortcutView {
        let view = MASShortcutView()
        view.associatedUserDefaultsKey = UserDefaultKeys.Shortcuts.ToggleMenuItems
        return view
    }

    func updateNSView(_: MASShortcutView, context: Context) {}
}

/// A running app, or one already under the bed.
private struct AppEntry: Identifiable {
    enum Kind { case menuBar, app, system }
    let id: String
    let name: String
    let icon: NSImage
    let kind: Kind

    static func all(hidden: Set<String>) -> [AppEntry] {
        NativeHiding.candidates(hidden: hidden).map { candidate in
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: candidate.bundle).first
            let url = running?.bundleURL ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: candidate.bundle)
            let kind: Kind = if let url, CandidateFilter.isSystemPath(url.path) {
                .system
            } else if running?.activationPolicy == .regular {
                .app
            } else {
                // Agents without a Dock icon, and hidden apps that are not running now.
                .menuBar
            }
            let icon = url.map { NSWorkspace.shared.icon(forFile: $0.path) }
                ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil)!
            return AppEntry(id: candidate.bundle, name: candidate.name, icon: icon, kind: kind)
        }
    }
}

private struct AppsPane: View {
    @Default(.hiddenApps) private var hiddenApps
    @State private var entries: [AppEntry] = []
    @State private var query = ""
    @State private var showSystem = false

    var body: some View {
        Form {
            Section {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search", text: $query, prompt: Text("Search"))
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
                    DisclosureGroup(isExpanded: Binding { showSystem || !query.isEmpty } set: { showSystem = $0 }) {
                        ForEach(system) { row($0) }
                    } label: {
                        LabeledContent("Parts of macOS", value: systemSummary(system))
                    }
                } footer: {
                    Text("Hidden like the others, but Bean does not list them")
                }
            }
            if !query.isEmpty && [AppEntry.Kind.menuBar, .app, .system].allSatisfy({ shown($0).isEmpty }) {
                Section {
                    Text("No apps match \u{201C}\(query)\u{201D}").foregroundStyle(.secondary)
                }
            }
        }
        .onAppear { entries = AppEntry.all(hidden: Set(hiddenApps)) }
    }

    private func systemSummary(_ entries: [AppEntry]) -> String {
        let count = entries.filter { hiddenApps.contains($0.id) }.count
        return count == 0 ? "None hidden" : "\(count) hidden"
    }

    @ViewBuilder
    private func section(_ title: String, _ kind: AppEntry.Kind) -> some View {
        let rows = shown(kind)
        if !rows.isEmpty {
            Section(title) {
                ForEach(rows) { row($0) }
            }
        }
    }

    private func row(_ entry: AppEntry) -> some View {
        Toggle(isOn: isHidden(entry.id)) {
            Label {
                Text(entry.name)
            } icon: {
                Image(nsImage: entry.icon).resizable().frame(width: 20, height: 20)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
    }

    private func shown(_ kind: AppEntry.Kind) -> [AppEntry] {
        entries.filter { $0.kind == kind && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
    }

    private func isHidden(_ bundle: String) -> Binding<Bool> {
        Binding {
            hiddenApps.contains(bundle)
        } set: { hide in
            let others = Set(hiddenApps).subtracting([bundle])
            hiddenApps = (hide ? others.union([bundle]) : others).sorted()
        }
    }
}
