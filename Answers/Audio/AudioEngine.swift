//
//  AudioEngine.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import Foundation
import AVFoundation
import Combine

/// Performs audio recording by running installTap on an AVAudioNode, and writing the buffers to audio files
class AudioRecorder {
    // responsibilities:
    // 1. calculate stats for audio files and init/refresh the audio files.
    // 2. Execute starting and installTap on the AudioEngine.
    // 3. Stopping the AudioEngine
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

class AudioEngine: AudioEngineProtocol {
    let session = AVAudioSession.sharedInstance()
    var audioEngine: AVAudioEngine?
    let bufferSize: AVAudioFrameCount
    var audioFormat: AVAudioFormat
    var recordedAudioFile1: AVAudioFile?
    var recordedAudioFile2: AVAudioFile?
    var subject: PassthroughSubject<AudioTap, AudioEngineError>
    let recorder: AudioRecorder

    init(subject: PassthroughSubject<AudioTap, AudioEngineError>,
         audioEngine: AVAudioEngine = AVAudioEngine(),
         bufferSizeInFrames: UInt32 = 8192,
         maxAudioFileLengthInSeconds: TimeInterval = 10) {

        self.subject = subject

        self.audioEngine = audioEngine
        self.bufferSize = AVAudioFrameCount(bufferSizeInFrames)

        let busIndex = 0
        self.audioFormat = audioEngine.inputNode.outputFormat(forBus: busIndex)

        let recordingProperties = AudioRecordingProperties(node: audioEngine.inputNode,
                                                           busIndex: busIndex,
                                                           bufferSize: AVAudioFrameCount(bufferSizeInFrames),
                                                           maxAudioFileLengthInSeconds: maxAudioFileLengthInSeconds)
        self.recorder = AudioRecorder(properties: recordingProperties,
                                      subject: self.subject)
    }

    private func startAudioSession() throws {
        try stopAudioSession()
        do {
            try session.setCategory(.playAndRecord,
                                    mode: .default,
                                    options: [.allowAirPlay, .allowBluetooth, .allowBluetoothA2DP])
            try session.setActive(true)
            startListeningForAudioSessionInterruptions()
        } catch {
            try stopAudioSession()
            throw AudioEngineError.audioSessionSetupIssue(error)
        }
    }

    private func stopAudioSession() throws {
        do {
            try session.setActive(false)
        } catch {
            throw AudioEngineError.audioSessionSetupIssue(error)
        }
    }

    func ensureMicrophoneAccess() async -> Bool {
        // TODO: move all this into a separate UserPermissions or something struct
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .notDetermined:
            let wasGranted = await AVCaptureDevice.requestAccess(for: .audio)
            if !wasGranted {
                // TODO: same flow as .denied
            }
            return wasGranted
        case .restricted:
            // TODO: implement
            return false
        case .denied:
            // TODO: implement
            return false
        case .authorized: return true
        @unknown default:
            // TODO: implement
            return false
        }
    }

    /// Starts observing for audio recording interruptions.
    private func startListeningForAudioSessionInterruptions() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioSessionInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioSessionInterruption),
            name: AVAudioSession.mediaServicesWereLostNotification,
            object: nil)
    }

    /// Stops observing for audio recording interruptions.
    private func stopListeningForAudioSessionInterruptions() {
        NotificationCenter.default.removeObserver(
            self,
            name: AVAudioSession.interruptionNotification,
            object: nil)
        NotificationCenter.default.removeObserver(
            self,
            name: AVAudioSession.mediaServicesWereLostNotification,
            object: nil)
    }

    /// Handles notifications the system emits for audio interruptions.
    ///
    /// When an interruption occurs, the app notifies the subject of an error. The method terminates sound
    /// classification, so restart it to resume classification.
    ///
    /// - Parameter notification: A notification the system emits that indicates an interruption.
    @objc
    func handleAudioSessionInterruption(_ notification: Notification) {
        let errorStr = notification.description
        let error = AudioEngineError.audioStreamInterrupted(errorStr)
        subject.send(completion: .failure(error))

        stopRecording()
        stopListeningForAudioSessionInterruptions()
    }

    public func startRecording() throws {
        try startAudioSession()
        //            try ensureMicrophoneAccess() // TODO: maybe call this before calling function?

        try audioEngine?.start()
        try recorder.startRecording()
    }

    public func stopRecording() {
        audioEngine?.stop()
        recorder.stopRecording()
        try? stopAudioSession()
    }

}
