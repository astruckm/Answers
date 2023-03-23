//
//  ClassificationWindowData.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/26/23.
//

import Foundation

/// Takes in data for the confidence value of a classification window and several other confidence threshold and pieces of window data to determine whether a target sound is detected or not
struct ClassificationWindowData {
    /// The confidence score of the current window
    let currentConfidence: Double
    /// The confidence threshold at or above which detection is assumed present
    let guaranteedPresenceThreshold: Double
    /// The confidence threshold at or above which detection could be present, default is 0.99
    let presenceThreshold: Double
    /// The confidence threshold below which detection cannot be present, default is 0.95
    let absenceThreshold: Double
    /// Number of windows since a window had the isDetected state, default is 0.5
    let numWindowsSinceLastDetection: Int?
    /// The minimum number of windows allowed from one detection to the next
    let minWindowsBetweenDetections: Int
    /// Whether the classification ID is detected
    var isDetected: Bool = false

    /// The initializer for starting a new sequence of classification observations
    /// - Parameters:
    ///   - currentConfidence: Confidence score of the current window
    ///   - guaranteedPresenceThreshold: The confidence threshold at or above which detection is assumed present
    ///   - presenceThreshold: The confidence threshold at or above which detection could be present
    ///   - absenceThreshold: The confidence threshold below which detection cannot be present
    ///   - numWindowsSinceLastDetection: Number of windows since a window had the isDetected state
    ///   - minWindowsBetweenDetections: The minimum number of windows allowed from one detection to the next
    init(currentConfidence: Double,
         guaranteedPresenceThreshold: Double = 0.99,
         presenceThreshold: Double = 0.95,
         absenceThreshold: Double = 0.5,
         numWindowsSinceLastDetection: Int? = nil,
         minWindowsBetweenDetections: Int = 7) {

        func normalized(_ parameterValue: Double) -> Double {
            max(min(parameterValue, 1.0), 0.0)
        }

        self.currentConfidence = normalized(currentConfidence)
        self.guaranteedPresenceThreshold = normalized(guaranteedPresenceThreshold)
        self.presenceThreshold = normalized(presenceThreshold)
        self.absenceThreshold = normalized(absenceThreshold)
        self.numWindowsSinceLastDetection = numWindowsSinceLastDetection
        self.minWindowsBetweenDetections = minWindowsBetweenDetections
        self.isDetected = (currentConfidence >= guaranteedPresenceThreshold)
    }

    /// The initializer for continuing a sequence of classification observations
    /// - Parameters:
    ///   - prevData: The previously created ClassificationWindowData
    ///   - currentConfidence: The new confidence score
    init(advancedFrom prevData: ClassificationWindowData,
         currentConfidence: Double) {

        self.currentConfidence = max(min(currentConfidence, 1.0), 0.0)
        self.guaranteedPresenceThreshold = prevData.guaranteedPresenceThreshold
        self.presenceThreshold = prevData.presenceThreshold
        self.absenceThreshold = prevData.absenceThreshold
        self.minWindowsBetweenDetections = prevData.minWindowsBetweenDetections

        if prevData.isDetected {
            self.numWindowsSinceLastDetection = 0
        } else if let prevNumWindowsSinceLastDetection = prevData.numWindowsSinceLastDetection {
            self.numWindowsSinceLastDetection = prevNumWindowsSinceLastDetection + 1
        } else {
            self.numWindowsSinceLastDetection = nil
        }

        self.isDetected = getIsDetected(currentConfidence: self.currentConfidence, previousConfidence: prevData.currentConfidence)
    }


    func getIsDetected(currentConfidence curr: Double, previousConfidence prev: Double) -> Bool {
        if let numWindowsSinceLastDetection, numWindowsSinceLastDetection > minWindowsBetweenDetections { return false
        }
        guard curr <= guaranteedPresenceThreshold else { return true }

        if (curr >= presenceThreshold) && (prev >= absenceThreshold) {
            return true
        } else if (curr >= absenceThreshold) && (prev >= presenceThreshold) {
            return true
        }

        return false
    }

}
