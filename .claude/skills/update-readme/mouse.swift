/* Moves and clicks the mouse for README demo recordings: `mouse glide X Y SECONDS`, `mouse click X Y`. */
import CoreGraphics
import Foundation
// mouse glide X Y SECONDS | mouse click
let a = CommandLine.arguments
func pos() -> CGPoint { CGEvent(source: nil)!.location }
func post(_ t: CGEventType, _ p: CGPoint) { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)!.post(tap: .cghidEventTap) }
if a[1] == "glide" {
    let from = pos(), to = CGPoint(x: Double(a[2])!, y: Double(a[3])!)
    let steps = max(1, Int(Double(a[4])! * 60))
    for i in 1...steps {
        let t = Double(i) / Double(steps), e = t < 0.5 ? 2*t*t : 1 - pow(-2*t + 2, 2) / 2
        post(.mouseMoved, CGPoint(x: from.x + (to.x - from.x) * e, y: from.y + (to.y - from.y) * e))
        usleep(16_666)
    }
    post(.mouseMoved, to)
} else {
    // click X Y: land exactly on the target, since menu tracking can drop moves
    let p = CGPoint(x: Double(a[2])!, y: Double(a[3])!)
    post(.mouseMoved, p); usleep(120_000)
    post(.leftMouseDown, p); usleep(60_000); post(.leftMouseUp, p)
}
