//
//  ClassificationResultsManager.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/26/23.
//

import Foundation
import SoundAnalysis
import Combine

// TODO: trigger start audio stream analysis, listen for updates, add new classification results to a queue of ClassificationWindowData objs, publish when sound isDetected
class ClassificationResultsManager {
    let audioStreamAnalysis: AudioStreamAnalysis
//    let sub: AnyCancellable?

    init(audioStreamAnalysis: AudioStreamAnalysis) {
        self.audioStreamAnalysis = audioStreamAnalysis
//        sub = audioStreamAnalysis.classificationResults.publisher.sink { _ in }
    }
}
