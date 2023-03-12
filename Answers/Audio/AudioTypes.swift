//
//  AudioTypes.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/12/23.
//

import Foundation
import AVFoundation

typealias AudioTap = (buffer: AVAudioPCMBuffer, time: AVAudioTime)

protocol AudioEngineProtocol {
    var bufferSize: AVAudioFrameCount { get }
    var audioFormat: AVAudioFormat { get }
    var recordedAudioFile1: AVAudioFile? { get set }
    var recordedAudioFile2: AVAudioFile? { get set }
    func startRecording() throws
    func stopRecording()
}
