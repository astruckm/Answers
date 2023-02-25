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
    var audioFormat: AVAudioFormat { get }
    func startRecording(subject: PassthroughSubject<AudioTap, AudioEngineError>) throws
    func stopRecording()
}

typealias AudioTap = (buffer: AVAudioPCMBuffer, time: AVAudioTime)

// The entry point for audio recording and playback
class AudioEngine: AudioEngineProtocol {
    private let session = AVAudioSession.sharedInstance()
    var audioEngine: AVAudioEngine?
    let busIndex = AVAudioNodeBus(0)
    private let bufferSizeInFrames: UInt32
    var bufferSize: AVAudioFrameCount { AVAudioFrameCount(bufferSizeInFrames) }
    var audioFormat: AVAudioFormat

    private var subject: (PassthroughSubject<AudioTap, AudioEngineError>)

    init(subject: PassthroughSubject<AudioTap, AudioEngineError>,
         audioEngine: AVAudioEngine = AVAudioEngine(),
         bufferSizeInFrames: UInt32 = 4096) {
        self.audioEngine = audioEngine
        self.bufferSizeInFrames = bufferSizeInFrames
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
    private func handleAudioSessionInterruption(_ notification: Notification) {
        let errorStr = notification.description
        let error = AudioEngineError.audioStreamInterrupted(errorStr)
        subject.send(completion: .failure(error))

        stopRecording()
        stopListeningForAudioSessionInterruptions()
    }

    // Inject dependencies into this function
    public func startRecording(subject: (PassthroughSubject<AudioTap, AudioEngineError>)) throws {
        stopRecording()

        do {
            try startAudioSession()
            startListeningForAudioSessionInterruptions()
//            try ensureMicrophoneAccess() // TODO: maybe call this before calling function?

            audioEngine = AVAudioEngine()
            audioEngine?.inputNode.installTap(onBus: busIndex,
                                             bufferSize: bufferSize,
                                             format: audioFormat) { [weak subject] buffer, time in
                subject?.send((buffer, time))
            }

            try audioEngine?.start()
        } catch {
//            self.subject = nil
            // TODO: handle
        }
    }

    func stopRecording() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: busIndex)
        audioEngine = nil
        // TODO: set audioEngine to nil, and maybe busIndex too?
        stopAudioSession()

    }


}
