//
//  ClassificationWindowData.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/26/23.
//

import Foundation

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

    /// The initializer for starting a new sequence of detections
    /// - Parameters:
    ///   - currentConfidence:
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

        self.currentConfidence = currentConfidence
        self.guaranteedPresenceThreshold = guaranteedPresenceThreshold
        self.presenceThreshold = presenceThreshold
        self.absenceThreshold = absenceThreshold
        self.numWindowsSinceLastDetection = numWindowsSinceLastDetection
        self.minWindowsBetweenDetections = minWindowsBetweenDetections
        self.isDetected = (currentConfidence >= guaranteedPresenceThreshold)
    }

    init(advancedFrom prevData: ClassificationWindowData,
         currentConfidence: Double) {

        self.currentConfidence = currentConfidence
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

        self.isDetected = getIsDetected(currentConfidence: currentConfidence, previousConfidence: prevData.currentConfidence)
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
