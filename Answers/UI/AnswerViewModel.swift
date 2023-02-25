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

    func handleStartStopBtnTap() {
        isRunning.toggle()
    }
}
