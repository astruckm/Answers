//
//  FirestoreController.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 3/1/23.
//

import Foundation
import FirebaseCore
import FirebaseFirestore

import SoundAnalysis

class FirestoreController {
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
