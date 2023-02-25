//
//  SoundClassificationError.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/25/23.
//

import Foundation
import SoundAnalysis

enum SoundClassificationError: LocalizedError {
    case requestFailed(request: SNRequest?, error: Error)

    var errorDescription: String? {
        switch self {
        case .requestFailed(let request, let error): return "Request: \(String(describing: request)) failed with error: \(error.localizedDescription)"
        }
    }
}
