//
//  AnswersApp.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import SwiftUI

@main
struct AnswersApp: App {
    @UIApplicationDelegateAdaptor var appDelegate: AnswersAppDelegate
    let dependenciesManager = DependenciesManager.instance

    var body: some Scene {
        WindowGroup {
            AnswerView(viewModel: dependenciesManager.answerViewModel)
        }
    }
}
