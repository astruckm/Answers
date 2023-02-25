//
//  AnswersApp.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import SwiftUI
import SoundAnalysis
import CoreML
import AVFoundation

@main
struct AnswersApp: App {
    let dependenciesManager = DependenciesManager()

    var body: some Scene {
        WindowGroup {
            AnswerView(viewModel: dependenciesManager.answerViewModel)
        }
    }
}

class DependenciesManager {
    let mlModel: MLModel
    let audioStreamAnalysis: AudioStreamAnalysis
    let answerViewModel: AnswerViewModel

    init() {
        let recognizer = try! UguisuRecognizer()
        self.mlModel = recognizer.model
        self.audioStreamAnalysis = AudioStreamAnalysis(mlModel: mlModel)
        self.answerViewModel = AnswerViewModel(audioAnalysis: audioStreamAnalysis)
    }
}
