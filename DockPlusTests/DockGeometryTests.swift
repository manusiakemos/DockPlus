import CoreGraphics
import Testing

struct DockGeometryTests {
    private let left = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
    private let main = CGRect(x: 0, y: 0, width: 1512, height: 982)

    /// The size of the native Dock with four items and a separator, measured on macOS 26.
    @Test(arguments: [(24, 38, 128), (35, 49, 171), (47, 61, 225), (48, 68, 248), (64, 84, 319), (96, 116, 461)] as [(CGFloat, CGFloat, CGFloat)])
    func matchesTheNativeDock(iconSize: CGFloat, thickness: CGFloat, length: CGFloat) {
        #expect(DockGeometry.thickness(iconSize: iconSize) == thickness)
        let own = DockGeometry.dockLength(iconSize: iconSize, itemCount: 4, hasSeparator: true)
        #expect(abs(own - length) <= 1)
    }

    @Test func keepsPreferredIconSizeWhenItFits() {
        #expect(DockGeometry.fittedIconSize(preferred: 48, itemCount: 5, hasSeparator: true, availableLength: 1000) == 48)
        #expect(DockGeometry.fittedIconSize(preferred: 48, itemCount: 0, hasSeparator: false, availableLength: 1000) == 48)
    }

    @Test func shrinksIconsUntilTheDockFits() {
        let size = DockGeometry.fittedIconSize(preferred: 64, itemCount: 25, hasSeparator: true, availableLength: 1000)
        #expect(size < 64)
        #expect(DockGeometry.dockLength(iconSize: size, itemCount: 25, hasSeparator: true) <= 1000)
        #expect(DockGeometry.dockLength(iconSize: size + 1, itemCount: 25, hasSeparator: true) > 1000)
    }

    @Test func iconsNeverShrinkBelowTheMinimum() {
        let size = DockGeometry.fittedIconSize(preferred: 48, itemCount: 500, hasSeparator: false, availableLength: 1000)
        #expect(size == 16)
    }

    @Test func panelIsCentredOnItsOwnScreen() {
        let vertical = DockGeometry.panelFrame(
            contentSize: CGSize(width: 70, height: 400), visibleFrame: left, position: .left)
        #expect(vertical == CGRect(x: -1915, y: 340, width: 70, height: 400))

        let bottom = DockGeometry.panelFrame(
            contentSize: CGSize(width: 400, height: 70), visibleFrame: main, position: .bottom)
        #expect(bottom == CGRect(x: 556, y: 5, width: 400, height: 70))

        let right = DockGeometry.panelFrame(
            contentSize: CGSize(width: 70, height: 400), visibleFrame: left, position: .right)
        #expect(right == CGRect(x: -75, y: 340, width: 70, height: 400))
    }

    @Test(arguments: [
        (.left, CGRect(x: 55, y: 0, width: 1457, height: 949)),
        (.right, CGRect(x: 0, y: 0, width: 1457, height: 949)),
        (.bottom, CGRect(x: 0, y: 55, width: 1512, height: 894)),
    ] as [(DockPosition, CGRect)])
    func maximizedWindowsLeaveRoomForTheDock(position: DockPosition, expected: CGRect) {
        #expect(clearOfDock(visible, position) == expected)
    }

    @Test func tiledWindowsLeaveRoomForTheDock() {
        let leftHalf = CGRect(x: 8, y: 8, width: 744, height: 933)
        #expect(clearOfDock(leftHalf, .left) == CGRect(x: 63, y: 8, width: 689, height: 933))
        #expect(clearOfDock(leftHalf, .right) == nil)
        let rightHalfOnMacOS15 = CGRect(x: 764, y: 8, width: 739, height: 933)
        #expect(clearOfDock(rightHalfOnMacOS15, .right) == CGRect(x: 764, y: 8, width: 684, height: 933))
        let topRightQuarter = CGRect(x: 756, y: 475, width: 756, height: 474)
        #expect(clearOfDock(topRightQuarter, .right) == CGRect(x: 756, y: 475, width: 701, height: 474))
        #expect(clearOfDock(topRightQuarter, .bottom) == nil)
    }

    /// They are a whole number of characters wide and high.
    @Test func terminalWindowsLeaveRoomForTheDock() {
        let maximized = CGRect(x: 0, y: 16, width: 1505, height: 933)
        #expect(clearOfDock(maximized, .left) == CGRect(x: 55, y: 16, width: 1450, height: 933))
        #expect(clearOfDock(maximized, .bottom) == CGRect(x: 0, y: 71, width: 1505, height: 878))
        #expect(clearOfDock(maximized, .right) == CGRect(x: 0, y: 16, width: 1450, height: 933))
        let filled = CGRect(x: -3, y: 6, width: 1518, height: 936)
        #expect(clearOfDock(filled, .left) == CGRect(x: 55, y: 6, width: 1457, height: 936))
        #expect(clearOfDock(filled, .right) == CGRect(x: 0, y: 6, width: 1457, height: 936))
        let leftHalf = CGRect(x: 8, y: 24, width: 737, height: 917)
        #expect(clearOfDock(leftHalf, .left) == CGRect(x: 63, y: 24, width: 682, height: 917))
    }

    @Test func otherWindowsStayWhereTheyAre() {
        // Already clear of the dock, placed by hand at the edge and in a corner, narrow, and over the menu bar.
        #expect(clearOfDock(CGRect(x: 55, y: 0, width: 1457, height: 949), .left) == nil)
        #expect(clearOfDock(CGRect(x: 0, y: 200, width: 750, height: 480), .left) == nil)
        #expect(clearOfDock(CGRect(x: 0, y: 349, width: 900, height: 600), .left) == nil)
        #expect(clearOfDock(CGRect(x: 0, y: 0, width: 300, height: 949), .left) == nil)
        #expect(clearOfDock(main, .left) == nil)
    }

    private let visible = CGRect(x: 0, y: 0, width: 1512, height: 949)

    private func clearOfDock(_ window: CGRect, _ position: DockPosition) -> CGRect? {
        DockGeometry.frameClearOfDock(window, visibleFrame: visible, position: position, reserved: 55)
    }

    /// A display above the main one that is taller than it.
    @Test func flippingKeepsTheSizeOfAWindow() {
        let onWindowServer = CGRect(x: -408, y: -1050, width: 1920, height: 1050)
        let inAppKit = CGRect(x: -408, y: 982, width: 1920, height: 1050)
        #expect(DockGeometry.flipped(onWindowServer, mainScreenHeight: 982) == inAppKit)
        #expect(DockGeometry.flipped(inAppKit, mainScreenHeight: 982) == onWindowServer)
    }

    @Test func windowBelongsToTheScreenThatShowsMostOfIt() {
        func screenIndex(x: CGFloat, y: CGFloat = 100, width: CGFloat = 800, height: CGFloat = 600) -> Int? {
            DockGeometry.screenIndex(
                of: CGRect(x: x, y: y, width: width, height: height), in: [main, left])
        }
        #expect(screenIndex(x: 100) == 0)
        #expect(screenIndex(x: -900) == 1)
        // Dragged across the shared edge.
        #expect(screenIndex(x: -300) == 0)
        #expect(screenIndex(x: -500) == 1)
        // Next to all screens, and helper windows of an app.
        #expect(screenIndex(x: 5000) == nil)
        #expect(screenIndex(x: 100, width: 1, height: 1) == nil)
        #expect(screenIndex(x: 0, y: 949, width: 1512, height: 33) == nil)
    }

    @Test(arguments: DockPosition.allCases) func hiddenPanelStaysOnItsOwnScreen(position: DockPosition) {
        let frame = DockGeometry.panelFrame(
            contentSize: CGSize(width: 400, height: 400), visibleFrame: main, position: position)
        #expect(main.contains(DockGeometry.hiddenFrame(for: frame, position: position)))
    }

    @Test func rightEdgeBelongsToItsOwnScreen() {
        func atRightEdge(_ x: CGFloat) -> Bool {
            DockGeometry.isAtEdge(
                CGPoint(x: x, y: 500), screenFrame: left, allScreenFrames: [left, main], position: .right)
        }
        #expect(atRightEdge(-1))
        #expect(atRightEdge(-8))
        #expect(!atRightEdge(-9))
        #expect(!atRightEdge(0))
    }

    @Test func pointerOnTheScreenToTheLeftIsNotAtTheEdge() {
        let screens = [left, main]
        func atMainEdge(_ x: CGFloat, _ y: CGFloat) -> Bool {
            DockGeometry.isAtEdge(
                CGPoint(x: x, y: y), screenFrame: main, allScreenFrames: screens, position: .left)
        }
        #expect(!atMainEdge(-900, 500))
        #expect(!atMainEdge(-1, 500))
        #expect(atMainEdge(0, 500))
        #expect(atMainEdge(8, 500))
        #expect(!atMainEdge(9, 500))
        #expect(!atMainEdge(0, 1050))
    }

    @Test func pointerOverTheNativeDockKeepsThePanelOpen() {
        // A 70 pt native Dock pushes the panel up, leaving the pointer below it.
        let visible = CGRect(x: 0, y: 70, width: 1512, height: 880)
        let panel = DockGeometry.panelFrame(
            contentSize: CGSize(width: 400, height: 70), visibleFrame: visible, position: .bottom)
        func isNear(_ x: CGFloat, _ y: CGFloat) -> Bool {
            DockGeometry.isNear(
                CGPoint(x: x, y: y), panelFrame: panel, screenFrame: main, position: .bottom)
        }
        #expect(isNear(756, 1))
        #expect(isNear(756, 100))
        #expect(!isNear(756, 200))
        #expect(!isNear(100, 100))
    }

    @Test func outerEdgeUsesTheNarrowBand() {
        func atLeftEdge(_ x: CGFloat) -> Bool {
            DockGeometry.isAtEdge(
                CGPoint(x: x, y: 500), screenFrame: left, allScreenFrames: [left, main], position: .left)
        }
        #expect(atLeftEdge(-1920))
        #expect(atLeftEdge(-1918))
        #expect(!atLeftEdge(-1917))
    }
}
