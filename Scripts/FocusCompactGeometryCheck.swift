import Foundation
import CoreGraphics

/// Standalone source-only host regression. Compile actual layout arithmetic
/// rather than adding more generic/type inference to the large recovery main.
/// No UIKit/Metal or graphics runtime invoked.
@main
struct FocusCompactGeometryCheck {
    static func main() { checkCompactGeometryAndCadence() }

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

}
