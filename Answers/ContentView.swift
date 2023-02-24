//
//  ContentView.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/24/23.
//

import SwiftUI

struct ContentView: View {
    @State private var isRunning: Bool = false
    
    var startStopAudioImg: some View {
        Image(systemName: isRunning ? "stop.circle" : "waveform.circle")
            .renderingMode(.template)
            .resizable()
            .foregroundColor(.blue)
            .aspectRatio(contentMode: .fit)
            .frame(width: 120)
    }

    var body: some View {
            Button {
                isRunning.toggle()
            } label: {
                startStopAudioImg
            }
            .buttonStyle(.plain)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
