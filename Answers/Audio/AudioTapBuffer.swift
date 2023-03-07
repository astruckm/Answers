//
//  AudioTapBuffer.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/7/23.
//

import Foundation
import AVFoundation

class AudioTapBuffer: RingBuffer {
    typealias Element = AudioTap

    let totalAudioTimeCanStore: TimeInterval
    let bufferDuration: TimeInterval
    var backingArray: [AudioTap?]
    var maxNumBuffers: Int { backingArray.count }
    var lastInsertedIndex = 0
    var count: Int = 0

    public init(bufferSize: AVAudioFrameCount, format: AVAudioFormat, totalAudioTimeCanStore: TimeInterval = 10) {
        self.totalAudioTimeCanStore = totalAudioTimeCanStore
        let theoreticalBufferDuration: TimeInterval = Double(bufferSize) / format.sampleRate
        let actualBufferDuration: TimeInterval = max(theoreticalBufferDuration, 0.1) // 0.1 is minimum size system lets audio engine create
        self.bufferDuration = actualBufferDuration

        let maxNumBuffers: Int = max(2, Int(totalAudioTimeCanStore / actualBufferDuration))
        backingArray = Array(repeating: nil, count: maxNumBuffers)
    }

    public func add(_ audioTap: AudioTap) {
        lastInsertedIndex = (lastInsertedIndex + 1) % maxNumBuffers
        backingArray[lastInsertedIndex] = audioTap
        if count > maxNumBuffers {
            count += 1
        }
    }

    public func getBuffers(around sampleTime: CMTime, for totalTime: TimeInterval) -> [AudioTap] {
        // 1. get highest possible number of buffers
        let desiredNumBuffers = Int(ceil(totalTime / bufferDuration))
        let possibleNumBuffers = min(desiredNumBuffers, count)

        // early return if desired number of buffers is greater or equal to available buffer
        if (possibleNumBuffers >= count) && (count > 0) {
            let fromInsertionIdx = Array(backingArray
                .lazy
                .dropFirst(lastInsertedIndex))
                .compactMap { $0 }
            let toInsertionIdx = Array(backingArray
                .lazy
                .dropLast(maxNumBuffers - lastInsertedIndex))
                .compactMap { $0 }
            return fromInsertionIdx + toInsertionIdx // backingArray[0..<count].compactMap { $0 }
        }

        // 2. binary search to find nearest one
        let audioTime = sampleTime.value
        let closestBufferIdx = findClosestBufferIndex(to: audioTime)

        // 3. get all buffers surrounding found one to encompass totalTime (err on the side of going just over totalTime. if there are not enough buffers on either side, return as many as possible, keeping buffer found in 1. as the "center" from which possibleNumBuffers / 2 are drawn)
        return getBuffers(startingIndex: closestBufferIdx, possibleNumBuffers: possibleNumBuffers)
    }

    // Perform a binary search on backingArray to find the index matching sampleTime or the lesser of 2 indices surrounding sampleTime.
    func findClosestBufferIndex(to sampleTime: Int64) -> Int {
        // Indices relative to lastInsertedIndex
        var left = 0
        var right = maxNumBuffers - 1

        while left < right {
            let mid = ((right - left) / 2) + left
            let actualMid = actualIndex(of: mid)
            guard let midValueSampleTime = backingArray[actualMid]?.time.sampleTime else {
                left += 1
                right -= 1
                continue
            }

            if midValueSampleTime > sampleTime {
                right = mid
            } else if midValueSampleTime < sampleTime {
                left = mid
            } else {
                return actualMid
            }
        }

        return actualIndex(of: right)
    }

    func getBuffers(startingIndex: Int, possibleNumBuffers: Int) -> [AudioTap] {
        guard startingIndex >= 0 && startingIndex < backingArray.count else { return [] }
        guard let startingBuffer = backingArray[startingIndex] else { return [] }
        guard possibleNumBuffers > 1 else { return [startingBuffer] }

        var remainingBuffersToAdd = possibleNumBuffers - 1
        var leftIndex = startingIndex
        var rightIndex = startingIndex

        while remainingBuffersToAdd > 0 {
            // go right first
            let newRightIndex = (rightIndex + 1) % maxNumBuffers
            if backingArray[newRightIndex] != nil, newRightIndex != lastInsertedIndex {
                rightIndex = newRightIndex
                remainingBuffersToAdd -= 1
            }

            guard remainingBuffersToAdd > 0 else { break }

            let newLeftIndex = (leftIndex - 1 + maxNumBuffers) % maxNumBuffers
            if backingArray[newLeftIndex] != nil, newLeftIndex != lastInsertedIndex {
                leftIndex = newLeftIndex
                remainingBuffersToAdd -= 1
            }
        }

        return backingArray
            .lazy
            .dropFirst(leftIndex)
            .dropLast(maxNumBuffers - rightIndex)
            .compactMap { $0 }
    }

    // Index relative to the insertionIndex (i.e. insertionIndex being treated as index 0)
    func relativeIndex(of actualIndex: Int) -> Int {
        return (actualIndex - lastInsertedIndex + maxNumBuffers) % maxNumBuffers
    }

    // The actual index in the backingArray of a relative index
    func actualIndex(of relativeIndex: Int) -> Int {
        return (relativeIndex + lastInsertedIndex) % maxNumBuffers
    }
}
