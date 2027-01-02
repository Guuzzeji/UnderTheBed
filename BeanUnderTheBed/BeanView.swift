/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import SwiftUI

/// A hidden app on Bean's box.
struct BeanApp: Identifiable, Equatable {
    let id: String
    let name: String
    let icon: NSImage
    let isRunning: Bool
}

/// What the notch window shows. `BeanNotch` writes it.
final class BeanModel: ObservableObject {
    @Published var isOpen = false
    @Published var apps: [BeanApp] = []
    /// Height of the visible part, for telling when the mouse has left it.
    @Published var height: CGFloat = 0
    /// The screen has a real notch.
    @Published var hasNotch = false
    /// The window is on screen, which outlasts `isOpen` by the closing animation.
    @Published var isVisible = false
    /// What the pointer is over: an app's id, or `bean`.
    @Published var pointed: String?
    static let bean = "bean"
    /// Where each of those sits, from the window's top left. `BeanNotch` checks the pointer against them,
    /// because SwiftUI's `onHover` stays silent in a window that never becomes key.
    var targets: [String: CGRect] = [:]
    @Published var notchSize = CGSize(width: 190, height: 32)
    @Published var isHiding = true
    /// Icons are off in System Settings, so there is nothing to show or hide here.
    @Published var macOSHides = false
    /// Bundle identifier of an app that did not quit when asked.
    @Published var stuck: String?
    @Published var restarting: Set<String> = []
}

struct BeanActions {
    var open: (BeanApp) -> Void = { _ in }
    var restart: (BeanApp) -> Void = { _ in }
    var forceRestart: (BeanApp) -> Void = { _ in }
    var toggleIcons: () -> Void = {}
    var settings: () -> Void = {}
}

/// The notch is the bed frame. Opened, it makes room for Bean lying on a cardboard box that holds the apps.
struct BeanView: View {
    static let width: CGFloat = 420
    static let columns = 6

    @ObservedObject var model: BeanModel
    var actions = BeanActions()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When Bean was called; his motion counts from here.
    @State private var calledAt = Date.distantPast
    @State private var leftAt = Date.distantPast
    @State private var sceneHeight: CGFloat = 0
    @State private var thump = 0

    private var off: [BeanApp] { model.apps.filter { !$0.isRunning } }

    private var mood: BeanMood {
        var mood = BeanMood()
        mood.away = model.isOpen || reduceMotion ? 0 : 1
        mood.petted = model.pointed == BeanModel.bean ? 1 : 0
        if let index = model.apps.firstIndex(where: { $0.id == model.pointed }) {
            let columns = min(Self.columns, model.apps.count)
            let position = (CGFloat(index % columns) + 0.5) / CGFloat(columns) * Self.width
            mood.look = min(max((position - 90) / 130, -1), 1)
            mood.attention = 1
            mood.leftEye = 1
            mood.rightEye = 1
        } else if !off.isEmpty {
            // Keeps one eye on things.
            mood.leftEye = 1
        }
        return mood
    }

    var body: some View {
        VStack(spacing: 0) {
            // A drawn notch grows out of the screen edge; a real one is always there.
            Color.clear.frame(height: model.isOpen || model.hasNotch ? model.notchSize.height : 0)
            scene
                .frame(width: Self.width)
                .fixedSize()
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { sceneHeight = $0 }
                .frame(height: model.isOpen ? sceneHeight : 0, alignment: .top)
                .clipped()
        }
        .frame(width: model.isOpen ? Self.width : model.notchSize.width)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { model.height = $0 }
        .background(.black)
        .clipShape(.rect(bottomLeadingRadius: model.isOpen ? 22 : 10, bottomTrailingRadius: model.isOpen ? 22 : 10))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(notchAnimation, value: model.isOpen)
        .onChange(of: model.isOpen) { _, isOpen in
            guard isOpen else {
                leftAt = .now
                return
            }
            // Called back before he was gone: he turns around instead of starting over.
            guard Date.now.timeIntervalSince(leftAt) > 0.25 else { return }
            calledAt = .now
            thump += 1
        }
    }

    private var notchAnimation: Animation {
        if reduceMotion { return .easeOut(duration: 0.15) }
        return model.isOpen ? .spring(duration: 0.38, bounce: 0.2) : .spring(duration: 0.3, bounce: 0).delay(0.06)
    }

    private var scene: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                bean
                Spacer()
                status
            }
            .padding(.horizontal, 8)
            shelf
                // The box takes the landing.
                .keyframeAnimator(initialValue: 0.0, trigger: thump) { [reduceMotion] content, dip in
                    content.offset(y: reduceMotion ? 0 : dip)
                } keyframes: { _ in
                    LinearKeyframe(0, duration: BeanMotion.fall)
                    CubicKeyframe(2.5, duration: 0.07)
                    SpringKeyframe(0, duration: 0.35, spring: .bouncy)
                }
            footer
        }
        .background { CardboardBox().padding(.top, BeanCat.boxEdge) }
        .background {
            UnderBedLight()
                .frame(height: BeanCat.boxEdge)
                .frame(maxHeight: .infinity, alignment: .top)
        }
        // Bean comes from under the frame, not over it.
        .clipped()
        .padding([.horizontal, .bottom], 8)
    }

    private var bean: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: reduceMotion || !model.isVisible)) { timeline in
            let time = max(timeline.date.timeIntervalSince(calledAt), 0)
            BeanCat(time: reduceMotion ? 0 : time, motion: reduceMotion ? .still : .at(time), mood: mood)
                .animation(.easeIn(duration: 0.2), value: mood.away)
                .animation(.spring(duration: 0.35, bounce: 0.15), value: mood)
        }
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: { model.targets[BeanModel.bean] = $0 })
    }

    private var status: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(headline)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
            if !model.apps.isEmpty {
                Text("\(model.apps.count - off.count) of \(model.apps.count) running")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.65))
            }
        }
        .lineLimit(2)
        .multilineTextAlignment(.trailing)
        .frame(maxWidth: 200, maxHeight: BeanCat.boxEdge, alignment: .trailing)
    }

    private var headline: String {
        switch (model.apps.count, off.count) {
        case (0, _): "Nothing under the bed"
        case (_, 0): "Everything is on"
        case (_, 1): "\(off[0].name) is off"
        case (_, 2): "\(off[0].name) and \(off[1].name) are off"
        default: "\(off.count) apps are off"
        }
    }

    private var shelf: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: min(Self.columns, max(model.apps.count, 1))), spacing: 6) {
            ForEach(model.apps) { app in
                BeanAppButton(app: app, isHovered: model.pointed == app.id, isStuck: model.stuck == app.id,
                              isRestarting: model.restarting.contains(app.id), actions: actions)
                    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: { model.targets[app.id] = $0 })
            }
        }
        .padding(.horizontal, 10)
    }

    private var footer: some View {
        HStack {
            if !model.macOSHides {
                Button(model.isHiding ? "Show All Icons" : "Hide Icons", action: actions.toggleIcons)
            }
            Spacer()
            Button("Settings…", action: actions.settings)
        }
        .buttonStyle(.plain)
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(CardboardBox.ink)
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }
}

/// Running: color icon, click opens its menu. Off: grey icon and "Off", click starts it.
private struct BeanAppButton: View {
    let app: BeanApp
    let isHovered: Bool
    let isStuck: Bool
    let isRestarting: Bool
    let actions: BeanActions

    var body: some View {
        Button { actions.open(app) } label: {
            VStack(spacing: 3) {
                Image(nsImage: app.icon)
                    .resizable()
                    .frame(width: 34, height: 34)
                    .scaleEffect(isHovered ? 1.1 : 1)
                    .animation(.spring(duration: 0.25, bounce: 0.35), value: isHovered)
                    .saturation(app.isRunning ? 1 : 0)
                    .opacity(app.isRunning && !isRestarting ? 1 : 0.4)
                    .overlay {
                        if !app.isRunning {
                            Text("Off")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(CardboardBox.ink, in: .capsule)
                        }
                    }
                Text(isRestarting ? "Restarting" : app.name)
                    .font(.system(size: 10))
                    .foregroundStyle(CardboardBox.ink)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(CardboardBox.ink.opacity(isHovered ? 0.14 : 0), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isRestarting)
        .overlay(alignment: .topTrailing) {
            if app.isRunning, !isRestarting, isHovered || isStuck {
                restartButton
            }
        }
        .help(app.isRunning ? "Open \(app.name)'s menu" : "Start \(app.name)")
        .accessibilityLabel("\(app.name), \(app.isRunning ? "running" : "off")")
        .accessibilityAction(named: "Restart") { actions.restart(app) }
    }

    private var restartButton: some View {
        Button { isStuck ? actions.forceRestart(app) : actions.restart(app) } label: {
            Group {
                if isStuck {
                    Text("Force Quit").font(.system(size: 9, weight: .bold)).padding(.horizontal, 5)
                } else {
                    Image(systemName: "arrow.clockwise").font(.system(size: 9, weight: .bold)).frame(width: 18)
                }
            }
            .fixedSize()
            .frame(height: 18)
            .foregroundStyle(.white)
            .background(isStuck ? Color(red: 0.72, green: 0.16, blue: 0.12) : CardboardBox.ink, in: .capsule)
        }
        .buttonStyle(.plain)
        .help(isStuck ? "\(app.name) did not quit. Force it to quit and start it again" : "Restart \(app.name)")
        .accessibilityLabel(isStuck ? "Force quit \(app.name)" : "Restart \(app.name)")
    }
}

/// The dark under the bed, with a little light reaching in near the floor.
struct UnderBedLight: View {
    var body: some View {
        LinearGradient(colors: [.black, Color(red: 0.17, green: 0.13, blue: 0.11)], startPoint: .top, endPoint: .bottom)
    }
}

/// The box Bean sleeps on.
struct CardboardBox: View {
    static let ink = Color(red: 0.20, green: 0.13, blue: 0.08)
    /// Cardboard, dark enough for a white switch knob on it.
    static let accent = Color(red: 0.69, green: 0.46, blue: 0.27)
    /// The bottom corners.
    var cornerRadius: CGFloat = 15
    private var lip: CGFloat { min(cornerRadius, 3) }

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: lip, bottomLeadingRadius: cornerRadius,
                               bottomTrailingRadius: cornerRadius, topTrailingRadius: lip)
            .fill(Color(red: 0.76, green: 0.58, blue: 0.40))
            .overlay(alignment: .top) {
                // The lid's lip.
                VStack(spacing: 0) {
                    Color(red: 0.83, green: 0.66, blue: 0.48).frame(height: 15)
                    Color(red: 0.60, green: 0.44, blue: 0.29).frame(height: 1)
                }
                .clipShape(.rect(topLeadingRadius: lip, topTrailingRadius: lip))
            }
    }
}
