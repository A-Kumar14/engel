//
//  OnDeviceTranscriber.swift
//  engel
//

import AVFoundation
import Foundation
import Speech

/// Transcribes a recorded fragment on the device with SpeechAnalyzer. Audio never leaves the phone.
/// Uses SpeechTranscriber where the hardware supports it and falls back to DictationTranscriber.
enum OnDeviceTranscriber {
    enum TranscriptionError: LocalizedError {
        case unsupportedLanguage
        case nothingHeard

        var errorDescription: String? {
            switch self {
            case .unsupportedLanguage: "Transcription isn\u{2019}t available for your language yet."
            case .nothingHeard: "Didn\u{2019}t catch anything. Try again a little closer to the mic."
            }
        }
    }

    /// Runs off the main actor; the first call may download the language model.
    @concurrent
    static func transcribe(fileURL: URL) async throws -> String {
        let file = try AVAudioFile(forReading: fileURL)
        let text: String

        if SpeechTranscriber.isAvailable,
           let locale = await SpeechTranscriber.supportedLocale(equivalentTo: .current) {
            let transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
            try await installAssetsIfNeeded(for: [transcriber])
            async let collected = transcriber.results.reduce(into: "") { text, result in
                text += String(result.text.characters)
            }
            try await analyze(file, modules: [transcriber])
            text = try await collected
        } else if let locale = await DictationTranscriber.supportedLocale(equivalentTo: .current) {
            let transcriber = DictationTranscriber(locale: locale, preset: .longDictation)
            try await installAssetsIfNeeded(for: [transcriber])
            async let collected = transcriber.results.reduce(into: "") { text, result in
                text += String(result.text.characters)
            }
            try await analyze(file, modules: [transcriber])
            text = try await collected
        } else {
            throw TranscriptionError.unsupportedLanguage
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TranscriptionError.nothingHeard }
        return trimmed
    }

    private static func analyze(_ file: AVAudioFile, modules: [any SpeechModule]) async throws {
        let analyzer = SpeechAnalyzer(modules: modules)
        if let lastSample = try await analyzer.analyzeSequence(from: file) {
            try await analyzer.finalizeAndFinish(through: lastSample)
        } else {
            await analyzer.cancelAndFinishNow()
        }
    }

    private static func installAssetsIfNeeded(for modules: [any SpeechModule]) async throws {
        if let request = try await AssetInventory.assetInstallationRequest(supporting: modules) {
            try await request.downloadAndInstall()
        }
    }
}
