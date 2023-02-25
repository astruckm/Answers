//
//  AnswersApp.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import SwiftUI
import SoundAnalysis
import AVFoundation

@main
struct AnswersApp: App {
    var body: some Scene {
        WindowGroup {
            AnswerView(viewModel: AnswerViewModel())
        }
    }
}

class DependenciesManager {
    let mlModel: MLModel
    let audioStreamAnalysis: AudioStreamAnalysis
    let answerViewModel: AnswerViewModel

    init(mlModel: MLModel) {
        self.mlModel = mlModel
        self.audioStreamAnalysis = AudioStreamAnalysis(mlModel: mlModel)
        self.answerViewModel = AnswerViewModel()
    }
}
