//
//  AnswersApp.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import SwiftUI

@main
struct AnswersApp: App {
    var body: some Scene {
        WindowGroup {
            AnswerView(viewModel: AnswerViewModel())
        }
    }
}
