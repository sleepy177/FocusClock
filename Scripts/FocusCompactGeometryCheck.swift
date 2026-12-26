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
