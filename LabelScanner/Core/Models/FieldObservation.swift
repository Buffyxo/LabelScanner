import Foundation

struct FieldObservation<Value: Hashable> {

    private(set) var observations: [Value: Int] = [:]

    private(set) var totalObservations = 0

    private(set) var bestValue: Value?

    // MARK: - Record Observation

    mutating func observe(_ value: Value?) {

        guard let value = value else {
            return
        }

        observations[value, default: 0] += 1

        totalObservations += 1

        guard let currentBest = bestValue else {

            bestValue = value

            return
        }

        let currentCount = observations[currentBest, default: 0]

        let incomingCount = observations[value, default: 0]

        if incomingCount > currentCount {

            bestValue = value

        }

    }

    // MARK: - Observation Statistics

    var bestValueCount: Int {

        guard let value = bestValue else {
            return 0
        }

        return observations[value, default: 0]

    }

    var agreement: Double {

        guard totalObservations > 0 else {
            return 0
        }

        return Double(bestValueCount)
            / Double(totalObservations)

    }

    // MARK: - Reset

    mutating func reset() {

        observations.removeAll()

        totalObservations = 0

        bestValue = nil

    }

}
