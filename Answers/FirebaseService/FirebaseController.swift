//
//  FirebaseController.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/1/23.
//

import Foundation
import FirebaseCore
import FirebaseFirestore
import FirebaseStorage

class FirebaseController {
    let storage = Storage.storage()//.reference()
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

    let db = Firestore.firestore()
    var testDoc: DocumentReference?

    func setData() {
        testDoc = db.document("testData/test5")
        let classificationData: [String: Any] = [
            "timeRange": Date(timeIntervalSinceNow: -100),
            "classifications": ["identifier", "confidence"]
        ]
        testDoc?.setData([
            "date": Date(),
            "audio": Data(),
            "classificationData": classificationData
        ])
    }

    func fetchData() {
        db.document("testData/test2").getDocument(source: FirestoreSource.default, completion: { snapshot, error in
            print("got document, error: \(error?.localizedDescription)")
            print("snapshot exists: ", snapshot?.exists)

            let snapshotData = snapshot?.data()
            print("date: \(snapshotData?["date"]), audio: \(snapshotData?["audio"]), classificationData: \(snapshotData?["classificationData"]))")
        })
    }

    func deleteData() {
        db.document("testData/test").delete { error in
            print("error deleting document is: ", error)
        }
    }
}
