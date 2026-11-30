//
//  RecordButton.swift
//  engel
//

import SwiftUI

/// Glass record control shared by Home and Write. The symbol morphs between mic and stop,
/// pulses while recording, and the elapsed time counts up in place.
struct RecordButton: View {
    let state: RecordingState
    let action: () -> Void

    private var isRecording: Bool {
        if case .recording = state { return true }
        return false
    }

    private var isProcessing: Bool { state == .processing }

    private var title: String {
        switch state {
        case .recording(let seconds):
            return String(format: "%d:%02d", seconds / 60, seconds % 60)
        case .processing:
            return "Processing"
        default:
            return "Record"
        }
    }

    var body: some View {
        Button(action: action) {
            Label {
                Text(title)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            } icon: {
                if isProcessing {
                    ProgressView()
                } else {
                    Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.pulse, isActive: isRecording)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .tint(isRecording ? ThemeTokens.colors.red : nil)
        .disabled(isProcessing)
        .animation(.smooth, value: state)
        .accessibilityLabel(isRecording ? "Stop recording" : "Record a fragment")
    }
}
