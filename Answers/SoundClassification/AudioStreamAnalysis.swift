//
//  AudioStreamAnalysis.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/25/23.
//

import Foundation
import SoundAnalysis
import Combine
import AVFoundation

class AudioStreamAnalysis {
    let audioSubject: PassthroughSubject<AudioTap, AudioEngineError>
    let audioRecorder: any AudioEngineProtocol

    var mlModel: MLModel
    var classificationResultsSubject: PassthroughSubject<SNClassificationResult, Error>
    var resultsObserver: ClassificationResultsObserver
    var streamAnalyzer: SNAudioStreamAnalyzer

    var subs: Set<AnyCancellable>

//    @Published var classificationResults: [SNClassificationResult] = []

    init(mlModel: MLModel,
         classificationResultsSubject: PassthroughSubject<SNClassificationResult, Error>) {
        let audioSubject = PassthroughSubject<AudioTap, AudioEngineError>()
        self.audioSubject = audioSubject
        self.audioRecorder = AudioEngine(subject: audioSubject)

        self.mlModel = mlModel
        self.classificationResultsSubject = classificationResultsSubject
        self.resultsObserver = ClassificationResultsObserver(subject: classificationResultsSubject)
        self.streamAnalyzer = SNAudioStreamAnalyzer(format: audioRecorder.audioFormat)

        self.subs = []
    }

    // TODO: add error handling
    func start() throws {
        let classifySoundRequest = try SNClassifySoundRequest(mlModel: mlModel)
        try streamAnalyzer.add(classifySoundRequest, withObserver: resultsObserver)

        try startRecordingAnalysis()

//        receiveClassicationResults()
    }

    func stop() {
        audioRecorder.stopRecording()
        streamAnalyzer.removeAllRequests()
    }

    private func startRecordingAnalysis() throws {
        try audioRecorder.startRecording()

        audioSubject
            .sink { completion in
                switch completion {
                case .finished:
                    print("audio recording completed at: \(Date().description)")
                case .failure(let audioErr):
                    print("audio recording failure error: \(audioErr.localizedDescription)")
                }
            } receiveValue: { [weak streamAnalyzer] buffer, time in
                CustomDispatchQueues.soundAnalysis.async {
                    streamAnalyzer?.analyze(buffer, atAudioFramePosition: time.sampleTime)
                }
            }
            .store(in: &subs)
    }

    // TODO: move this to manager class, and have manager class own classificationResultsSubject and inject it into this class
    private func receiveClassicationResults() {
        classificationResultsSubject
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
//                self.classificationResults.append(result)
            }
            .store(in: &subs)
    }

}
