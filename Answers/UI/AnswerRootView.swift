//
//  AnswerRootView.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/25/23.
//

import SwiftUI

struct AnswerView: View {
    @ObservedObject var viewModel: AnswerViewModel

    var showIsDetectedImg: some View {
        Image(systemName: viewModel.showIsDetectedImgName)
            .renderingMode(.template)
            .resizable()
            .foregroundColor(.brown)
            .aspectRatio(contentMode: .fit)
            .frame(width: 200)
    }

    var startStopAudioImg: some View {
        Image(systemName: viewModel.startStopSystemImgName)
            .renderingMode(.template)
            .resizable()
            .foregroundColor(.blue)
            .aspectRatio(contentMode: .fit)
            .frame(width: 120)
            .animation(nil, value: viewModel.startStopSystemImgName)
    }

    var body: some View {

            VStack {
                if viewModel.showIsDetectedImg {
                    showIsDetectedImg
                }

                Button {
                    viewModel.handleStartStopBtnTap()
                } label: {
                    startStopAudioImg
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.playSound(completion: { self.viewModel.uploadAudio() })
                } label: {
                    Image(systemName: "play.fill")
                }

            }
    }
}

struct AnswerView_Previews: PreviewProvider {
    static let viewModel = AnswerViewModel()

    static var previews: some View {
        AnswerView(viewModel: Self.viewModel)
        AnswerView(viewModel: Self.viewModel)
            .onAppear {
                Self.viewModel.showIsDetectedImg = true
            }
    }
}
