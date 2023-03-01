//
//  AnswersAppDelegate.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/27/23.
//

import UIKit


class AnswersAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {

        DependenciesManager.configureFireBase()
        
        return true
    }
}
