//
//  DependenciesManager.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/27/23.
//

import SwiftUI
import SoundAnalysis
import CoreML
import AVFoundation
import Combine
import FirebaseCore
import FirebaseFirestore

/// Composition Root
class DependenciesManager {
    static let instance = DependenciesManager()

    let mlModel: MLModel
    let audioStreamAnalysis: AudioStreamAnalysis
    let answerViewModel: AnswerViewModel

    private init() {
        let recognizer = try! UguisuRecognizer()
        self.mlModel = recognizer.model
        self.audioStreamAnalysis = AudioStreamAnalysis(mlModel: mlModel, classificationResultsSubject: PassthroughSubject<SNClassificationResult, Error>())
        self.answerViewModel = AnswerViewModel(audioAnalysis: audioStreamAnalysis)
    }

    static func configureFireBase() {
        FirebaseApp.configure()
    }
}
