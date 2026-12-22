import CoreGraphics
import Foundation
import Testing

struct WindowHistoryTests {
    private let normal = CGRect(x: 200, y: 100, width: 900, height: 600)
    private let filled = CGRect(x: 0, y: 0, width: 1512, height: 949)
    private let leftHalf = CGRect(x: 0, y: 0, width: 756, height: 949)
    private let fullScreen = CGRect(x: 0, y: 0, width: 1512, height: 982)
    /// `filled` without the 55 pt of the dock.
    private let fitted = CGRect(x: 55, y: 0, width: 1457, height: 949)
    /// For windows with an unknown former size.
    private let defaultFrame = CGRect(x: 298, y: 119, width: 971, height: 712)

    @Test func zoomingAgainRestoresTheFormerSize() {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == normal)
        window.change(to: filled)
        #expect(window.frame == fitted)
    }

    @Test func tilingAFilledWindowDoesNotRestoreIt() {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.change(to: leftHalf)
        #expect(window.frame == CGRect(x: 55, y: 0, width: 701, height: 949))
        window.change(to: filled)
        #expect(window.frame == fitted)
    }

    @Test func tilingToTheSameHalfAgainKeepsIt() {
        var window = TestWindow(at: normal)
        window.change(to: leftHalf)
        window.change(to: leftHalf)
        #expect(window.frame == CGRect(x: 55, y: 0, width: 701, height: 949))
    }

    /// Both halves have the same size, so it can look as if the window was dragged.
    @Test func tilingToTheOtherHalfAndBackFitsIt() {
        var window = TestWindow(at: normal)
        window.change(to: leftHalf)
        window.change(to: leftHalf.offsetBy(dx: 756, dy: 0))
        window.change(to: leftHalf)
        #expect(window.frame == CGRect(x: 55, y: 0, width: 701, height: 949))
    }

    @Test func aZoomedHalfReturnsToThatHalf() {
        var window = TestWindow(at: normal)
        window.change(to: leftHalf)
        window.change(to: filled)
        window.change(to: filled)
        #expect(window.frame == CGRect(x: 55, y: 0, width: 701, height: 949))
        window.reserved = 100
        window.check()
        #expect(window.frame == CGRect(x: 100, y: 0, width: 656, height: 949))
    }

    /// With a dock at the bottom, the window stays next to it.
    @Test(arguments: [DockPosition.left, .bottom]) func aDraggedHalfReturnsToWhereItWasDragged(position: DockPosition) {
        var window = TestWindow(at: normal)
        window.position = position
        window.change(to: leftHalf)
        let dragged = window.frame.offsetBy(dx: 300, dy: 0)
        window.change(to: dragged)
        window.change(to: filled)
        window.change(to: filled)
        #expect(window.frame == dragged)
    }

    /// Some apps zoom a window to the width of its content.
    @Test func aWindowZoomedToHalfTheWidthReturnsToItsFormerSize() {
        let zoomed = CGRect(x: 400, y: 0, width: 740, height: 949)
        var window = TestWindow(at: normal)
        window.position = .bottom
        window.change(to: zoomed)
        #expect(window.frame == CGRect(x: 400, y: 55, width: 740, height: 894))
        window.change(to: zoomed)
        #expect(window.frame == normal)
    }

    /// They were left there before DockPlus was restarted.
    @Test(arguments: [CGRect(x: 55, y: 0, width: 1457, height: 949), CGRect(x: 55, y: 0, width: 701, height: 949)])
    func windowsFittedBeforeARestartFollowTheDock(first: CGRect) {
        var window = TestWindow(at: first)
        #expect(window.frame == first)
        window.reserved = 100
        window.check()
        #expect(window.frame == CGRect(x: 100, y: 0, width: first.maxX - 100, height: 949))
    }

    /// `fitted` is where DockPlus left the window before it was restarted.
    @Test(arguments: [CGRect(x: 0, y: 0, width: 1512, height: 949), CGRect(x: 55, y: 0, width: 1457, height: 949)])
    func aWindowWithAnUnknownFormerSizeGetsOne(first: CGRect) {
        var window = TestWindow(at: first)
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == defaultFrame)
        window.change(to: filled)
        #expect(window.frame == fitted)
    }

    /// Apps leave full screen with either of these frames.
    @Test(arguments: [CGRect(x: 0, y: 0, width: 1512, height: 949), CGRect(x: 55, y: 0, width: 1457, height: 949)])
    func theFormerSizeSurvivesFullScreen(last: CGRect) {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.enterFullScreen()
        window.change(to: last)
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == normal)
    }

    /// Chrome's window in full screen does not include its toolbar.
    @Test func aWindowSeenTooEarlyInFullScreenStillFollowsTheDock() {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.change(to: CGRect(x: 0, y: 0, width: 1512, height: 894))
        window.enterFullScreen()
        window.change(to: fitted)
        window.reserved = 100
        window.check()
        #expect(window.frame == CGRect(x: 100, y: 0, width: 1412, height: 949))
        window.change(to: filled)
        #expect(window.frame == normal)
    }

    /// macOS can report the full screen a moment later than the frame.
    @Test func fullScreenIsNotAFormerSize() {
        var window = TestWindow(at: fullScreen)
        #expect(window.frame == fullScreen)
        window.change(to: filled)
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == defaultFrame)
    }

    @Test func theFormerSizeSurvivesAHiddenDock() {
        var window = TestWindow(at: normal)
        window.reserved = 0
        window.change(to: filled)
        #expect(window.frame == filled)
        window.reserved = 55
        window.check()
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == normal)
    }

    @Test func fittedWindowsFollowTheDock() {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.reserved = 100
        window.check()
        #expect(window.frame == CGRect(x: 100, y: 0, width: 1412, height: 949))
        window.position = .right
        window.check()
        #expect(window.frame == CGRect(x: 0, y: 0, width: 1412, height: 949))
        window.change(to: filled)
        #expect(window.frame == normal)
    }

    @Test func windowsStayWhereTheUserPutsThem() {
        let moved = normal.offsetBy(dx: 100, dy: 50)
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.change(to: moved)
        window.reserved = 100
        window.check()
        #expect(window.frame == moved)
        window.change(to: filled)
        window.change(to: filled)
        #expect(window.frame == moved)
    }

    @Test(arguments: [CGRect(x: 0, y: 0, width: 1512, height: 949), CGRect(x: 0, y: 0, width: 756, height: 949)])
    func aWindowDraggedUnderTheDockKeepsItsSize(tiled: CGRect) {
        var window = TestWindow(at: normal)
        window.change(to: tiled)
        let fitted = window.frame
        for distance in [-55, 300, -55] as [CGFloat] {
            window.change(to: fitted.offsetBy(dx: distance, dy: 0))
        }
        #expect(window.frame == fitted)
        // Lower down, a part of it is off the screen, and it stays there.
        let dragged = fitted.offsetBy(dx: -55, dy: -8)
        window.change(to: dragged)
        #expect(window.frame == dragged)
    }

    /// The dock there can be at the same edge or at the other one.
    @Test(arguments: [DockPosition.left, .right])
    func aFittedWindowMovedToAnotherDisplayIsStillFitted(position: DockPosition) {
        let room = CGRect(x: position == .left ? 1567 : 1512, y: 0, width: 1457, height: 949)
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.visibleFrame = filled.offsetBy(dx: 1512, dy: 0)
        window.position = position
        window.change(to: fitted.offsetBy(dx: 1512, dy: 0))
        #expect(window.frame == room)
        window.change(to: window.visibleFrame)
        #expect(window.frame.size == normal.size)
        #expect(room.contains(window.frame))
    }

    @Test func aWindowPutBackByItsAnimationIsMovedAgain() {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        window.change(to: filled, after: 0.4)
        #expect(window.frame == fitted)
        window.change(to: filled)
        window.change(to: filled, after: 0.4)
        #expect(window.frame == normal)
    }

    @Test func aWindowMovedBeforeItsAnimationEndsIsNotZoomedAgain() {
        var window = TestWindow(at: normal)
        window.change(to: filled.insetBy(dx: 4, dy: 3))
        window.change(to: filled, after: 0.4)
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == normal)
    }

    @Test(arguments: [0.4, 2]) func anAppThatInsistsIsLeftAlone(delay: Double) {
        var window = TestWindow(at: normal)
        window.change(to: filled)
        for _ in 0..<20 {
            window.change(to: filled, after: delay)
        }
        #expect(window.frame == filled)
        window.change(to: normal)
        window.change(to: filled)
        #expect(window.frame == fitted)
    }

    @Test(arguments: [false, true]) func aWindowFromAnotherDisplayIsRestoredOnThisOne(wasFilledThere: Bool) {
        var window = TestWindow(
            at: CGRect(x: -1500, y: 300, width: 900, height: 600),
            visibleFrame: CGRect(x: -1920, y: 0, width: 1920, height: 1050))
        if wasFilledThere {
            window.change(to: window.visibleFrame)
        }
        window.visibleFrame = filled
        window.change(to: filled)
        #expect(window.frame == fitted)
        window.change(to: filled)
        #expect(window.frame == CGRect(x: 334, y: 175, width: 900, height: 600))
    }
}

/// A window on a display with a dock, moved like `WindowFitter` does.
private struct TestWindow {
    private(set) var frame: CGRect
    var visibleFrame: CGRect
    var position = DockPosition.left
    var reserved: CGFloat = 55
    private var history = WindowHistory()
    private var date = Date.now

    init(at frame: CGRect, visibleFrame: CGRect = CGRect(x: 0, y: 0, width: 1512, height: 949)) {
        self.frame = frame
        self.visibleFrame = visibleFrame
        check()
    }

    mutating func change(to frame: CGRect, after delay: Double = 60) {
        date += delay
        self.frame = frame
        check()
    }

    mutating func enterFullScreen() {
        date += 60
        history.enterFullScreen()
    }

    mutating func check() {
        let next = history.nextFrame(from: frame, in: visibleFrame, now: date) {
            DockGeometry.frameClearOfDock(
                $0, visibleFrame: visibleFrame, position: position, reserved: reserved)
        }
        guard let next else { return }
        frame = next
        check()
    }
}
