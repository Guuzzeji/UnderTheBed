/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

public final class BedIcons {
    static var shared = BedIcons()
    private var bedIcons: [HelperstatusIcon] = []
    private var timerToCheckUserInteraction = Timer()
    private var timerToHideBedIcons = Timer()
    private var previousApp = NSRunningApplication()

    private init() {
        bedIcons.append(NormalStatusIcon())

        // macOS 27+ hides by app, so the left icon alone marks what to hide; the right icon has no job.
        if !NativeHiding.isNeeded && (!hideBothBedIcons || !Defaults[.isShortcutSet]) {
            bedIcons.append(NormalStatusIcon())
        }

        if enableRemoveBedIcon && !NativeHiding.isNeeded {
            bedIcons.append(RemoveStatusIcon())
        }

        if hideStatusBarIconsAfterDelay {
            startTimer()
        }

        Defaults.observe(.isShortcutSet) { change in
            self.triggerHideBothBedIcons()
        }
        .tieToLifetime(of: self)
    }

    private func startUserInteractionTimer() {
        guard Defaults[.hideAfterDelayEnabled] else {
            stopUserInteractionTimer()
            return
        }
        timerToCheckUserInteraction = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            if self.isUserInteractingWithStatusBar() {
                self.resetTimer()
            }
        }
    }

    private func stopUserInteractionTimer() {
        timerToCheckUserInteraction.invalidate()
    }

    // MARK: Observe changes to settings
    public var hideStatusBarIconsAtLaunch: Bool = Defaults[.hideAtLaunchEnabled] {
        didSet {
            Defaults[.hideAtLaunchEnabled] = self.hideStatusBarIconsAtLaunch
        }
    }

    public var hideStatusBarIconsAfterDelay: Bool = Defaults[.hideAfterDelayEnabled] {
        didSet {
            Defaults[.hideAfterDelayEnabled] = self.hideStatusBarIconsAfterDelay
            if hideStatusBarIconsAfterDelay {
                startTimer()
            } else {
                stopTimer()
            }
        }
    }

    public var hideBothBedIcons: Bool = Defaults[.noIconMode] {
        didSet {
            Defaults[.noIconMode] = self.hideBothBedIcons
            triggerHideBothBedIcons()
        }
    }

    public func triggerHideBothBedIcons() {
        guard !NativeHiding.isNeeded else {
            show()
            return
        }
        let normalStatusIconsCount = bedIcons.filter { $0.type == .normal}.count
        if hideBothBedIcons && Defaults[.isShortcutSet] {
            if normalStatusIconsCount == 2 {
                let rightBedIcon = get(bedIcon: .normalRight)
                bedIcons.removeAll { $0 === rightBedIcon }
            }
        } else if !hideBothBedIcons && Defaults[.isShortcutSet] || !Defaults[.isShortcutSet] {
            if normalStatusIconsCount == 1 {
                show()
                bedIcons.append(NormalStatusIcon())
            }
        }
        show()
    }

    public var enableRemoveBedIcon: Bool = Defaults[.removeBedIconEnabled] {
        didSet {
            Defaults[.removeBedIconEnabled] = self.enableRemoveBedIcon
            if enableRemoveBedIcon && !NativeHiding.isNeeded {
                bedIcons.append(RemoveStatusIcon())
            } else {
                bedIcons.removeAll { $0.type == .remove }
            }
            showAll()
        }
    }

    public var enableIconAndMenu: Bool = Defaults[.showIconAndMenuEnabled] {
        didSet {
            Defaults[.showIconAndMenuEnabled] = self.enableIconAndMenu
            if self.enableIconAndMenu == false {
                _ = BedIcons.toggleDockIcon(showIcon: false)
                SettingsWindow.show(.general)
            }
        }
    }

    public var iconFontSize: Int = Defaults[.iconSize] {
        didSet {
            Defaults[.iconSize] = self.iconFontSize
            for icon in bedIcons {
                icon.setSize()
            }
        }
    }

    public var buttonPadding: CGFloat = Defaults[.buttonPadding] {
        didSet {
            Defaults[.buttonPadding] = self.buttonPadding
            for icon in bedIcons {
                icon.setSize()
            }
        }
    }

    // MARK: Public methods
    public func hide() {
        perform(action: .hide, statusIcon: .remove)
        perform(action: .hide, statusIcon: .normalLeft)
        if Defaults[.noIconMode] && Defaults[.isShortcutSet] {
            perform(action: .hide, statusIcon: .normalRight)
        }
        didHideStatusBarIcons()
        hideIconAndMenu()
    }

    public func hideAtLaunch() {
        if hideStatusBarIconsAtLaunch {
            Timer.scheduledTimer(withTimeInterval: 0.15, repeats: false) { _ in
                self.hide()
            }
        }
    }

    public func show() {
        resetTimer()
        perform(action: .hide, statusIcon: .remove)
        perform(action: .show, statusIcon: .normalLeft)
        if Defaults[.noIconMode] {
            perform(action: .show, statusIcon: .normalRight)
        }
        didShowStatusBarIcons()
        showIconAndMenu()
    }

    public func toggle() {
        if get(bedIcon: .normalLeft).isShown {
            hide()
        } else {
            show()
        }
    }

    public func toggleRemove() {
        if get(bedIcon: .remove).isShown {
            perform(action: .hide, statusIcon: .remove)
        } else {
            perform(action: .show, statusIcon: .remove)
        }
    }

    public func showIconAndMenu() {
        if NSWorkspace.shared.frontmostApplication?.bundleIdentifier != AppInfo.bundleIdentifier {
            previousApp = NSWorkspace.shared.frontmostApplication!
        }
        if Defaults[.showIconAndMenuEnabled] {
            _ = BedIcons.toggleDockIcon(showIcon: true)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    public func hideIconAndMenu() {
        if Defaults[.showIconAndMenuEnabled] {
            _ = BedIcons.toggleDockIcon(showIcon: false)
            if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == AppInfo.bundleIdentifier {
                previousApp.activate()
            }
        }
    }

    /// Force show all UnderTheBed icons
    public func showAll() {
        perform(action: .show, statusIcon: .remove)
        perform(action: .show, statusIcon: .normalLeft)
        perform(action: .show, statusIcon: .normalRight)
        didShowStatusBarIcons()
    }

    public func handleOptionClick() {
        showIconAndMenu()
        if get(bedIcon: .normalLeft).isShown {
            BedIcons.shared.perform(
                action: .toggle,
                statusIcon: .remove
            )
        } else {
            BedIcons.shared.perform(
                action: .show,
                statusIcon: .normalLeft
            )
            BedIcons.shared.perform(
                action: .show,
                statusIcon: .remove
            )
        }
        stopUserInteractionTimer()
        startUserInteractionTimer()
        resetTimer()
    }

    // MARK: Show/hide lifecycle
    private func didShowStatusBarIcons() {
        //startTimer()
        startUserInteractionTimer()
    }

    private func didHideStatusBarIcons() {
        stopTimer()
        stopUserInteractionTimer()
    }

    private func willHideStatusBarIcons() {
        guard Defaults[.hideAfterDelayEnabled] else {
            return
        }

        // don't hide on user interaction with menu bar
        guard !isUserInteractingWithStatusBar() else {
            resetTimer()
            return
        }

        BedIcons.shared.hide()
    }

    // MARK: timerToHideBedIcons methods
    private func startTimer() {
        guard Defaults[.hideAfterDelayEnabled] else {
            stopTimer()
            return
        }
        timerToHideBedIcons = Timer.scheduledTimer(withTimeInterval: Defaults[.hideAfterDelay], repeats: false) { (_: Timer) -> Void in
            self.willHideStatusBarIcons()
        }
    }

    private func stopTimer() {
        timerToHideBedIcons.invalidate()
    }

    func resetTimer() {
        self.stopTimer()
        self.startTimer()
    }

    // MARK: Private methods
    /// Will fail silently if statusIcon does not exist
    private func perform(action: StatusIconAction, statusIcon: BedIcon) {
        if statusIcon == .remove {
            // macOS 27+ never creates the remove icon: the Apps list replaces its always-hidden section.
            guard Defaults[.removeBedIconEnabled] && !NativeHiding.isNeeded else {
                return
            }
        }
        let theStatusIcon: HelperstatusIcon = get(bedIcon: statusIcon)
        switch action {
        case .show:
            theStatusIcon.show()
        case .hide:
            theStatusIcon.hide()
        case .toggle:
            theStatusIcon.toggle()
        }
        scheduleNativeHiding()
    }

    private var nativeHidingScheduled = false

    /// Applies the icons' state on macOS 27+ once per run-loop turn, since one user action performs several actions.
    private func scheduleNativeHiding() {
        guard NativeHiding.isNeeded, !nativeHidingScheduled else { return }
        nativeHidingScheduled = true
        DispatchQueue.main.async {
            self.nativeHidingScheduled = false
            let hidden = self.bedIcons.contains { $0.type == .normal && !$0.isShown }
            // "Hide both icons" also hides UnderTheBed's own icon while hidden; the shortcut brings it back.
            let keepSelf = !hidden || !(Defaults[.noIconMode] && Defaults[.isShortcutSet])
            NativeHiding.apply(hidden: hidden, keepSelf: keepSelf)
        }
    }

    /// Will crash if trying to get ´BedIcon´ which does not exist in the menu bar
    private func get(bedIcon: BedIcon) -> HelperstatusIcon {
        var normalStatusIconsXPosition: [CGFloat] = []
        for statusIcon in bedIcons where statusIcon.type == .normal {
            normalStatusIconsXPosition.append(statusIcon.xPositionOnScreen)
        }
        switch bedIcon {
        case .remove:
            guard let removeStatusIcon = bedIcons.first(where: { $0.type == .remove }) else {
                fatalError("Failed getting remove status icon")
            }
            return removeStatusIcon
        case .normalLeft:
            guard let leftStatusIcon = bedIcons.first(where: { $0.xPositionOnScreen == normalStatusIconsXPosition.min() }) else {
                fatalError("Failed getting status icon on the left")
            }
            return leftStatusIcon
        case .normalRight:
            guard let rightStatusIcon = bedIcons.first(where: { $0.xPositionOnScreen == normalStatusIconsXPosition.max() }) else {
                fatalError("Failed getting status icon on the right")
            }
            return rightStatusIcon
        }
    }

    /// hide and show dock icon and thus its menu bar: to free up space to show more menu bar icons
    public class func toggleDockIcon(showIcon state: Bool) -> Bool {
        if state {
            return NSApp.setActivationPolicy(NSApplication.ActivationPolicy.regular)
        } else {
            return NSApp.setActivationPolicy(NSApplication.ActivationPolicy.accessory)
        }
    }

    /// Whether a menu hangs from a menu bar: an on-screen pop-up menu window whose top edge sits within
    /// the menu bar's height of a screen's top. Menu bars are 24–37 pt, so no fixed height is assumed.
    func isUserInteractingWithStatusBar() -> Bool {
        guard let windowInfoList = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]],
              let primaryHeight = NSScreen.screens.first?.frame.maxY else {
            return false
        }
        // CG window coordinates are flipped: y = 0 at the top of the primary screen.
        let screenTops = NSScreen.screens.map { primaryHeight - $0.frame.maxY }

        return windowInfoList.contains { windowInfo in
            guard windowInfo[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.popUpMenuWindow)),
                  // The settings window near the menu bar must not stop auto-hide
                  windowInfo[kCGWindowOwnerPID as String] as? pid_t != getpid(),
                  let bounds = windowInfo[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary) else {
                return false
            }
            return screenTops.contains { abs(frame.minY - $0) <= 50 }
        }
    }
}
