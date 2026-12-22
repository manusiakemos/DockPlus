import CoreGraphics
import Foundation

/// Decides where one window goes to stay clear of the dock, from the frames it has had.
nonisolated struct WindowHistory {
    /// A maximized or tiled window that was moved clear of the dock.
    private struct Fit {
        /// The frame that reached under the dock.
        let tiled: CGRect
        var fitted: CGRect

        /// Whether a window at `frame` is still where it was put.
        func holds(_ frame: CGRect?) -> Bool {
            frame?.isClose(to: fitted) == true
        }
    }

    private struct Move {
        let date: Date
        let from: CGRect
        let to: CGRect
        /// How often in a row the window has been put straight back.
        let retries: Int
        /// The number of moves without a longer pause in between.
        let streak: Int
    }

    private var frame: CGRect?
    /// The last frame in which the window was not maximized, to return to when it is zoomed again.
    private var normalFrame: CGRect?
    private var fit: Fit?
    private var lastMove: Move?
    private var hasGivenUp = false

    /// Call while the window is in full screen. It can come back maximized, which does not mean that the
    /// user zoomed it again.
    mutating func enterFullScreen() {
        frame = nil
    }

    /// The frame the window should get now that it is at `frame`, or nil to leave it there.
    /// `clearOfDock` returns nil for a frame that does not reach under the dock.
    mutating func nextFrame(
        from frame: CGRect, in visibleFrame: CGRect, now: Date = .now, clearOfDock: (CGRect) -> CGRect?
    ) -> CGRect? {
        let previous = self.frame
        self.frame = frame
        /// What the dock leaves free of the screen.
        let room = clearOfDock(visibleFrame) ?? visibleFrame
        /// The fit of a window that is already next to the dock.
        func fitNextToDock(_ frame: CGRect) -> Fit? {
            let tiled = CGRect(
                x: frame.minX - room.minX + visibleFrame.minX, y: frame.minY - room.minY + visibleFrame.minY,
                width: frame.width - room.width + visibleFrame.width,
                height: frame.height - room.height + visibleFrame.height)
            guard let target = clearOfDock(tiled), frame.isClose(to: target) else { return nil }
            return Fit(tiled: tiled, fitted: target)
        }

        if previous == nil, fit?.holds(frame) != true, let found = fitNextToDock(frame) {
            // DockPlus moved the window before it was restarted, or lost track of it in full screen.
            fit = found
            normalFrame = normalFrame ?? found.tiled
        }
        if let fit, fit.holds(frame) {
            // The dock can have a new size or edge.
            hasGivenUp = false
            guard let target = clearOfDock(fit.tiled), target != fit.fitted else { return nil }
            self.fit?.fitted = target
            return target
        }
        guard let target = clearOfDock(frame) else {
            hasGivenUp = false
            if !frame.isAsBig(as: room) {
                normalFrame = frame
            }
            return nil
        }

        if hasGivenUp, frame == previous { return nil }
        let pause = lastMove.map { now.timeIntervalSince($0.date) } ?? .infinity
        let isStillAnimating = pause < 1
        let retries = isStillAnimating && lastMove?.from == frame ? (lastMove?.retries ?? 0) + 1 : 0
        let streak = pause < 5 ? (lastMove?.streak ?? 0) + 1 : 1
        // An app that keeps putting the window back insists on that frame.
        hasGivenUp = retries > 1 || streak > 10
        guard !hasGivenUp else { return nil }

        let isTile = DockGeometry.isTile(frame, in: visibleFrame)
        var destination = target
        if retries > 0, let lastMove {
            // An animation or the app itself put the window straight back.
            destination = lastMove.to
        } else if fit?.holds(previous) == true, frame.size == previous?.size, let moved = frame.moved(into: room) {
            // It was only dragged. Making it smaller each time would be a surprise.
            fit = fitNextToDock(moved)
            destination = moved
        } else if !isTile, !isStillAnimating, isZoomedAgain(from: previous, to: target) {
            let unzoomed = unzoomedFrame(in: room)
            fit = clearOfDock(unzoomed).map { Fit(tiled: unzoomed, fitted: $0) }
            destination = fit?.fitted ?? unzoomed
        } else {
            fit = Fit(tiled: frame, fitted: target)
            if isTile {
                normalFrame = frame
            }
        }
        lastMove = Move(date: now, from: frame, to: destination, retries: retries, streak: streak)
        return destination
    }

    /// Zooming a window that is clear of the dock makes it fill the screen again, because it does not
    /// have the frame the app zooms it to. The user expects its former size instead.
    private func isZoomedAgain(from previous: CGRect?, to target: CGRect) -> Bool {
        previous?.isClose(to: target) == true && fit?.holds(previous) == true
    }

    /// The normal frame, or one of that size in the middle of `room` if it was on another display. A
    /// window that has only been seen maximized gets a default size.
    private func unzoomedFrame(in room: CGRect) -> CGRect {
        var size = CGSize(width: room.width * 2 / 3, height: room.height * 3 / 4)
        if let normalFrame, !normalFrame.isAsBig(as: room) {
            if room.contains(CGPoint(x: normalFrame.midX, y: normalFrame.midY)) { return normalFrame }
            size = CGSize(width: min(normalFrame.width, room.width), height: min(normalFrame.height, room.height))
        }
        return CGRect(
            x: (room.midX - size.width / 2).rounded(), y: (room.midY - size.height / 2).rounded(),
            width: size.width.rounded(), height: size.height.rounded())
    }
}

nonisolated extension CGRect {
    /// Apps can round a frame they are given, e.g. to whole lines of text.
    private static let tolerance: CGFloat = 25

    fileprivate func isClose(to other: CGRect) -> Bool {
        abs(minX - other.minX) < Self.tolerance && abs(minY - other.minY) < Self.tolerance
            && abs(width - other.width) < Self.tolerance && abs(height - other.height) < Self.tolerance
    }

    fileprivate func isAsBig(as other: CGRect) -> Bool {
        width > other.width - 40 && height > other.height - 40
    }

    /// The closest frame of this size inside `other`, or nil if it is too big.
    fileprivate func moved(into other: CGRect) -> CGRect? {
        guard width <= other.width, height <= other.height else { return nil }
        return CGRect(
            x: min(max(minX, other.minX), other.maxX - width),
            y: min(max(minY, other.minY), other.maxY - height),
            width: width, height: height)
    }
}
