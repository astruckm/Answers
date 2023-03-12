//
//  AudioEngineError.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import Foundation

enum AudioEngineError: LocalizedError {
    case audioSessionSetupIssue(Error)
    /// The app encounters an interruption during audio recording.
    case audioStreamInterrupted(String)
    case audioFileInitializationFailure(Error)
    case writeAudioBufferFailure(Error)

    var errorDescription: String? {
        switch self {
        case .audioSessionSetupIssue(let err): return "Error setting up the audio session: \(err.localizedDescription)"
        case .audioStreamInterrupted(let str): return "Audio stream was interrupted: \(str)"
        case .audioFileInitializationFailure(let err): return "Error initializing audio file: \(err.localizedDescription)"
        case .writeAudioBufferFailure(let err): return "Error writing buffer to audio file: \(err.localizedDescription)"
        }
    }
}
