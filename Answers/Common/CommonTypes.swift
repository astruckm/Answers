//
//  CommonTypes.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/7/23.
//

import Foundation

protocol RingBuffer {
    associatedtype Element
    func add(_ audioTap: AudioTap)
}
