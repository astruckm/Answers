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
    var firebaseController: FirebaseController?

    init(audioAnalysis: AudioStreamAnalysis? = nil) {
        self.audioAnalysis = audioAnalysis
    }

    func listenToClassificationResults() {
        if firebaseController == nil {
            firebaseController = FirebaseController()
        }

        classificationResultsSub = audioAnalysis?.$latestClassificationResult
            .receive(on: DispatchQueue.main)
            .sink { completion in
                switch completion {
                case .finished:
                    print("Classification completed at: \(Date().description)")
                case .failure(let audioErr):
                    print("Classification failure error: \(audioErr.localizedDescription)")
                }
            } receiveValue: { [weak self] result in
                guard let self, let result else { return }
                print("result: ", result)
                let start = result.timeRange.start.seconds
                let duration = result.timeRange.duration.seconds
                print("result start: \(start), duration: \(duration)")
                result.classifications.forEach { print("classification ID: \($0.identifier), confidence: \($0.confidence)") }
                if let classification = result.classifications.first(where: { $0.identifier == "Uguisu" }),
                   classification.confidence >= 0.95,
                   !self.showIsDetectedImg
                {
                    self.showIsDetectedImg = true

                    self.playSound()

                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self.showIsDetectedImg = false
                    }

                    let audioFile1 = self.audioAnalysis?.audioRecorder.recordedAudioFile1
                    let audioFile2 = self.audioAnalysis?.audioRecorder.recordedAudioFile2
                    let audioFile1Length = audioFile1?.framePosition ?? 0 // Use this as a proxy for length (since length property can be expensive)
                    let audioFile2Length = audioFile2?.framePosition ?? 0
                    let audioFile = audioFile1Length > audioFile2Length ? audioFile1 : audioFile2 // Only send longest one since it will have all the audio the shorter one has
                    Task {
                        if let audioFile {
                            do {
                                let metadata = try await self.firebaseController?.uploadAudioFile(at: audioFile.url)
                                print("metadata1: \(String(describing: metadata))")
                            } catch {
                                print("error uploading file 1: ", error.localizedDescription)
                            }
                        }
                    }

                }

            }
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

    func playSound() {
        guard let audioFileURLs = Bundle.main.urls(forResourcesWithExtension: "m4a", subdirectory: nil) else { return }
        precondition(!audioFileURLs.isEmpty)

        let index = Int.random(in: 0..<audioFileURLs.count)
        let audioFileURL = audioFileURLs[index]
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            self.audioAnalysis?.audioRecorder.play(fileURL: audioFileURL)
        }
    }
}
