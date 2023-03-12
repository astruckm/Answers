//
//  AudioEngineError.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import Foundation

enum AudioEngineError: LocalizedError {
    /// The app encounters an interruption during audio recording.
    case audioStreamInterrupted(String)
    case audioFileInitializationError(Error)

    var errorDescription: String? {
        switch self {
        case .audioStreamInterrupted(let str): return "Audio stream was interrupted: \(str)"
        case .audioFileInitializationError(let err): return "Error initializing audio file: \(err.localizedDescription)"
        }
    }
}
