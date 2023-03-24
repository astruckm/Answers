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
    var recordedAudioFile1: AVAudioFile? { get }
    var recordedAudioFile2: AVAudioFile? { get }
    func startRecording() throws
    func stopRecording()
    func play(fileURL: URL, completion: @escaping () -> Void)
}

struct AudioRecordingProperties {
    var node: AVAudioNode
    let busIndex: AVAudioNodeBus
    let bufferSize: AVAudioFrameCount
    var audioFormat: AVAudioFormat
    let maxAudioFileLengthInSeconds: TimeInterval
    var numBuffersInMaxAudioFileLength: Int {
        let buffersPerSecond = Int((audioFormat.sampleRate / Double(bufferSize)).rounded())
        return buffersPerSecond * Int(maxAudioFileLengthInSeconds)
    }

    init(node: AVAudioNode,
         busIndex: AVAudioNodeBus,
         bufferSize: AVAudioFrameCount,
         maxAudioFileLengthInSeconds: TimeInterval) {
        self.node = node
        self.busIndex = busIndex
        self.bufferSize = bufferSize
        self.audioFormat = node.outputFormat(forBus: busIndex)
        self.maxAudioFileLengthInSeconds = maxAudioFileLengthInSeconds
    }
}

