import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Stop grid", .tags(.technicalDiving, .buhlmann))
struct StopGridTests {
    @Test(arguments: [
        // Starts on, between, and shallower than the stops, with a last stop on and off the interval.
        (interval: 3.0, lastStop: 3.0, depth: 2.0, atOrBelow: 3.0, atOrAbove: 0.0, next: 0.0),
        (interval: 3, lastStop: 3, depth: 3, atOrBelow: 3, atOrAbove: 3, next: 0),
        (interval: 3, lastStop: 3, depth: 7, atOrBelow: 9, atOrAbove: 6, next: 6),
        (interval: 3, lastStop: 3, depth: 15, atOrBelow: 15, atOrAbove: 15, next: 12),
        (interval: 3, lastStop: 3, depth: 22, atOrBelow: 24, atOrAbove: 21, next: 21),
        (interval: 3, lastStop: 6, depth: 2, atOrBelow: 6, atOrAbove: 0, next: 0),
        (interval: 3, lastStop: 6, depth: 3, atOrBelow: 6, atOrAbove: 0, next: 0),
        (interval: 3, lastStop: 6, depth: 7, atOrBelow: 9, atOrAbove: 6, next: 6),
        (interval: 3, lastStop: 6, depth: 15, atOrBelow: 15, atOrAbove: 15, next: 12),
        (interval: 3, lastStop: 6, depth: 22, atOrBelow: 24, atOrAbove: 21, next: 21),
        (interval: 10, lastStop: 15, depth: 2, atOrBelow: 15, atOrAbove: 0, next: 0),
        (interval: 10, lastStop: 15, depth: 3, atOrBelow: 15, atOrAbove: 0, next: 0),
        (interval: 10, lastStop: 15, depth: 7, atOrBelow: 15, atOrAbove: 0, next: 0),
        (interval: 10, lastStop: 15, depth: 15, atOrBelow: 15, atOrAbove: 15, next: 0),
        (interval: 10, lastStop: 15, depth: 22, atOrBelow: 25, atOrAbove: 15, next: 15),
        (interval: 3, lastStop: 3, depth: 0, atOrBelow: 0, atOrAbove: 0, next: 0)
    ])
    func findsNeighboringStops(
        interval: Double,
        lastStop: Double,
        depth: Double,
        atOrBelow: Double,
        atOrAbove: Double,
        next: Double) async throws {
            try await given {
                try Self.grid(interval: interval, lastStop: lastStop)
            } when: { grid in
                [grid.stop(atOrBelow: depth), grid.stop(atOrAbove: depth), grid.nextStop(from: depth)]
            } then: { _, stops in
                #expect(stops == [atOrBelow, atOrAbove, next])
            }
        }

    @Test(arguments: [
        // Intervals a `Double` cannot store exactly, and one far finer than the depths.
        (interval: 0.1, lastStop: 0.1),
        (interval: 0.1, lastStop: 3.0),
        (interval: 0.3, lastStop: 4.5),
        (interval: 1.0 / 3, lastStop: 0.7),
        (interval: 3.048, lastStop: 3.048),
        (interval: 1e-9, lastStop: 3.0)
    ])
    func exactStopIsItsOwnStop(interval: Double, lastStop: Double) async throws {
        try await given {
            try Self.grid(interval: interval, lastStop: lastStop)
        } when: { grid in
            (0...2000).filter { index in
                let stop = lastStop + Double(index) * interval
                let next = index == 0 ? 0 : lastStop + Double(index - 1) * interval
                return grid.stop(atOrBelow: stop) != stop || grid.stop(atOrAbove: stop) != stop || grid.nextStop(from: stop) != next
            }
        } then: { _, mismatches in
            #expect(mismatches == [])
        }
    }

    @Test(arguments: [
        (interval: 3.0, depth: 1e300),
        (interval: 3.0, depth: .greatestFiniteMagnitude),
        (interval: 1e-300, depth: 40.0),
        (interval: .leastNonzeroMagnitude, depth: 40.0)
    ])
    func intervalFinerThanDepthPrecisionMakesEveryDepthAStop(interval: Double, depth: Double) async throws {
        try await given {
            try Self.grid(interval: interval, lastStop: 3)
        } when: { grid in
            [grid.stop(atOrBelow: depth), grid.stop(atOrAbove: depth), grid.nextStop(from: depth)]
        } then: { _, stops in
            #expect(stops == [depth, depth, depth.nextDown])
        }
    }

    @Test(arguments: [
        // 1.3 atmospheres is exactly the ambient pressure at 3 m, but converts to 3.0000000000000004 m.
        (pressure: 0.9, stop: 0.0),
        (pressure: 1.0, stop: 0.0),
        (pressure: 1.1, stop: 3.0),
        (pressure: 1.3, stop: 3.0),
        (pressure: 1.3.nextUp, stop: 6.0),
        (pressure: 3.35, stop: 24.0)
    ])
    func shallowestToleratedStopComparesPressures(pressure: Double, stop: Double) async throws {
        try await given {
            try Self.grid(interval: 3, lastStop: 3)
        } when: { grid in
            grid.shallowestStop(tolerating: pressure, increase: 10)
        } then: { _, result in
            #expect(result == stop)
        }
    }

    @Test
    func pressureWithoutAFiniteDepthHasNoStop() async throws {
        try await given {
            try Self.grid(interval: 3, lastStop: 3)
        } when: { grid in
            grid.shallowestStop(tolerating: .greatestFiniteMagnitude, increase: 10)
        } then: { _, result in
            #expect(result == .infinity)
        }
    }

    @Test(arguments: [
        // 0.30 at a first stop of 18 m to 0.85 at the surface.
        (depth: 18.0, expected: 0.3),
        (depth: 9.0, expected: 0.575),
        (depth: 0.0, expected: 0.85)
    ])
    func gradientFactorChangesLinearlyWithDepth(depth: Double, expected: Double) async throws {
        try await given {
            try GradientFactors(low: .init(0.3), high: .init(0.85))
        } when: { factors in
            factors.factor(at: depth, firstStop: 18).value
        } then: { _, factor in
            #expect(factor.isApproximately(expected))
        }
    }

    @Test(arguments: [(low: 0.3, high: 0.85), (low: 0.7, high: 0.7), (low: 0.01, high: 1.0), (low: 1.0, high: 1.0)])
    func gradientFactorStaysInRangeAndIsExactAtItsEnds(low: Double, high: Double) async throws {
        try await given {
            try GradientFactors(low: .init(low), high: .init(high))
        } when: { factors in
            (0...1000).map { factors.factor(at: Double($0) * 0.1, firstStop: 100).value }
        } then: { _, values in
            #expect(values.first == high)
            #expect(values.last == low)
            #expect(values.allSatisfy { $0 >= low && $0 <= high })
        }
    }
}

private extension StopGridTests {
    static func grid(interval: Double, lastStop: Double) throws -> StopGrid {
        .init(try .init(rate: .init(9), stopInterval: .init(interval), lastStop: .init(lastStop)))
    }
}
