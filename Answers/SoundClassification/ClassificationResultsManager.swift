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
    var classificationResultsSubject: PassthroughSubject<SNClassificationResult, Error>
    @Published var latestClassificationResult: SNClassificationResult?
    @Published var classificationWindowData: ClassificationWindowData?
    private var classificationResultsSubscription: Cancellable?

    init(audioStreamAnalysis: AudioStreamAnalysis) {
        self.audioStreamAnalysis = audioStreamAnalysis
        self.classificationResultsSubject = PassthroughSubject<SNClassificationResult, Error>()
        classificationResultsSubscription = nil
    }

    public func startAudioClassification() {
        classificationResultsSubscription = classificationResultsSubject
            .sink(receiveCompletion: { completion in
                switch completion {
                case .finished:
                    print("Classification completed at: \(Date().description)")
                case .failure(let audioErr):
                    print("Classification failure error: \(audioErr.localizedDescription)")
                }
            }, receiveValue: { [weak self] result in
                guard let self else { return }
                self.latestClassificationResult = result
                // TODO: populate classificationWindowData
            })

    }
}
