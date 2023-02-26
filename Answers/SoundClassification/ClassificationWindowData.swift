//
//  ClassificationWindowData.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/26/23.
//

import Foundation

struct ClassificationWindowData {
    let currentConfidence: Double

    /// The confidence threshold at or above which detection is assumed present
    let guaranteedPresenceThreshold: Double // default is 0.99
    /// The confidence threshold at or above which detection could be present
    let presenceThreshold: Double // default is 0.95
    /// The confidence threshold below which detection cannot be present
    let absenceThreshold: Double // default is 0.5

    let minWindowsBetweenDetections: Int // Default is 7 (1.5s per window, 0.5 overlap-- > 5 seconds)--maybe this should be defined outside of this object

    let numWindowsSinceLastDetection: Int?

    var isDetected: Bool = false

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
        self.minWindowsBetweenDetections = minWindowsBetweenDetections
        self.numWindowsSinceLastDetection = numWindowsSinceLastDetection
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
