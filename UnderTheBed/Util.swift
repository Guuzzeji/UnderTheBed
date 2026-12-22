/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import Cocoa
import Defaults

extension NSButton {
    var isChecked: Bool {
        get {
            state == .on
        }
        set {
            state = newValue ? .on : .off
        }
    }
}

struct Icons {
    var helperstatusIcon: NSImage {
        create(pointSize: CGFloat(Defaults[.iconSize]))
    }

    var removeStatusIcon: NSImage {
        create(pointSize: CGFloat(Defaults[.iconSize]) / 2)
    }

    private func create(pointSize: CGFloat) -> NSImage {
        guard let image = NSImage(systemSymbolName: "bed.double.fill", accessibilityDescription: "UnderTheBed")?
            .withSymbolConfiguration(.init(pointSize: pointSize, weight: .regular)) else {
            fatalError("get image failed")
        }
        image.isTemplate = true
        return image
    }
}
