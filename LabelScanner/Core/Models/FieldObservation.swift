import Foundation

struct FieldObservation<Value: Hashable> {

    // MARK: - Observation Storage

    private(set) var observations: [Value: Int] = [:]

    private(set) var weightedObservations: [Value: Double] = [:]

    private(set) var totalObservations = 0

    private(set) var totalConfidence: Double = 0

    private(set) var bestValue: Value?

    // MARK: - Record Observation

    mutating func observe(
        _ value: Value?,
        confidence: Double = 1.0
    ) {

        guard let value,
              confidence.isFinite,
              confidence > 0,
              confidence <= 1 else {

            return
        }

        observations[value, default: 0] += 1

        weightedObservations[value, default: 0] += confidence

        totalObservations += 1

        totalConfidence += confidence

        updateBestValue(with: value)
    }

    // MARK: - Best Value Selection

    private mutating func updateBestValue(
        with incomingValue: Value
    ) {

        guard let currentBest = bestValue else {

            bestValue = incomingValue

            return
        }

        let currentScore =
            weightedObservations[currentBest, default: 0]

        let incomingScore =
            weightedObservations[incomingValue, default: 0]

        if incomingScore > currentScore {

            bestValue = incomingValue
        }
    }

    // MARK: - Observation Statistics

    var bestValueCount: Int {

        guard let value = bestValue else {

            return 0
        }

        return observations[value, default: 0]
    }

    var bestValueScore: Double {

        guard let value = bestValue else {

            return 0
        }

        return weightedObservations[value, default: 0]
    }

    var agreement: Double {

        guard totalObservations > 0 else {

            return 0
        }

        return Double(bestValueCount)
            / Double(totalObservations)
    }

    var weightedAgreement: Double {

        guard totalConfidence > 0 else {

            return 0
        }

        return bestValueScore / totalConfidence
    }

    var averageConfidence: Double {

        guard bestValueCount > 0 else {

            return 0
        }

        return bestValueScore / Double(bestValueCount)
    }

    // MARK: - Reset

    mutating func reset() {

        observations.removeAll()

        weightedObservations.removeAll()

        totalObservations = 0

        totalConfidence = 0

        bestValue = nil
    }
}
