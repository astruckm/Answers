//
//  AnswerViewModel.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/25/23.
//

import Foundation
import Combine

class AnswerViewModel: ObservableObject {
    @Published var showIsDetectedImg: Bool = false
    @Published var isRunning: Bool = false
    let showIsDetectedImgName: String = "bird"
    var startStopSystemImgName: String { isRunning ? "stop.circle" : "waveform.circle" }

    let audioAnalysis: AudioStreamAnalysis?
    var classificationResultsSub: AnyCancellable? // receive new detections from classificationResultsManager

    init(audioAnalysis: AudioStreamAnalysis? = nil) {
        self.audioAnalysis = audioAnalysis
    }

    func listenToClassificationResults() {
        classificationResultsSub = audioAnalysis?.classificationResultsSubject
            .receive(on: DispatchQueue.main)
            .sink { completion in
                switch completion {
                case .finished:
                    print("Classification completed at: \(Date().description)")
                case .failure(let audioErr):
                    print("Classification failure error: \(audioErr.localizedDescription)")
                }
            } receiveValue: { [weak self] result in
                guard let self else { return }
                let start = result.timeRange.start.seconds
                let duration = result.timeRange.duration.seconds
                print("result start: \(start), duration: \(duration)")
                result.classifications.forEach { print("classification ID: \($0.identifier), confidence: \($0.confidence)") }
                if let classification = result.classifications.first(where: { $0.identifier == "Uguisu" }),
                   classification.confidence >= 0.95,
                   !self.showIsDetectedImg
                {
                    print("should show for result start: \(result.timeRange.start)")
                    self.showIsDetectedImg = true

                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self.showIsDetectedImg = false
                    }
                }

            }

//            .sink(receiveValue: { [weak self] result in
//                guard let self else { return }
//                print("receiving result in view model")
//                if let classification = result.classifications.first(where: { $0.identifier == "Uguisu" }),
//                   classification.confidence >= 0.95,
//                   !self.showIsDetectedImg
//                    {
//                    print("should show for result start: \(result.timeRange.start)")
//                    self.showIsDetectedImg = true
//
//                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
//                        self.showIsDetectedImg = false
//                    }
//                }
//            })
    }

    func handleStartStopBtnTap() {
        isRunning.toggle()
        if isRunning {
            do {
                try self.audioAnalysis?.start()
                listenToClassificationResults()
            } catch {
                print("Error starting audio analysis: \(error.localizedDescription)")
            }
        } else {
            self.audioAnalysis?.stop()
        }
    }
}
