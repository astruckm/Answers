//
//  AudioEngine.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import Foundation
import AVFoundation
import Combine

protocol AudioEngineProtocol {
    var bufferSize: AVAudioFrameCount { get }
    var audioFormat: AVAudioFormat { get }
    var recordedAudioFile1: AVAudioFile? { get set }
    var recordedAudioFile2: AVAudioFile? { get set }
    func startRecording() throws
    func stopRecording()
}

typealias AudioTap = (buffer: AVAudioPCMBuffer, time: AVAudioTime)

// The entry point for audio recording and playback
class AudioEngine: AudioEngineProtocol {
    private let session = AVAudioSession.sharedInstance()
    var audioEngine: AVAudioEngine?
    let busIndex = AVAudioNodeBus(0)
    let bufferSize: AVAudioFrameCount
    var audioFormat: AVAudioFormat
    var recordedAudioFile1: AVAudioFile?
    var recordedAudioFile2: AVAudioFile?
    let maxAudioFileLengthInSeconds: TimeInterval = 10
    var numBuffersInMaxAudioFileLength: Int {
        // Probably around 6 buffers / second (8192 size in 48k sample rate)
        let buffersPerSecond = Int((audioFormat.sampleRate / Double(bufferSize)).rounded())
        return buffersPerSecond * Int(maxAudioFileLengthInSeconds)
    }
    private var numBuffersRecorded: Int = 0

    private var subject: (AudioRecordingSubject<AudioTap, AudioEngineError>)

    init(subject: AudioRecordingSubject<AudioTap, AudioEngineError>,
         audioEngine: AVAudioEngine = AVAudioEngine(),
         bufferSizeInFrames: UInt32 = 8192) {
        self.audioEngine = audioEngine
        self.bufferSize = AVAudioFrameCount(bufferSizeInFrames)
        self.audioFormat = audioEngine.inputNode.outputFormat(forBus: self.busIndex)

        self.subject = subject
    }

    private func startAudioSession() throws {
        stopAudioSession()
        do {
            try session.setCategory(.playAndRecord,
                                    mode: .default,
                                    options: [.allowAirPlay, .allowBluetooth, .allowBluetoothA2DP])
            try session.setActive(true)
        } catch {
            stopAudioSession()
            // TODO: either just throw error, or handle
        }
    }

    private func stopAudioSession() {
        do {
            try session.setActive(false)
        } catch {
            // TODO: handle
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
        stopRecording()

        do {
            try startAudioSession()
            startListeningForAudioSessionInterruptions()
            //            try ensureMicrophoneAccess() // TODO: maybe call this before calling function?

            initAudioFiles()

            audioEngine = AVAudioEngine()
            startAudioEngineTaps()

            try audioEngine?.start()
        } catch {
            // TODO: handle
        }
    }

    func startAudioEngineTaps() {
        let tapsPerAudioFileOverwrite = numBuffersInMaxAudioFileLength / 2

        audioEngine?.inputNode.installTap(onBus: busIndex,
                                          bufferSize: bufferSize,
                                          format: audioFormat) { [weak subject] buffer, time in

            subject?.send((buffer, time)) // Send for analysis/classification

            do {
                if self.numBuffersRecorded <= tapsPerAudioFileOverwrite {
                    try self.recordedAudioFile1?.write(from: buffer)
                    self.numBuffersRecorded += 1
                    return
                }

                let audioFileNeedsOverwrite = (self.numBuffersRecorded % tapsPerAudioFileOverwrite == (tapsPerAudioFileOverwrite - 1)) && (self.numBuffersRecorded > tapsPerAudioFileOverwrite)
                if audioFileNeedsOverwrite {
                    let isEven = (self.numBuffersRecorded / tapsPerAudioFileOverwrite).isMultiple(of: 2)
                    if isEven {
                        try self.overwriteAudioFileIfNotNil(&self.recordedAudioFile2)
                        try self.recordedAudioFile1?.write(from: buffer)
                    } else {
                        try self.overwriteAudioFileIfNotNil(&self.recordedAudioFile1)
                        try self.recordedAudioFile2?.write(from: buffer)
                    }
                } else {
                    try self.recordedAudioFile1?.write(from: buffer)
                    try self.recordedAudioFile2?.write(from: buffer)
                }
                self.numBuffersRecorded += 1
            } catch {

            }
        }
    }

    func overwriteAudioFileIfNotNil(_ audioFile: inout AVAudioFile?) throws {
        if let url = audioFile?.url {
            audioFile = nil
            audioFile = try AVAudioFile(forWriting: url, settings: audioFormat.settings)
        }
    }

    func stopRecording() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: busIndex)
        audioEngine = nil
        stopAudioSession()

        recordedAudioFile1 = nil
        recordedAudioFile2 = nil
        numBuffersRecorded = 0
    }

    func initAudioFiles() {
        let randomID1 = UUID().uuidString
        let randomID2 = UUID().uuidString
        print("randomNum: \(randomID1), randomNum2: \(randomID2)")
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return
        }
        let fileURL1 = dir.appending(component: randomID1 + ".caf")
        let fileURL2 = dir.appending(component: randomID2 + ".caf")
        do {
            self.recordedAudioFile1 = try AVAudioFile(forWriting: fileURL1, settings: audioFormat.settings)
            self.recordedAudioFile2 = try AVAudioFile(forWriting: fileURL2, settings: audioFormat.settings)
            print("tmpFileUrl", fileURL1)
        } catch {
            // TODO: handle
            print(AudioEngineError.audioFileInitializationError(error).localizedDescription)
        }
    }
}
