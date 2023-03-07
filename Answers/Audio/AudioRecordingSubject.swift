//
//  AudioRecordingSubject.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/7/23.
//

import Foundation
import Combine

class AudioRecordingSubject<Output, Failure: Error>: Subject {
    var wrappedSubject: (PassthroughSubject<Output, Failure>)
    let audioTapsBuffer: AudioTapBuffer

    init(wrappedSubject: PassthroughSubject<Output, Failure>, audioTapsBuffer: AudioTapBuffer) {
        self.wrappedSubject = wrappedSubject
        self.audioTapsBuffer = audioTapsBuffer
    }

    func send(_ value: Output) {
        if let audioTap = value as? AudioTap {
            audioTapsBuffer.add(audioTap)
        }
        wrappedSubject.send(value)
    }

    func send(completion: Subscribers.Completion<Failure>) {
        wrappedSubject.send(completion: completion)
    }

    func send(subscription: Subscription) {
        wrappedSubject.send(subscription: subscription)
    }

    func receive<S>(subscriber: S) where S : Subscriber, Failure == S.Failure, Output == S.Input {
        wrappedSubject.subscribe(subscriber)
    }

}
