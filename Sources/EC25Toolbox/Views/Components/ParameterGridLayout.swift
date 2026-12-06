import SwiftUI

extension EnvironmentValues {
    @Entry var parameterRefreshRevision: UInt64 = 0
}

enum ParameterFullWidth: LayoutValueKey {
    static let defaultValue = false
}

struct ParameterGridLayout: Layout {
    var columns: Int
    private let spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let width = proposal.width.flatMap { $0.isFinite ? max(0, $0) : nil } ?? idealWidth(subviews)
        let frames = frames(width: width, subviews: subviews)
        return CGSize(width: width, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (cell, frame) in zip(subviews, frames(width: max(0, bounds.width), subviews: subviews)) {
            cell.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                       anchor: .topLeading, proposal: ProposedViewSize(width: frame.width, height: nil))
        }
    }

    private func idealWidth(_ subviews: Subviews) -> CGFloat {
        var compact: CGFloat = 0
        var wide: CGFloat = 0
        for cell in subviews {
            let width = cell.sizeThatFits(.unspecified).width
            if cell[ParameterFullWidth.self] { wide = max(wide, width) }
            else { compact = max(compact, width) }
        }
        return max(wide, compact * CGFloat(columns) + spacing * CGFloat(columns - 1))
    }

    private func frames(width: CGFloat, subviews: Subviews) -> [CGRect] {
        let columnWidth = max(10, (width - spacing * CGFloat(columns - 1)) / CGFloat(columns))
        var column = 0
        var rowY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var result: [CGRect] = []
        result.reserveCapacity(subviews.count)

        for cell in subviews {
            let wide = cell[ParameterFullWidth.self]
            if wide && column > 0 {
                rowY += rowHeight + spacing
                rowHeight = 0
                column = 0
            }
            let cellWidth = wide ? width : columnWidth
            let height = cell.sizeThatFits(ProposedViewSize(width: cellWidth, height: nil)).height
            result.append(CGRect(x: CGFloat(column) * (columnWidth + spacing), y: rowY,
                                 width: cellWidth, height: height))
            rowHeight = max(rowHeight, height)
            column += 1
            if wide || column == columns {
                rowY += rowHeight + spacing
                rowHeight = 0
                column = 0
            }
        }
        return result
    }
}

struct ParameterCellMovement: ViewModifier {
    private struct Placement: Equatable, Sendable {
        var frame: CGRect
        var containerWidth: CGFloat
        var revision: UInt64
        var wideIDs: [String]
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var movement: ParameterCellPath?
    @State private var trigger: UInt64 = 0
    var space: Namespace.ID
    var revision: UInt64
    var wideIDs: [String]

    func body(content: Content) -> some View {
        let path = movement
        let reduced = reduceMotion
        return content.keyframeAnimator(initialValue: 1.0, trigger: trigger) { cell, progress in
            cell.visualEffect { effect, _ in
                let position = path?.offset(at: progress) ?? .zero
                let horizontalScale = path?.horizontalScale(at: progress) ?? 1
                return effect.scaleEffect(x: reduced ? 1 : horizontalScale, y: 1, anchor: .leading)
                    .offset(x: reduced ? 0 : position.x, y: reduced ? 0 : position.y)
                    .opacity(reduced && path != nil ? 0.5 + 0.5 * progress : 1)
            }
        } keyframes: { _ in
            MoveKeyframe(0)
            LinearKeyframe(1, duration: reduced ? 0.15 : 0.20, timingCurve: .easeInOut)
        }
        .onGeometryChange(for: Placement.self) { proxy in
            let frame = proxy.frame(in: .named(space))
            let width = proxy.bounds(of: .named(space))?.width ?? 0
            return Placement(frame: frame, containerWidth: width, revision: revision, wideIDs: wideIDs)
        } action: { old, new in
            if old.containerWidth != new.containerWidth || (old.revision == new.revision && old.frame != new.frame) {
                movement = nil
            }
            guard old.revision != new.revision, old.wideIDs != new.wideIDs,
                  old.frame != new.frame, !old.frame.isEmpty, !new.frame.isEmpty,
                  old.containerWidth == new.containerWidth, new.containerWidth > 0 else { return }
            movement = ParameterCellPath(start: old.frame, end: new.frame, width: new.containerWidth)
            trigger = new.revision
        }
    }
}

struct ParameterCellPath: Sendable {
    var start: CGRect
    var end: CGRect
    var width: CGFloat

    func offset(at progress: Double) -> CGPoint {
        let progress = CGFloat(progress)
        let x = start.minX - end.minX
        let y = start.minY - end.minY
        guard abs(y) > 0.5 else { return CGPoint(x: x * (1 - progress), y: 0) }
        if progress < 0.5 {
            return CGPoint(x: x + (width - start.minX) * progress * 2, y: y)
        }
        return CGPoint(x: -(end.maxX) * (1 - progress) * 2, y: 0)
    }

    func horizontalScale(at progress: Double) -> CGFloat {
        guard end.width > 0 else { return 1 }
        let ratio = start.width / end.width
        if abs(start.minY - end.minY) > 0.5 { return progress < 0.5 ? ratio : 1 }
        return ratio + (1 - ratio) * progress
    }
}
