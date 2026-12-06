import AppKit
import SwiftUI

enum ContinuityMotion {
    static let fade = Animation.easeInOut(duration: 0.15)

    @MainActor static var keyboardTriggered: Bool {
        let type = NSApp?.currentEvent?.type
        return type == .keyDown || type == .keyUp
    }

    static func reflow(_ duration: Double = 0.18, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: duration)
    }

    static func expand(_ duration: Double, keyboard: Bool = false) -> Animation {
        .timingCurve(0.32, 0.72, 0, 1, duration: keyboard ? duration * 0.72 : duration)
    }

    static func reveal(duration: Double = 0.18, reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity.animation(fade) }
        return .asymmetric(
            insertion: .opacity.animation(.easeOut(duration: duration * 0.5).delay(duration * 0.5)),
            removal: .opacity.animation(.easeIn(duration: duration * 0.3))
        )
    }
}

extension View {
    func continuityArrival(_ trigger: some Equatable & Sendable, from offset: CGFloat, duration: Double) -> some View {
        modifier(ContinuityArrival(trigger: trigger, offset: offset, duration: duration))
    }

    func continuityNavigation(_ arrival: NavigationArrival) -> some View {
        modifier(ContinuityNavigation(arrival: arrival))
    }

    func continuityFrame(_ id: String, flight: ContinuityFlight?,
                         leadingInset: CGFloat = 0, textWidth: CGFloat? = nil) -> some View {
        modifier(ContinuityAnchor(id: id, flight: flight, leadingInset: leadingInset, textWidth: textWidth))
    }

    func continuityFlight(_ flight: ContinuityFlight) -> some View {
        overlay {
            if let item = flight.item, item.end != nil, let frame = flight.frame {
                GeometryReader { geometry in
                    let origin = geometry.frame(in: .global).origin
                    item.drawing(width: item.destinationWidth, height: item.destinationHeight)
                        .scaleEffect(x: frame.width / item.destinationWidth,
                                     y: frame.height / item.destinationHeight, anchor: .leading)
                        .position(x: frame.minX - origin.x + item.destinationWidth / 2,
                                  y: frame.midY - origin.y)
                }
                .task(id: item.id) { await flight.play(item) }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .task(id: flight.item?.id) {
            guard let id = flight.item?.id else { return }
            try? await Task.sleep(for: .milliseconds(250))
            if !Task.isCancelled { flight.expireIfUnresolved(id) }
        }
        .onDisappear { flight.cancel() }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { _ in flight.cancel() }
    }
}

private struct ContinuityAnchor: ViewModifier {
    private struct Geometry: Equatable, Sendable {
        var id: String
        var frame: CGRect?
    }

    @State private var owner = UUID()
    var id: String
    var flight: ContinuityFlight?
    var leadingInset: CGFloat
    var textWidth: CGFloat?

    func body(content: Content) -> some View {
        let key = id
        let inset = leadingInset
        let measuredWidth = textWidth
        return content.onGeometryChange(for: Geometry.self) { proxy in
            let rect = proxy.frame(in: .global)
            let width = measuredWidth ?? rect.width
            let visible = proxy.bounds(of: .scrollView).map { viewport in
                viewport.insetBy(dx: -0.5, dy: -0.5).contains(
                    CGRect(x: inset, y: 0, width: width, height: rect.height)
                )
            } ?? true
            let fits = visible && inset + width <= rect.width + 0.5
            let frame = CGRect(x: rect.minX + inset, y: rect.minY, width: width, height: rect.height)
            return Geometry(id: key, frame: fits ? frame : nil)
        } action: { old, new in
            if old.id != new.id { flight?.setFrame(nil, for: old.id, owner: owner) }
            flight?.setFrame(new.frame, for: new.id, owner: owner)
        }
        .onDisappear { flight?.setFrame(nil, for: id, owner: owner) }
    }
}

private struct ContinuityArrival<Trigger: Equatable & Sendable>: ViewModifier {
    private struct Frame {
        var translation: CGFloat = 0
        var opacity = 1.0

        var isResting: Bool { abs(translation) < 0.01 && opacity > 0.999 }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var trigger: Trigger
    var offset: CGFloat
    var duration: Double

    func body(content: Content) -> some View {
        let distance = reduceMotion ? 0 : offset
        content.keyframeAnimator(initialValue: Frame(), trigger: trigger) { view, frame in
            view.visualEffect { effect, _ in
                effect.offset(x: distance == 0 ? 0 : frame.translation).opacity(frame.opacity)
            }
        } keyframes: { frame in
            let time = reduceMotion ? 0.15 : duration
            KeyframeTrack(\.translation) {
                MoveKeyframe(frame.isResting ? distance : frame.translation)
                LinearKeyframe(0, duration: time, timingCurve: .easeInOut)
            }
            KeyframeTrack(\.opacity) {
                MoveKeyframe(frame.isResting ? 0 : frame.opacity)
                LinearKeyframe(1, duration: time, timingCurve: .easeOut)
            }
        }
    }
}

struct NavigationArrival: Equatable, Sendable {
    var revision = 0
    var distance: CGFloat = -10
    var duration = 0.28
    var requestedAt: ContinuousClock.Instant?

    @MainActor mutating func select(from left: Bool) {
        revision += 1
        distance = left ? -10 : 10
        duration = ContinuityMotion.keyboardTriggered ? 0.20 : 0.28
        requestedAt = .now
    }
}

private struct ContinuityNavigation: ViewModifier {
    @State private var played = NavigationArrival()
    var arrival: NavigationArrival

    func body(content: Content) -> some View {
        content
            .continuityArrival(played, from: played.distance, duration: played.duration)
            .onChange(of: arrival, initial: true) { _, arrival in
                guard let time = arrival.requestedAt, time.duration(to: .now) < .milliseconds(220) else { return }
                played = arrival
            }
    }
}

extension EnvironmentValues {
    @Entry var navigationArrival = NavigationArrival()
    @Entry var numberHandoff: ContinuityFlight? = nil
}

@MainActor @Observable
final class ContinuityFlight {
    enum Drawing {
        case text(Text)
        case symbol(String)
    }

    struct Item: Identifiable {
        let id = UUID()
        var source: String
        var destination: String
        var start: CGRect
        var end: CGRect?
        var duration: Double
        var keyboard: Bool
        var drawing: Drawing

        var destinationWidth: CGFloat { max(1, end?.width ?? start.width) }
        var destinationHeight: CGFloat { max(1, end?.height ?? start.height) }

        @ViewBuilder func drawing(width: CGFloat, height: CGFloat) -> some View {
            switch drawing {
            case .text(let text):
                text.lineLimit(1).truncationMode(.middle).frame(width: width, height: height, alignment: .leading)
            case .symbol(let name):
                Image(systemName: name).resizable().scaledToFit().foregroundStyle(.secondary)
                    .frame(width: width, height: height)
            }
        }
    }

    private(set) var item: Item?
    private(set) var frame: CGRect?
    @ObservationIgnored private var frames: [String: (rect: CGRect, owner: UUID)] = [:]

    func begin(source: String, destination: String,
               drawing: Drawing, duration: Double, reduceMotion: Bool) {
        let start = frames[source]?.rect
        let isReversal = item?.source == destination && item?.destination == source && item?.end != nil
        let previousFrame = isReversal ? frame : nil
        cancel()
        guard !reduceMotion, let start, Self.usable(start) else { return }
        item = Item(source: source, destination: destination, start: start,
                    duration: duration, keyboard: ContinuityMotion.keyboardTriggered, drawing: drawing)
        frame = previousFrame
    }

    func setFrame(_ frame: CGRect?, for id: String, owner: UUID) {
        if let frame, Self.usable(frame) {
            frames[id] = (frame, owner)
        } else if frames[id]?.owner == owner {
            frames.removeValue(forKey: id)
        }
        guard var item, item.destination == id else { return }
        guard let end = frames[id]?.rect else {
            if item.end != nil { cancel() }
            return
        }
        guard item.end == nil else {
            if let previousEnd = item.end,
               abs(previousEnd.midY - end.midY) > 1 || abs(previousEnd.midX - end.midX) > 1 { cancel() }
            return
        }
        let widthRatio = end.width / item.start.width
        guard widthRatio >= 0.45, widthRatio <= 3.8 else { cancel(); return }
        item.end = end
        self.item = item
        if self.frame == nil { self.frame = item.start }
    }

    func expireIfUnresolved(_ id: UUID) {
        guard item?.id == id, item?.end == nil else { return }
        cancel()
    }

    func hides(_ id: String) -> Bool {
        guard let item, item.end != nil else { return false }
        return item.source == id || item.destination == id
    }

    func play(_ item: Item) async {
        await Task.yield()
        guard !Task.isCancelled, self.item?.id == item.id, let end = item.end else { return }
        withAnimation(ContinuityMotion.expand(item.duration, keyboard: item.keyboard)) {
            frame = end
        } completion: {
            if self.item?.id == item.id { self.cancel() }
        }
    }

    func cancel() {
        item = nil
        frame = nil
    }

    private static func usable(_ frame: CGRect) -> Bool {
        !frame.isEmpty && !frame.isInfinite && frame.midX.isFinite && frame.midY.isFinite
    }
}
