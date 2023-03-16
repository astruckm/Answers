//
//  AudioRecorder.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/16/23.
//

import Foundation
import AVFoundation
import Combine

/// Performs audio recording by running installTap on an AVAudioNode, and writing the buffers to audio files.
class AudioRecorder {
    var properties: AudioRecordingProperties

    var recordedAudioFile1: AVAudioFile? = nil
    var recordedAudioFile2: AVAudioFile? = nil
    private(set) var numBuffersRecorded: Int = 0
    private(set) var recordingErrors: [AudioEngineError] = []

    var subject: PassthroughSubject<AudioTap, AudioEngineError>

    init(properties: AudioRecordingProperties,
         subject: PassthroughSubject<AudioTap, AudioEngineError>) {
        self.properties = properties
        self.subject = subject
    }

    public func startRecording() throws {
        stopRecording()
        try initAudioFiles()
        startAudioEngineTaps()
    }

    func initAudioFiles() throws {
        let randomID1 = UUID().uuidString
        let randomID2 = UUID().uuidString
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return
        }
        let fileURL1 = dir.appending(component: randomID1 + ".caf")
        let fileURL2 = dir.appending(component: randomID2 + ".caf")
        do {
            self.recordedAudioFile1 = try AVAudioFile(forWriting: fileURL1, settings: properties.audioFormat.settings)
            self.recordedAudioFile2 = try AVAudioFile(forWriting: fileURL2, settings: properties.audioFormat.settings)
        } catch {
            throw AudioEngineError.audioFileInitializationFailure(error)
        }
    }

    func startAudioEngineTaps() {
        let tapsPerAudioFileOverwrite = properties.numBuffersInMaxAudioFileLength / 2

        properties.node.installTap(onBus: properties.busIndex,
                        bufferSize: properties.bufferSize,
                        format: properties.audioFormat) { buffer, time in
            self.subject.send((buffer, time))
            self.writeBuffer(buffer, tapsPerAudioFileOverwrite: tapsPerAudioFileOverwrite)
        }
    }

    func writeBuffer(_ buffer: AVAudioPCMBuffer, tapsPerAudioFileOverwrite: Int) {
        do {
            if self.numBuffersRecorded <= tapsPerAudioFileOverwrite {
                try self.recordedAudioFile1?.write(from: buffer)
                self.numBuffersRecorded += 1
                return
            }

            let audioFileNeedsOverwrite = (self.numBuffersRecorded % tapsPerAudioFileOverwrite == (tapsPerAudioFileOverwrite - 1)) && (self.numBuffersRecorded > tapsPerAudioFileOverwrite)
            if audioFileNeedsOverwrite {
                try handleAudioFileOverwriting(tapsPerAudioFileOverwrite: tapsPerAudioFileOverwrite, buffer: buffer)
            } else {
                try self.recordedAudioFile1?.write(from: buffer)
                try self.recordedAudioFile2?.write(from: buffer)
            }
            self.numBuffersRecorded += 1
        } catch {
            let writeBufferError = AudioEngineError.writeAudioBufferFailure(error)
            recordingErrors.append(writeBufferError)
        }
    }

    func handleAudioFileOverwriting(tapsPerAudioFileOverwrite: Int, buffer: AVAudioPCMBuffer) throws {
        let isEven = (self.numBuffersRecorded / tapsPerAudioFileOverwrite).isMultiple(of: 2)
        if isEven {
            self.overwriteAudioFileIfNotNil(&self.recordedAudioFile2)
            try self.recordedAudioFile1?.write(from: buffer)
        } else {
            self.overwriteAudioFileIfNotNil(&self.recordedAudioFile1)
            try self.recordedAudioFile2?.write(from: buffer)
        }
    }



    func overwriteAudioFileIfNotNil(_ audioFile: inout AVAudioFile?) {
        guard let url = audioFile?.url else { return }
        audioFile = nil
        do {
            audioFile = try AVAudioFile(forWriting: url, settings: properties.audioFormat.settings)
        } catch {
            let initAudioFileError = AudioEngineError.audioFileInitializationFailure(error)
            recordingErrors.append(initAudioFileError)
        }
    }

    func stopRecording() {
        properties.node.removeTap(onBus: properties.busIndex)
        recordedAudioFile1 = nil
        recordedAudioFile2 = nil
        numBuffersRecorded = 0
        recordingErrors = []
    }
}
