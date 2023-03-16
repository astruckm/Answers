//
//  FirebaseController.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/1/23.
//

import Foundation
import FirebaseCore
import FirebaseStorage

class FirebaseController {
    let storage = Storage.storage()
    var audioFileFolderName: String

    init() {
        let dateStr = Date().formatted(date: .long, time: .omitted)
        self.audioFileFolderName = dateStr
    }

    func uploadAudioFile(at url: URL) async throws -> StorageMetadata {
        let data = try Data(contentsOf: url)
        let fileID = UUID()
        let fileRef = storage.reference(withPath: "\(audioFileFolderName)/\(fileID).caf")
        let uploadMetadata = StorageMetadata()
        uploadMetadata.contentType = "audio/caf"
        return try await fileRef.putDataAsync(data, metadata: uploadMetadata)
    }
}
