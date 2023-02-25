//
//  AnswerRootView.swift
//  Answers
//
//  Created by Andrew Struck-Marcell on 2/25/23.
//

import SwiftUI

struct AnswerView: View {
    @ObservedObject var viewModel: AnswerViewModel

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
            Button {
                viewModel.handleStartStopBtnTap()
            } label: {
                startStopAudioImg
            }
            .buttonStyle(.plain)
    }
}

struct AnswerView_Previews: PreviewProvider {
    static var previews: some View {
        AnswerView(viewModel: AnswerViewModel())
    }
}
