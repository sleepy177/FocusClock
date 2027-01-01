import Foundation
import CoreGraphics
import CoreText

/// Standalone source-only host regression. Compile actual layout arithmetic
/// rather than adding more generic/type inference to the large recovery main.
/// No UIKit/Metal, simulator or graphics rendering invoked. CoreText only
/// measures synthetic localized strings alongside pure geometry checks.
@main
struct FocusCompactGeometryCheck {
    static func main() {
        checkCompactGeometryAndCadence()
        checkRemainingNativeControls()
        checkMeasuredChartTypography()
        checkAdaptiveReservedViewport()
        checkPhysicalEdgeFrost()
        checkRecordedChromeGeometry()
        checkSingleGlassPhysics()
        checkMirroredComposerEdges()
        checkMoriHistoryControl()
        checkIdleWheelPublication()
    }

    // Keep each new Foundation regression a small independently typed
    // function. Do not repeatedly re-type-check the entire recovery main.
    private static func checkCompactGeometryAndCadence() {
        let dimensions = checkCompactDimensions()
        let rail = checkCompactRail()
        let rendering = checkRenderCadence()
        let compactSamples = dimensions + rail + rendering
        print("Host compact geometry and render cadence: \(compactSamples) actual Foundation bounds and policy cases; real 44pt rail, independent delete, one-editor compact threshold, 7-day calendar and static Reduce Motion; no graphics runtime invoked.")
    }

    private static func checkCompactDimensions() -> Int {
        let widths: [CGFloat] = [88, 104, 128, 144, 168, 200, 240, 320, 375, 430, 540, 768]
        let heights: [CGFloat] = [88, 126, 210, 328, 352]
        let minimum: CGFloat = 200
        let maximum: CGFloat = 316
        var samples = 0
        for width in widths {
            for height in heights {
                let diameter = FocusCompactGeometry.dialDiameter(width: width, height: height,
                    preferredMin: minimum, preferredMax: maximum)
                precondition(diameter >= 0)
                precondition(diameter <= width && diameter <= height && diameter <= maximum)
                if width >= minimum && height >= minimum {
                    let candidate: CGFloat = min(width * CGFloat(0.74), height - CGFloat(12))
                    let baseline: CGFloat = min(max(candidate, minimum), maximum)
                    precondition(diameter == baseline)
                }
                samples += 1
            }
            for accessible in [false, true] {
                let expectedColumns: Int = accessible || width < 240 ? 1 : 2
                let columns = FocusCompactGeometry.healthColumns(visibleWidth: width, accessibilityText: accessible)
                precondition(columns == expectedColumns)
                let calendarWidth = FocusCompactGeometry.calendarWidth(available: width, accessibilityText: accessible)
                let gap = FocusCompactGeometry.calendarGap(available: width, accessibilityText: accessible)
                let expectedCell: CGFloat = accessible ? 60 : 44
                let actualCell: CGFloat = (calendarWidth - CGFloat(6) * gap) / CGFloat(7)
                precondition(calendarWidth >= width && gap >= 0 && gap <= 3)
                precondition(actualCell >= expectedCell - CGFloat(0.0001))
                samples += 1
            }
        }
        precondition(FocusCompactGeometry.dialDiameter(width: CGFloat.nan, height: 240,
            preferredMin: minimum, preferredMax: maximum) == 0)
        precondition(FocusCompactGeometry.composerStacks(visibleWidth: 128, keyboardFocused: true))
        precondition(!FocusCompactGeometry.composerStacks(visibleWidth: 128, keyboardFocused: false))
        precondition(FocusCompactGeometry.composerStacks(visibleWidth: 181, keyboardFocused: true))
        precondition(!FocusCompactGeometry.composerStacks(visibleWidth: 182, keyboardFocused: true))
        return samples
    }

    private static func checkCompactRail() -> Int {
        let widths: [CGFloat] = [128, 144, 160, 162, 180, 200, 240, 288, 375, 640]
        let heights: [CGFloat] = [64, 92, 180]
        let hitLimit: CGFloat = CGFloat(44) - CGFloat(0.0001)
        var samples = 0
        for width in widths {
            for height in heights {
                for requested in 1...3 {
                    let count = NotificationTravel.resolvedCount(width: width, requested: requested)
                    let expectedCount: Int = requested == 3 && width < 162 ? 2 : requested
                    precondition(count == expectedCount)
                    let travel = NotificationTravel(width: width, height: height, count: count)
                    precondition(travel.buttonWidth >= hitLimit && travel.open < width)
                    for index in 0..<count {
                        let slot = travel.slot(index, at: travel.open)
                        precondition(slot.exposed && slot.symbol > 0.99 && slot.width >= hitLimit)
                        precondition(slot.trailing + slot.width <= width)
                    }
                    let confirm = travel.slot(0, at: travel.confirm)
                    precondition(abs(confirm.width - width) < CGFloat(0.0001))
                    samples += 1
                }
            }
        }
        return samples
    }

    private static func checkRenderCadence() -> Int {
        var samples = 0
        for active in [false, true] {
            for reduced in [false, true] {
                for fullScreen in [false, true] {
                    for focus in [false, true] {
                        for cadence in [false, true] {
                            let budget = MoriRenderCadence.resolve(active: active, reducedMotion: reduced,
                                fullScreen: fullScreen, focusActive: focus, reducedCadence: cadence)
                            let expectedFPS: Int = fullScreen && !reduced ? 60 : ((focus || cadence || reduced) ? 30 : 60)
                            precondition(budget.paused == (!active || reduced))
                            precondition(budget.eventDriven == (active && reduced))
                            precondition(budget.framesPerSecond == expectedFPS)
                            samples += 1
                        }
                    }
                }
            }
        }
        return samples
    }

    private static func checkRemainingNativeControls() {
        var samples = 0
        let widths: [CGFloat] = [44, 60, 86, 88, 96, 128, 160, 206, 248, 321, 381, 382, 620]
        for width in widths {
            for accessible in [false, true] {
                let compact = FocusCompactGeometry.compactControls(width: width,
                    accessibilityText: accessible, minimum: 220)
                precondition(compact == (accessible || width < CGFloat(220)))
                let columns = FocusCompactGeometry.photoColumns(available: width, accessibilityText: accessible)
                let maxColumns = accessible ? 3 : 4
                precondition(columns >= 1 && columns <= maxColumns)
                let cell = FocusCompactGeometry.photoCellWidth(available: width, columns: columns)
                precondition(cell >= 44)
                if columns > 1 { precondition(cell >= CGFloat(88) - CGFloat(0.0001)) }
                if width >= 382 && !accessible { precondition(columns == 4) }
                let labelSize: CGFloat = accessible ? 24 : 10
                let measured = Array(repeating: CGFloat(18), count: 12)
                let chart = FocusCompactGeometry.hourlyChartGeometry(available: width,
                    measuredWidths: measured, labelSize: labelSize, compact: compact)
                precondition(chart.width >= width)
                precondition(chart.columnWidth >= 20 - CGFloat(0.0001))
                if compact {
                    let expectedWidth: CGFloat = max(32, labelSize * CGFloat(3.3))
                    precondition(chart.columnWidth >= expectedWidth - CGFloat(0.0001))
                } else {
                    precondition(chart.width == max(width, CGFloat(299)))
                }
                precondition(abs(chart.centerX(for: 0) - chart.columnWidth * 0.5 - 2) < 0.0001)
                precondition(abs(chart.width - chart.centerX(for: 11) - chart.columnWidth * 0.5 - 2) < 0.0001)
                samples += 1
            }
        }
        precondition(FocusCompactGeometry.compactControls(width: CGFloat.nan,
            accessibilityText: false, minimum: 220))
        for number in 0...59 {
            precondition(FocusCompactGeometry.adjustedWheelValue(number, step: 1, range: 0...59) == min(59, number + 1))
            precondition(FocusCompactGeometry.adjustedWheelValue(number, step: -1, range: 0...59) == max(0, number - 1))
            samples += 2
        }
        precondition(FocusCompactGeometry.adjustedWheelValue(Int.max, step: 1, range: 0...12) == 12)
        precondition(FocusCompactGeometry.adjustedWheelValue(Int.min, step: -1, range: 0...12) == 0)
        var gate = FocusWheelInteractionGate()
        precondition(!gate.allowsGeometry && !gate.ownsAlignment(25))
        // Initial layout, tap, external clamped plan, accessible action and
        // text-size relayout all own a specific target, never stale offsets.
        for target in [25, 12, 1, 59, 0] {
            gate.align(to: target)
            precondition(!gate.allowsGeometry && gate.ownsAlignment(target))
            precondition(!gate.ownsAlignment(target + 1))
            gate.beginUserScroll()
            precondition(gate.allowsGeometry && !gate.ownsAlignment(target))
            samples += 1
        }
        // A queued initial alignment cannot overwrite the actual new user
        // drag or an explicit newer selection.
        gate.align(to: 20)
        gate.beginUserScroll()
        precondition(!gate.ownsAlignment(20))
        gate.align(to: 35)
        precondition(!gate.ownsAlignment(20) && gate.ownsAlignment(35))
        print("Host native control layout and adjustable wheels: \(samples) compact/AX photo, chart, menu and safe hour-minute adjustment cases; no graphics runtime invoked.")
    }



    /// Use genuine native font metrics from five synthetic localizations.
    /// They are not the user's records or proof of iPhone font rendering.
    /// The app obtains its exact current widths via LayoutSubview instead.
    private static func checkMeasuredChartTypography() {
        let examples: [(String, String)] = [
            ("22点", "12小时59分"), ("22h", "12h 59m"), ("22시", "12시간 59분"),
            ("22時", "12時間59分"), ("22ч", "12 ч 59 мин")
        ]
        var samples = 0
        for fontSize in [CGFloat(10), CGFloat(24)] {
            guard let font = CTFontCreateUIFontForLanguage(.system, fontSize, nil) else {
                preconditionFailure("Missing Mac system font")
            }
            func width(_ string: String) -> CGFloat {
                let key = NSAttributedString.Key(kCTFontAttributeName as String)
                let text = NSAttributedString(string: string, attributes: [key: font])
                let line = CTLineCreateWithAttributedString(text as CFAttributedString)
                return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            }
            for (hours, duration) in examples {
                let hourWidth = width(hours)
                let durationWidth = width(duration)
                precondition(hourWidth > 0 && durationWidth > hourWidth)
                var widths = Array(repeating: hourWidth, count: 12)
                widths[6] = max(hourWidth, durationWidth)
                let full = FocusCompactGeometry.hourlyChartGeometry(available: 0,
                    measuredWidths: widths, labelSize: fontSize, compact: fontSize > 10)
                // Former 320pt iPhone example: inner chart 248pt, 15.75pt
                // per cell, even before trying to read these actual strings.
                let narrow = FocusCompactGeometry.hourlyChartGeometry(available: 248,
                    measuredWidths: widths, labelSize: fontSize, compact: fontSize > 10)
                precondition(narrow.width > 248 && narrow == full)
                precondition(narrow.columnWidth >= durationWidth + 2 - 0.0001)
                let atBoundary = FocusCompactGeometry.hourlyChartGeometry(available: full.width,
                    measuredWidths: widths, labelSize: fontSize, compact: fontSize > 10)
                precondition(atBoundary == full)
                let wide = FocusCompactGeometry.hourlyChartGeometry(available: full.width + 120,
                    measuredWidths: widths, labelSize: fontSize, compact: fontSize > 10)
                precondition(wide.width == full.width + 120)
                precondition(wide.columnWidth > full.columnWidth)
                for index in 0..<12 {
                    precondition(wide.centerX(for: index) - wide.columnWidth * 0.5 >= 2 - 0.0001)
                    precondition(wide.centerX(for: index) + wide.columnWidth * 0.5 <= wide.width - 2 + 0.0001)
                    if index > 0 {
                        let gap = wide.centerX(for: index) - wide.centerX(for: index - 1) - wide.columnWidth
                        precondition(abs(gap - 5) < 0.0001)
                    }
                }
                print("Host chart font metrics \(Int(fontSize))pt \(hours): \(String(format: "%.2f", hourWidth))pt; \(duration): \(String(format: "%.2f", durationWidth))pt; full width \(String(format: "%.2f", full.width))pt.")
                samples += 4
            }
        }
        // Short labels in a sufficiently wide ordinary viewport must not be
        // forced into a horizontal scroll. Test exact widths and edge cases.
        let short = FocusCompactGeometry.hourlyChartGeometry(available: 318,
            measuredWidths: Array(repeating: 18, count: 12), labelSize: 10, compact: false)
        precondition(short.width == 318 && short.columnWidth > 20)
        let empty = FocusCompactGeometry.hourlyChartGeometry(available: 248,
            measuredWidths: [], labelSize: 10, compact: false)
        precondition(empty.width == 248 && empty.columnWidth == 0)
        let finite = FocusCompactGeometry.hourlyChartGeometry(available: .infinity,
            measuredWidths: [.nan, 21, -1], labelSize: .nan, compact: false)
        precondition(finite.width.isFinite && finite.columnWidth >= 23)
        samples += 3

        // History shares the task board's actual 250pt breakpoint, not
        // the hourly chart's content-driven width or the screen name.
        for viewport in [CGFloat(128), 249, 250, 251, 375, 640] {
            for accessibility in [false, true] {
                precondition(FocusCompactGeometry.compactControls(width: viewport,
                    accessibilityText: accessibility, minimum: 250) == (viewport < 250 || accessibility))
                samples += 1
            }
        }
        print("Host measured chart typography and history row adaptation: \(samples) actual Mac CoreText and Foundation geometry cases; full localized values, equal column gaps, standard-fit non-scroll branch, compact/AX shared history threshold.")
    }

    // Synthetic hardware regions are local view geometry, not guessed
    // device specifications, and no SDK simulator or UI is invoked.
    private static func checkAdaptiveReservedViewport() {
        var samples = 0
        func verify(_ size: CGSize, divisions: [CGRect], occlusions: [CGRect],
                    edge: FocusVerticalDockEdge?) -> FocusReservedViewport {
            let layout = FocusReservedViewport.resolve(size: size, divisions: divisions, occlusions: occlusions, dockEdge: edge)
            let pane = layout.pane
            precondition(pane.width >= 0 && pane.height >= 0)
            precondition(pane.minX >= 0 && pane.minY >= 0 && pane.maxX <= size.width && pane.maxY <= size.height)
            for region in divisions + occlusions where region.width > 0 && region.height > 0 {
                let hit = pane.intersection(region)
                precondition(hit.isNull || hit.width == 0 || hit.height == 0, "interactive pane overlaps active reserved region")
            }
            if pane.width > 0 && pane.height > 0 {
                precondition(abs(layout.leading + pane.width + layout.trailing - size.width) < 0.0001)
                precondition(abs(layout.top + pane.height + layout.bottom - size.height) < 0.0001)
            }
            samples += 1
            return layout
        }

        let sizes: [CGSize] = [CGSize(width: 320, height: 620), CGSize(width: 430, height: 840),
            CGSize(width: 844, height: 390), CGSize(width: 800, height: 610),
            CGSize(width: 300, height: 400), CGSize(width: 900, height: 1000)]
        let edges: [FocusVerticalDockEdge?] = [nil, .leading, .trailing]
        for size in sizes {
            let vertical = CGRect(x: size.width / 2 - 5, y: 0, width: 10, height: size.height)
            let horizontal = CGRect(x: 0, y: size.height / 2 - 4, width: size.width, height: 8)
            let camera = CGRect(x: size.width - 70, y: -15, width: 80, height: 64)
            for edge in edges {
                let flat = verify(size, divisions: [], occlusions: [], edge: edge)
                precondition(flat.pane == CGRect(origin: .zero, size: size) && !flat.isConstrained)
                let book = verify(size, divisions: [vertical], occlusions: [], edge: edge)
                precondition(book.pane.width == (size.width - 10) / 2 && book.pane.height == size.height)
                if let edge, size.width >= 600 {
                    precondition(edge == .leading ? book.pane.minX == 0 : book.pane.maxX == size.width)
                }
                let laptop = verify(size, divisions: [horizontal], occlusions: [], edge: edge)
                precondition(laptop.pane.height == (size.height - 8) / 2 && laptop.pane.width == size.width)
                _ = verify(size, divisions: [vertical], occlusions: [camera], edge: edge)
                let cameraOnly = verify(size, divisions: [], occlusions: [camera], edge: edge)
                precondition(cameraOnly.isConstrained && cameraOnly.pane.width > 0 && cameraOnly.pane.height > 0)
                let fullyCovered = verify(size, divisions: [], occlusions: [CGRect(origin: .zero, size: size)], edge: edge)
                precondition(fullyCovered.pane == .zero)
            }
        }
        let size = CGSize(width: 800, height: 600)
        let returnToFlat = verify(size, divisions: [], occlusions: [], edge: .trailing)
        precondition(returnToFlat.pane.width == 800 && returnToFlat.pane.height == 600)
        let dock = FocusDockPlacementPolicy.sideWidth(available: 204, edge: .trailing)
        precondition(dock == 60 && 204 - dock == 144)
        precondition(FocusDockPlacementPolicy.sideWidth(available: 203, edge: .leading) == 0)
        precondition(FocusDockPlacementPolicy.sideWidth(available: 800, edge: nil) == 0)
        precondition(FocusDockPlacementPolicy.usesCompactMenu(available: 175))
        precondition(!FocusDockPlacementPolicy.usesCompactMenu(available: 176))
        precondition(FocusDockPlacementPolicy.nativeWidth(available: 390, maximum: 400, margin: 20) == 350)
        precondition(FocusDockPlacementPolicy.nativeWidth(available: 1024, maximum: 460, margin: 28) == 460)
        precondition(FocusDockPlacementPolicy.nativeWidth(available: 190, maximum: 400, margin: 20) == 176)
        precondition(FocusDockPlacementPolicy.nativeWidth(available: 176, maximum: 400, margin: 20) == 176)
        precondition(FocusDockPlacementPolicy.nativeWidth(available: .infinity, maximum: 400, margin: 20) == 0)
        samples += 5
        print("Host reserved viewport and vertical Dock: \(samples) actual Foundation local geometry cases, fold orientations/camera/full reopen/44pt rail; no simulator or hardware pose claim.")
    }

    private static func checkPhysicalEdgeFrost() {
        var samples = 0
        let base = FocusPhysicalEdgeFrost.resolve(topSafe: 59, bottomSafe: 34,
            keyboardFocused: false, bottomControl: true)
        precondition(base.top == 59 && base.bottom == 34 && base.side == 0)
        let noInsets = FocusPhysicalEdgeFrost.resolve(topSafe: 0, bottomSafe: 0,
            keyboardFocused: false, bottomControl: true)
        precondition(noInsets.top == 0 && noInsets.bottom == 0)
        let composer = FocusPhysicalEdgeFrost.resolve(topSafe: 59, bottomSafe: 34,
            keyboardFocused: false, bottomControl: true, outsideGap: 8)
        precondition(composer.top == 59 && composer.bottom == 42)
        let keyboard = FocusPhysicalEdgeFrost.resolve(topSafe: 59, bottomSafe: 335,
            keyboardFocused: true, bottomControl: true, outsideGap: 8)
        precondition(keyboard.bottom == 8, "keep only the real outside gap above the keyboard")
        let parked = FocusPhysicalEdgeFrost.resolve(topSafe: 59, bottomSafe: 34,
            keyboardFocused: false, bottomControl: false)
        precondition(parked.bottom == 0)
        for edge in [FocusVerticalDockEdge.leading, .trailing] {
            let side = FocusPhysicalEdgeFrost.resolve(topSafe: 0, bottomSafe: 34,
                leadingSafe: 66, trailingSafe: 24, verticalDock: edge,
                keyboardFocused: false, bottomControl: true)
            precondition(side.bottom == 0 && side.side == (edge == .leading ? 66 : 24))
            samples += 1
        }
        // Old coverage began below the title. Exterior-only coverage starts
        // only after the full measured foreground has passed the outside edge.
        func coverage(_ offset: CGFloat) -> FocusScrollEdgeCoverage {
            FocusScrollEdgeCoverage.resolve(offset: offset, contentHeight: 800, viewportHeight: 600,
                topInset: 100, bottomInset: 90, topClearance: 55, bottomClearance: 58)
        }
        precondition(!coverage(-100).showsTopMaterial && !coverage(-46).showsTopMaterial)
        precondition(coverage(-45).top == 0 && coverage(-33).top > 0 && coverage(-33).top < 1)
        precondition(coverage(-21).top == 1)
        precondition(!coverage(290).showsBottomMaterial && !coverage(232).showsBottomMaterial)
        precondition(coverage(220).bottom > 0 && coverage(220).bottom < 1)
        precondition(coverage(208).bottom == 1)
        precondition(!coverage(-46).showsTopMaterial, "reverse scroll retracts the outside frost")
        samples += 12
        print("Host physical exterior frost: \(samples) actual Foundation safe-area/keyboard/parked/side/reversible-scroll cases; material is not a rendered screenshot.")
    }


    /// Synthetic geometry only (no user data or captured frames in CI).
    /// These cover the shape and viewport contract behind the real device
    /// feedback while GPU pixels and gestures remain physical acceptance.
    private static func checkRecordedChromeGeometry() {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ detail: String) {
            precondition(condition(), detail)
            checks += 1
        }
        let windows = [CGRect(x: 0, y: 0, width: 393, height: 852),
                       CGRect(x: 10, y: 5, width: 852, height: 393),
                       CGRect(x: 100, y: 20, width: 1024, height: 800)]
        for window in windows {
            let locals = [window, CGRect(x: window.minX, y: window.minY + 59, width: window.width, height: max(1, window.height - 93)),
                          CGRect(x: window.minX, y: window.minY + 60, width: window.width, height: max(1, window.height - 335)),
                          CGRect(x: window.midX + 5, y: window.minY, width: max(1, window.width / 2 - 5), height: window.height),
                          CGRect(x: window.minX, y: window.maxY - 34, width: window.width, height: 34)]
            for local in locals {
                let sample = FocusWallpaperGeometry.resolve(window: window, local: local)
                check(sample.size == window.size, "all views use the same window-sized photo")
                check(sample.offsetBy(dx: local.minX, dy: local.minY) == window, "same absolute crop across safe region, keyboard, sheet or folded pane")
                let crop = FocusWallpaperGeometry.blurCrop(window: window, local: local, radius: 18)
                check(window.contains(crop) && crop.contains(local.intersection(window)), "overscan covers real local strip only within physical image")
                if local.height == 34 {
                    check(crop.height <= 34 + 18 * 6 + 4 && crop.height < window.height,
                          "physical bottom blur cannot allocate a full-window texture")
                }
            }
        }
        check(FocusWallpaperGeometry.resolve(window: .zero, local: windows[0]).origin == .zero, "initial unmeasured fallback")
        for width in [CGFloat(180), 320, 430, 850] {
            for height in [CGFloat(160), 260, 390, 500, 760] {
                for keyboard in [false, true] {
                    let size = CGSize(width: width, height: height)
                    let orb = FocusMoriViewportGeometry.heroHeight(viewport: size, keyboardFocused: keyboard)
                    check(orb >= 44 && orb <= 126, "responsive orb keeps existing maximum and minimum")
                    let header = orb + 10
                    let bottom: CGFloat = keyboard ? 78 : 138
                    let g = FocusMoriViewportGeometry.resolve(viewport: size, headerHeight: header, bottomHeight: bottom, keyboardFocused: keyboard)
                    check(g.top >= 0 && g.bottom >= 0 && g.contentHeight >= 0, "no negative viewport")
                    check(abs(g.top + g.contentHeight + g.bottom - height) < 0.01, "body cannot overlap measured visible chrome")
                    if height > header + bottom {
                        check(g.top == header && g.bottom == bottom, "normal and keyboard chrome measured exactly")
                    }
                    let parked = FocusMoriViewportGeometry.resolve(viewport: size, headerHeight: header, bottomHeight: 0, keyboardFocused: false)
                    check(parked.bottom == 0 && parked.contentHeight >= g.contentHeight, "parked does not reserve invisible input")
                    let returned = FocusMoriViewportGeometry.resolve(viewport: size, headerHeight: header, bottomHeight: bottom, keyboardFocused: keyboard)
                    check(returned == g, "reversible resize or dock return uses actual composer")
                }
            }
        }
        let tile = CGRect(x: 0, y: 0, width: 224, height: 180)
        check(FocusMoriPortalSampling.tileOverscan > FocusMoriPortalSampling.sampleBudget, "transparent raster pad exceeds actual shader taps")
        for x in [CGFloat(-1), 0, 0.5, 20, 223.5, 224, 225] {
            for y in [CGFloat(-1), 0, 0.5, 35, 179.5, 180, 181] {
                let p = CGPoint(x: x, y: y)
                let expected = x >= 0.5 && x <= 223.5 && y >= 0.5 && y <= 179.5
                check(FocusMoriPortalSampling.isInside(p, bounds: tile) == expected, "finite fractional tap is transparent outside the actual raster")
            }
        }
        check(!FocusMoriPortalSampling.isInside(CGPoint(x: CGFloat.nan, y: 0), bounds: tile), "invalid sample excluded")
        print("Host recorded chrome geometry: \(checks) actual Foundation same-window crop, keyboard/parked/return viewport, bounded orb and transparent shader tap contracts; no device rendering.")
    }

    private static func checkSingleGlassPhysics() {
        var cases = 0
        func check(_ condition: @autoclosure () -> Bool, _ detail: String) {
            precondition(condition(), detail)
            cases += 1
        }
        for size in [CGSize(width: 320, height: 620), CGSize(width: 430, height: 780), CGSize(width: 800, height: 420)] {
            let rest = MoriSingleGlassGeometry.rest(viewport: size, width: min(size.width - 40, 520), rowHeight: 60)
            let limit = size.width / 2 - 22
            let threshold = max(62, size.width * 0.20)
            for sign in [CGFloat(-1), 1] {
                let leading = sign < 0
                let hitX = MoriComposerParkedEdge.hitCenterX(viewportWidth: size.width, leading: leading)
                let visualX = MoriComposerParkedEdge.visualCenterX(hitCenterX: hitX, leading: leading)
                let edge = CGRect(x: visualX - MoriComposerParkedEdge.visualWidth / 2,
                    y: size.height * 0.45, width: MoriComposerParkedEdge.visualWidth, height: 48)
                for unit in stride(from: CGFloat(0), through: 1, by: 0.05) {
                    let dx = sign * unit * limit
                    let pose = MoriComposerDragPose.resolve(translation: CGSize(width: dx, height: -100 * unit),
                        clamped: CGSize(width: dx, height: -100 * unit), viewportWidth: size.width,
                        contentWidth: rest.width, travelLimit: limit)
                    let rect = MoriSingleGlassGeometry.held(start: rest, pose: pose, destination: abs(dx) >= threshold ? edge : nil,
                        translationWidth: dx, threshold: threshold, travelLimit: limit, viewport: size)
                    check(CGRect(origin: .zero, size: size).contains(rect), "one actual held surface stays in viewport")
                    if unit == 0 { check(rect == rest, "touch begins at real resting input") }
                    if unit >= 0.999 { check(abs(rect.midX - edge.midX) < 0.001 && abs(rect.width - 12) < 0.001 && abs(rect.height - 48) < 0.001, "one held shape reaches visible vertical target") }
                }
                let motion = MoriSingleGlassFlight(from: rest, to: edge, start: 10, initialVelocity: CGSize(width: 180 * sign, height: -30), viewport: size)
                check(motion.sample(at: 10) == rest, "no positional jump on release")
                check(motion.sample(at: 10 + MoriSingleGlassFlight.duration) == edge, "exact terminal capsule")
                let early = motion.sample(at: 10.002)
                check((early.midX - rest.midX) * sign > 0, "real release velocity determines initial travel")
                let middle = motion.sample(at: 10.16)
                let linearX = rest.midX + (edge.midX - rest.midX) * (0.16 / MoriSingleGlassFlight.duration)
                check(abs(middle.midX - linearX) > 3, "actual time curve is not a linear tween")
                let reversed = MoriSingleGlassFlight(from: middle, to: rest, start: 10.16, initialVelocity: .zero, viewport: size)
                check(reversed.sample(at: 10.16) == middle, "interruption's exact presentation frame")
                check(reversed.sample(at: 10.16 + MoriSingleGlassFlight.duration) == rest, "reverse lands at original input")
                for n in 0...40 {
                    check(CGRect(origin: .zero, size: size).contains(motion.sample(at: 10 + Double(n) * 0.016)), "at most one bounded physical frame")
                }
            }
        }
        var velocity = MoriDragVelocity()
        velocity.reset(at: 1)
        velocity.observe(CGSize(width: 10, height: -5), at: 1.02)
        velocity.observe(CGSize(width: 22, height: -9), at: 1.04)
        let release = velocity.release(at: 1.05)
        check(release.width > 0 && release.height < 0, "gesture uses actual timestamped release velocity")
        velocity.observe(CGSize(width: 22, height: -9), at: 1.06)
        check(velocity.release(at: 1.06) == release, "duplicate end location does not erase release velocity")
        check(velocity.release(at: 1.3) == .zero, "stale stopped finger has zero velocity")
        print("Host single physical composer glass: \(cases) actual geometry/gesture velocity/critical spring/reversal cases, no GPU or simulator rendering.")
    }

    private static func checkMirroredComposerEdges() {
        let localWidths: [CGFloat] = [168, 200, 320, 375, 393, 430, 540, 768, 1024]
        let halfHit = MoriComposerParkedEdge.hitWidth / 2
        let halfGlass = MoriComposerParkedEdge.visualWidth / 2
        for width in localWidths {
            let leftHit = MoriComposerParkedEdge.hitCenterX(viewportWidth: width, leading: true)
            let rightHit = MoriComposerParkedEdge.hitCenterX(viewportWidth: width, leading: false)
            let leftGlass = MoriComposerParkedEdge.visualCenterX(hitCenterX: leftHit, leading: true)
            let rightGlass = MoriComposerParkedEdge.visualCenterX(hitCenterX: rightHit, leading: false)
            precondition(leftHit - halfHit == 2 && width - rightHit - halfHit == 2)
            precondition(leftGlass - halfGlass == 2 && width - rightGlass - halfGlass == 2)
            precondition(leftGlass + halfGlass <= leftHit + halfHit)
            precondition(leftGlass - halfGlass >= leftHit - halfHit)
            precondition(rightGlass - halfGlass >= rightHit - halfHit)
            precondition(rightGlass + halfGlass <= rightHit + halfHit)
            // The two full hit rectangles and the visual centers are exact mirrors.
            precondition(leftHit + rightHit == width && leftGlass + rightGlass == width)
        }
        print("Host mirrored Mori composer edges: \(localWidths.count) pane widths, equal 2pt glass insets and 44pt hit targets.")
    }

    private static func checkMoriHistoryControl() {
        precondition(!FocusMoriHistoryControl.isVisible(hasHistory: false, showingConversation: false))
        precondition(FocusMoriHistoryControl.isVisible(hasHistory: true, showingConversation: false))
        precondition(FocusMoriHistoryControl.isVisible(hasHistory: false, showingConversation: true))
        precondition(FocusMoriHistoryControl.isVisible(hasHistory: true, showingConversation: true))
        print("Host minimal Mori history chrome: four actual local state combinations, no duplicate empty-destination control.")
    }

    private static func checkIdleWheelPublication() {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ detail: String) {
            precondition(condition(), detail)
            checks += 1
        }
        var gate = FocusIdleWheelPublicationGate()
        check(gate.pending == nil, "no pending ordinary edit at launch")
        let one = gate.stage(minutes: 10)
        check(one.minutes == 10 && gate.stage(minutes: 10) == one, "identical pending minute coalesced")
        check(gate.disposition(for: one, currentMinutes: 10, dragging: true, foreground: true, explicitBoundary: false) == .wait, "moving wheel never publishes")
        check(gate.disposition(for: one, currentMinutes: 10, dragging: false, foreground: false, explicitBoundary: false) == .wait, "inactive delayed work does not publish")
        check(gate.disposition(for: one, currentMinutes: 10, dragging: false, foreground: true, explicitBoundary: false) == .publish, "real settled current plan")
        check(gate.disposition(for: one, currentMinutes: 10, dragging: true, foreground: false, explicitBoundary: true) == .publish, "explicit exit/background can settle its last actual choice")
        let two = gate.stage(minutes: 18)
        check(two != one && gate.pending == two, "newer minute replaces queued choice")
        check(gate.disposition(for: one, currentMinutes: 18, dragging: false, foreground: true, explicitBoundary: true) == .superseded, "stale callback never publishes")
        gate.discard(one)
        check(gate.pending == two, "stale callback cannot discard newer choice")
        check(!gate.confirm(one, committedSeconds: 600, verified: true) && gate.pending == two, "stale success can't clear new ticket")
        check(gate.disposition(for: two, currentMinutes: nil, dragging: false, foreground: true, explicitBoundary: true) == .superseded, "nonordinary or active Widget owner supersedes idle ticket")
        check(gate.disposition(for: two, currentMinutes: 19, dragging: false, foreground: true, explicitBoundary: true) == .superseded, "more recent actual plan wins")
        check(!gate.confirm(two, committedSeconds: 1080, verified: false) && gate.pending == two, "failed shared write retains exact latest plan")
        check(!gate.confirm(two, committedSeconds: 1079, verified: true) && gate.pending == two, "wrong committed seconds cannot acknowledge")
        check(!gate.confirm(two, committedSeconds: nil, verified: true) && gate.pending == two, "different committed clock cannot acknowledge")
        check(gate.confirm(two, committedSeconds: 1080, verified: true), "only exact verified idle plan acknowledges")
        check(gate.pending == nil, "successful publish clears queued work")
        let later = gate.stage(minutes: 18)
        check(later != two, "same value in a later generation isn't a stale callback")
        gate.cancel()
        check(gate.pending == nil && gate.disposition(for: later, currentMinutes: 18, dragging: false, foreground: true, explicitBoundary: true) == .superseded, "actual Start or explicit switch cancels idle work")
        let boundedLow = gate.stage(minutes: Int.min)
        check(boundedLow.minutes == 1, "bounds protect invalid minute")
        let boundedHigh = gate.stage(minutes: Int.max)
        check(boundedHigh.minutes == 720, "upper bound")
        gate.discard(boundedHigh)
        check(gate.pending == nil, "current superseded choice can be removed")
        for hours in [false, true] {
            for minutes in [false, true] {
                check(FocusIdleWheelPublicationGate.anyWheelDragging(hours: hours, minutes: minutes) == (hours || minutes), "both wheels jointly own settling")
            }
        }
        print("Host idle wheel publication: \(checks) real pure coalescing, exact commit acknowledgment, stale generation, explicit boundary, both-wheel activity and failure cases. No actual WidgetKit or notification calls.")
    }
}
