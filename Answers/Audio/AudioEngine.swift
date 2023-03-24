//
//  AudioEngine.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import Foundation
import AVFoundation
import Combine


class AudioEngine: AudioEngineProtocol {
    let session = AVAudioSession.sharedInstance()
    var audioEngine: AVAudioEngine?
    let bufferSize: AVAudioFrameCount
    var audioFormat: AVAudioFormat
    var recordedAudioFile1: AVAudioFile? { recorder.recordedAudioFile1 }
    var recordedAudioFile2: AVAudioFile? { recorder.recordedAudioFile2 }
    var subject: PassthroughSubject<AudioTap, AudioEngineError>
    let recorder: AudioRecorder
    let player = AVAudioPlayerNode()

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
        setupAudio()
    }

    func setupAudio() {
        try? startAudioSession()

        guard let fileURL = Bundle.main.url(forResource: "Chord1", withExtension: "m4a") else { return }
        guard let audioFile = try? AVAudioFile(forReading: fileURL) else { return }
        audioEngine?.attach(player)
        audioEngine?.connect(player, to: audioEngine!.mainMixerNode, format: audioFile.processingFormat)
    
    }

    func play(fileURL: URL, completion: @escaping () -> Void) {
        if player.isPlaying {
            player.stop()
        }

        guard let audioFile = try? AVAudioFile(forReading: fileURL) else { return }
        player.scheduleFile(audioFile, at: nil) {
            print("audioFile completed playing")
            completion()
            try! self.recorder.startRecording()
        }

        recorder.stopRecording()

        if !(audioEngine?.isRunning ?? false) {
            try! audioEngine?.start()
        }

        player.play()
    }

    private func startAudioSession() throws {
        try stopAudioSession()
        do {
            try session.setCategory(.multiRoute,
                                    mode: .default,
                                    options: [/*.allowAirPlay, .allowBluetooth, .allowBluetoothA2DP*/])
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
        //            try ensureMicrophoneAccess() // TODO: maybe call this before calling function?
        try audioEngine?.start()
        try recorder.startRecording()
    }

    public func stopRecording() {
        audioEngine?.stop()
        recorder.stopRecording()
    }

}
