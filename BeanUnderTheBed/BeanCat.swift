/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/. */

import SwiftUI

/// Everything about Bean that moves by itself, as a function of the seconds since he was called.
/// One clock drives every part, so nothing can start late or jump.
struct BeanMotion {
    static let fall = 0.34

    /// 1 = still under the bed frame, 0 = sitting on the box.
    var lift = 0.0
    /// Added to his height; his width gives way to match.
    var stretch = 0.0
    /// Degrees. Ears and tail trail behind the body.
    var leftEar = 0.0
    var rightEar = 0.0
    var tail = 0.0
    /// 1 = eyes as his mood wants them, 0 = shut for a blink.
    var blink = 1.0
    /// 1 while he is still looking around after landing.
    var alert = 0.0
    /// How far asleep he is when nothing keeps him up.
    var doze = 0.0

    /// Sitting still, for Reduce Motion.
    static let still = BeanMotion()

    static func at(_ time: Double) -> BeanMotion {
        let time = max(time, 0)
        let landed = time - fall
        let idle = smooth(time, from: 0.9, to: 1.8)
        var motion = BeanMotion()

        let progress = min(time / fall, 1)
        motion.lift = 1 - progress * progress
        motion.stretch = 0.13 * sin(.pi * progress)
            - ring(landed, size: 0.36, decay: 7, speed: 13)
            + idle * 0.014 * sin(time * 2 * .pi / 3.4)

        let flop = ring(landed - 0.03, size: 26, decay: 6, speed: 14)
        // Two quick flicks of one ear now and then.
        let flick = 13 * pulse(time, every: 4.6, at: 2.6, width: 0.16) + 9 * pulse(time, every: 4.6, at: 2.82, width: 0.14)
        motion.leftEar = flop
        motion.rightEar = flop + flick
        motion.tail = ring(landed - 0.02, size: 34, decay: 3, speed: 8)
            + idle * (9 * sin(time * 2 * .pi / 2.8) + 3 * sin(time * 2 * .pi / 1.7))

        motion.blink = 1 - max(pulse(landed, every: .infinity, at: 0.02, width: 0.2),
                               pulse(time, every: 3.7, at: 2.1, width: 0.17))
        motion.alert = 1 - smooth(time, from: 1.0, to: 1.25)
        motion.doze = smooth(time, from: 2.2, to: 3.2)
        return motion
    }

    /// A damped wobble that starts from rest.
    private static func ring(_ time: Double, size: Double, decay: Double, speed: Double) -> Double {
        time <= 0 ? 0 : size * exp(-decay * time) * sin(speed * time)
    }

    private static func smooth(_ value: Double, from start: Double, to end: Double) -> Double {
        let progress = min(max((value - start) / (end - start), 0), 1)
        return progress * progress * (3 - 2 * progress)
    }

    /// 0 → 1 → 0 over `width` seconds, starting `at` seconds into each period.
    private static func pulse(_ time: Double, every period: Double, at start: Double, width: Double) -> Double {
        let local = (period.isFinite ? time.truncatingRemainder(dividingBy: period) : time) - start
        guard local > 0, local < width else { return 0 }
        let wave = sin(.pi * local / width)
        return wave * wave
    }
}

/// How Bean feels, set by what the pointer does and whether an app is off. SwiftUI animates between values.
struct BeanMood: Equatable {
    /// 1 = open, 0 = a happy closed curve.
    var leftEye: CGFloat = 0
    var rightEye: CGFloat = 0
    /// -1...1, where he looks along the row of apps.
    var look: CGFloat = 0
    /// 1 = looking down at an app.
    var attention: CGFloat = 0
    /// 1 = being petted.
    var petted: CGFloat = 0
    /// 1 = back under the bed.
    var away: CGFloat = 0
}

/// Bean: a round white ragdoll with a ruff, a plumed tail and blue eyes, sitting on y = `boxEdge`.
/// The origin of the drawing is the middle of his bottom, so he squashes onto the box.
struct BeanCat: View, Animatable {
    static let size = CGSize(width: 166, height: 104)
    static let boxEdge: CGFloat = 92

    var time: Double
    var motion: BeanMotion
    var mood: BeanMood

    typealias Pair<A: VectorArithmetic, B: VectorArithmetic> = AnimatablePair<A, B>
    var animatableData: Pair<Pair<CGFloat, CGFloat>, Pair<Pair<CGFloat, CGFloat>, Pair<CGFloat, CGFloat>>> {
        get {
            .init(.init(mood.leftEye, mood.rightEye),
                  .init(.init(mood.look, mood.attention), .init(mood.petted, mood.away)))
        }
        set {
            mood = BeanMood(leftEye: newValue.first.first, rightEye: newValue.first.second,
                            look: newValue.second.first.first, attention: newValue.second.first.second,
                            petted: newValue.second.second.first, away: newValue.second.second.second)
        }
    }

    private static let coat = Color(red: 1.0, green: 0.995, blue: 0.985)
    /// His coat in the shade.
    private static let shade = Color(red: 0.88, green: 0.87, blue: 0.88)
    private static let pink = Color(red: 0.97, green: 0.68, blue: 0.69)
    private static let iris = Color(red: 0.30, green: 0.62, blue: 0.96)
    private static let line = Color(red: 0.21, green: 0.16, blue: 0.16)
    private static let outline: CGFloat = 2.2

    var body: some View {
        Canvas { context, size in
            let lift = max(motion.lift, mood.away)
            var bean = context
            bean.translateBy(x: size.width / 2 - 6, y: Self.boxEdge)
            drawShadow(bean, lift: lift)
            bean.translateBy(x: 0, y: -lift * (Self.boxEdge + 14))
            // Leans toward what he looks at, and sways while petted.
            let sway = mood.petted * 2.2 * sin(time * 2 * .pi / 1.5)
            bean.rotate(by: .degrees(mood.look * 2.5 * mood.attention + sway))
            let stretch = motion.stretch + mood.petted * 0.018 * sin(time * 2 * .pi / 0.75) + mood.away * 0.1
            bean.scaleBy(x: 1 - stretch * 0.75, y: 1 + stretch)

            drawTail(bean)
            drawBody(bean)
            drawFace(bean)
            drawPaws(bean)
            drawFloaters(context, size: size)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }

    private func drawShadow(_ context: GraphicsContext, lift: Double) {
        let width = 84 * (1 - 0.5 * lift)
        context.fill(Path(ellipseIn: CGRect(x: -width / 2, y: -2, width: width, height: 7)),
                     with: .color(.black.opacity(0.28 * (1 - lift))))
    }

    private func drawTail(_ context: GraphicsContext) {
        // The tip swings furthest and a little late, so the tail bends instead of turning like a stick.
        let swing = motion.tail + mood.petted * 7 * sin(time * 2 * .pi / 0.9)
        let root = CGPoint(x: 30, y: -8), tip = CGPoint(x: 59 + swing * 0.5, y: -42 + abs(swing) * 0.14)
        let bend = CGPoint(x: 52, y: -1), lag = CGPoint(x: 63 - swing * 0.12, y: -18)
        // A plume: thin at the root, full in the middle, pointed at the tip.
        var edges: (left: [CGPoint], right: [CGPoint]) = ([], [])
        for step in 0...14 {
            let t = Double(step) / 14, u = 1 - t
            func mix(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                u * u * u * a + 3 * u * u * t * b + 3 * u * t * t * c + t * t * t * d
            }
            func slope(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                u * u * (b - a) + 2 * u * t * (c - b) + t * t * (d - c)
            }
            let center = CGPoint(x: mix(root.x, bend.x, lag.x, tip.x), y: mix(root.y, bend.y, lag.y, tip.y))
            let along = CGPoint(x: slope(root.x, bend.x, lag.x, tip.x), y: slope(root.y, bend.y, lag.y, tip.y))
            let length = max(hypot(along.x, along.y), 0.001)
            let width = (4 * u + 11 * sin(.pi * pow(t, 0.8))) * 0.85
            let side = CGPoint(x: -along.y / length * width, y: along.x / length * width)
            edges.left.append(CGPoint(x: center.x + side.x, y: center.y + side.y))
            edges.right.append(CGPoint(x: center.x - side.x, y: center.y - side.y))
        }
        var tail = Path()
        tail.addLines(edges.left + edges.right.reversed())
        tail.closeSubpath()
        context.stroke(tail, with: .color(Self.line), style: StrokeStyle(lineWidth: Self.outline * 2, lineJoin: .round))
        context.fill(tail, with: .linearGradient(Gradient(colors: [Self.shade, Self.coat]),
                                                 startPoint: root, endPoint: CGPoint(x: 58, y: -30)))
    }

    /// Head and body in one, with a tuft of fur on each cheek.
    private static let torso = Path { path in
        let right: [(CGPoint, CGPoint, CGPoint)] = [
            (CGPoint(x: 33, y: -53), CGPoint(x: 15, y: -71), CGPoint(x: 27, y: -66)),
            (CGPoint(x: 42, y: -33), CGPoint(x: 36, y: -47), CGPoint(x: 38, y: -38)),
            (CGPoint(x: 38, y: -32.5), CGPoint(x: 41, y: -32), CGPoint(x: 39, y: -32)),
            (CGPoint(x: 43, y: -26), CGPoint(x: 39, y: -29), CGPoint(x: 41, y: -27)),
            (CGPoint(x: 32, y: 0), CGPoint(x: 47, y: -14), CGPoint(x: 50, y: -2))
        ]
        path.move(to: CGPoint(x: 0, y: -71))
        for (end, control1, control2) in right {
            path.addCurve(to: end, control1: control1, control2: control2)
        }
        path.addCurve(to: CGPoint(x: -32, y: 0), control1: CGPoint(x: 18, y: 1.5), control2: CGPoint(x: -18, y: 1.5))
        // The left side is the right one, mirrored and walked back up.
        let ends = [CGPoint(x: 0, y: -71)] + right.map(\.0)
        for index in right.indices.reversed() {
            let (_, control1, control2) = right[index]
            path.addCurve(to: CGPoint(x: -ends[index].x, y: ends[index].y),
                          control1: CGPoint(x: -control2.x, y: control2.y), control2: CGPoint(x: -control1.x, y: control1.y))
        }
    }

    /// The ruff under his chin.
    private static let ruff = Path { path in
        path.move(to: CGPoint(x: -19, y: -29))
        for (x, y) in [(-13.0, -23.0), (-7, -20), (0, -17.5), (7, -20), (13, -23), (19, -29)] {
            let from = path.currentPoint ?? .zero
            path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: (from.x + x) / 2, y: max(from.y, y) + 3.5))
        }
    }

    private static func ear(_ points: [CGPoint]) -> Path {
        Path { path in
            path.move(to: points[0])
            path.addQuadCurve(to: points[1], control: CGPoint(x: points[0].x + 4, y: points[1].y + 8))
            path.addQuadCurve(to: points[2], control: CGPoint(x: points[2].x + 1, y: points[1].y + 12))
            path.closeSubpath()
        }
    }

    private static let outerEar = ear([CGPoint(x: 8, y: -66), CGPoint(x: 25, y: -85), CGPoint(x: 33, y: -50)])
    private static let innerEar = ear([CGPoint(x: 15, y: -66), CGPoint(x: 24.5, y: -79), CGPoint(x: 29, y: -56)])

    private func drawBody(_ context: GraphicsContext) {
        // Outlines first and fills on top, so ears and body join into one shape.
        let round = StrokeStyle(lineWidth: Self.outline * 2, lineJoin: .round)
        let ears = [(side: -1.0, angle: motion.leftEar), (side: 1.0, angle: motion.rightEar)].map { ear in
            var half = context
            half.scaleBy(x: ear.side, y: 1)
            half.translateBy(x: 21, y: -60)
            half.rotate(by: .degrees(ear.angle + mood.petted * 7))
            half.translateBy(x: -21, y: 60)
            return half
        }
        ears.forEach { $0.stroke(Self.outerEar, with: .color(Self.line), style: round) }
        context.stroke(Self.torso, with: .color(Self.line), style: round)
        ears.forEach { $0.fill(Self.outerEar, with: .color(Self.coat)) }
        context.fill(Self.torso, with: .linearGradient(Gradient(colors: [Self.coat, Self.coat, Self.shade]),
                                                       startPoint: CGPoint(x: 0, y: -71), endPoint: .zero))
        ears.forEach { $0.fill(Self.innerEar, with: .color(Self.pink)) }
        context.stroke(Self.ruff, with: .color(Self.shade), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
    }

    private func drawFace(_ context: GraphicsContext) {
        var face = context
        // The face slides over the head when he looks around; the eyes go a little further.
        face.translateBy(x: mood.look * mood.attention * 4.5, y: mood.attention * 3)
        let gaze = CGSize(width: mood.look * mood.attention * 1.3, height: mood.attention * 1.2)
        let left = max(mood.leftEye, motion.alert) * (1 - mood.petted) * motion.blink
        let right = max(mood.rightEye, motion.alert) * (1 - mood.petted) * motion.blink
        // A blink shuts flat; only a content eye curves up.
        drawEye(face, x: -15, open: left, smile: 1 - max(mood.leftEye, motion.alert) * (1 - mood.petted), gaze: gaze)
        drawEye(face, x: 15, open: right, smile: 1 - max(mood.rightEye, motion.alert) * (1 - mood.petted), gaze: gaze)

        for side in [-1.0, 1.0] {
            var half = face
            half.scaleBy(x: side, y: 1)
            half.fill(Path(ellipseIn: CGRect(x: 19, y: -42, width: 10, height: 5.5)),
                      with: .color(Self.pink.opacity(0.55 + 0.35 * mood.petted)))
            var mouth = Path()
            mouth.move(to: CGPoint(x: 0, y: -40.5))
            mouth.addQuadCurve(to: CGPoint(x: 6, y: -39.5), control: CGPoint(x: 2.6, y: -35.5))
            half.stroke(mouth, with: .color(Self.line), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            for (start, end) in [(-44.0, -46.0), (-38.5, -37.5)] {
                var whisker = Path()
                whisker.move(to: CGPoint(x: 31, y: start))
                whisker.addLine(to: CGPoint(x: 38, y: end))
                half.stroke(whisker, with: .color(Self.line.opacity(0.8)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
        let nose = Path(roundedRect: CGRect(x: -2.6, y: -43.4, width: 5.2, height: 3.4), cornerRadius: 1.7)
        face.fill(nose, with: .color(Color(red: 0.92, green: 0.50, blue: 0.53)))
    }

    private func drawEye(_ context: GraphicsContext, x: CGFloat, open: CGFloat, smile: CGFloat, gaze: CGSize) {
        var eye = context
        eye.translateBy(x: x, y: -47)
        // Closing flattens the eye to a line; that line then bends into the smile. They meet at 0.22.
        if open > 0.22 {
            eye.translateBy(x: gaze.width, y: gaze.height)
            let lids = Path(ellipseIn: CGRect(x: -4.8, y: -5.2 * open, width: 9.6, height: 10.4 * open))
            eye.fill(lids, with: .color(Self.line))
            eye.clip(to: lids)
            eye.fill(Path(ellipseIn: CGRect(x: -3.6, y: -4, width: 7.2, height: 8)), with: .color(Self.iris))
            eye.fill(Path(ellipseIn: CGRect(x: -2, y: -2.8, width: 4, height: 5.6)), with: .color(Self.line))
            eye.fill(Path(ellipseIn: CGRect(x: -2.6, y: -3.6, width: 2.9, height: 2.9)), with: .color(.white))
        } else {
            let bend = (1 - open / 0.22) * smile * 4.6
            var lid = Path()
            lid.move(to: CGPoint(x: -4.8, y: bend * 0.35))
            lid.addQuadCurve(to: CGPoint(x: 4.8, y: bend * 0.35), control: CGPoint(x: 0, y: -bend * 1.3))
            eye.stroke(lid, with: .color(Self.line), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    private func drawPaws(_ context: GraphicsContext) {
        for (x, phase) in [(-11.0, 0.0), (11.0, Double.pi)] {
            // Petted, he kneads the box.
            let knead = mood.petted * max(0, sin(time * 2 * .pi / 0.75 + phase)) * 4
            var paw = Path()
            paw.move(to: CGPoint(x: x - 6, y: -17 - knead * 0.5))
            paw.addCurve(to: CGPoint(x: x, y: 4 - knead), control1: CGPoint(x: x - 7, y: -4 - knead), control2: CGPoint(x: x - 8, y: 4 - knead))
            paw.addCurve(to: CGPoint(x: x + 6, y: -17 - knead * 0.5), control1: CGPoint(x: x + 8, y: 4 - knead), control2: CGPoint(x: x + 7, y: -4 - knead))
            context.fill(paw, with: .color(Self.coat))
            context.stroke(paw, with: .color(Self.line), style: StrokeStyle(lineWidth: Self.outline, lineCap: .round))
            for toe in [x - 2.1, x + 2.1] {
                var crease = Path()
                crease.move(to: CGPoint(x: toe, y: 2 - knead))
                crease.addLine(to: CGPoint(x: toe, y: -1.6 - knead))
                context.stroke(crease, with: .color(Self.line), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
    }

    /// Hearts while petted, a "z" now and then while he dozes.
    private func drawFloaters(_ context: GraphicsContext, size: CGSize) {
        let asleep = motion.doze * (1 - mood.leftEye) * (1 - mood.petted) * (1 - mood.away)
        for (symbol, amount, color, seconds) in [("heart.fill", mood.petted, Self.pink, 1.5), ("z", asleep, Color.white, 2.8)] where amount > 0.01 {
            for offset in [0.0, 0.5] {
                let progress = (time / seconds + offset).truncatingRemainder(dividingBy: 1)
                var floater = context
                floater.opacity = amount * sin(.pi * progress) * 0.9
                floater.translateBy(x: size.width / 2 + 34 + progress * 9 + 3 * sin(progress * 7), y: 30 - progress * 22)
                let scale = 0.6 + 0.4 * progress
                floater.scaleBy(x: scale, y: scale)
                let text = symbol == "z" ? Text("z").font(.system(size: 13, weight: .bold, design: .rounded))
                    : Text(Image(systemName: symbol)).font(.system(size: 11))
                floater.draw(text.foregroundStyle(color), at: .zero)
            }
        }
    }
}
