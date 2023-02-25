//
//  AnswerViewModel.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/25/23.
//

import Foundation

class AnswerViewModel: ObservableObject {
    @Published var isRunning: Bool = false
    var startStopSystemImgName: String { isRunning ? "stop.circle" : "waveform.circle" }
    let audioAnalysis: AudioStreamAnalysis?

    init(audioAnalysis: AudioStreamAnalysis? = nil) {
        self.audioAnalysis = audioAnalysis
    }

    func handleStartStopBtnTap() {
        isRunning.toggle()
        if isRunning {
            do {
                try self.audioAnalysis?.start()
            } catch {
                print("Error starting audio analysis: \(error.localizedDescription)")
            }
        } else {
            self.audioAnalysis?.stop()
        }
    }
}
