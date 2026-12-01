//
//  CrisisCheck.swift
//  engel
//

import Foundation

/// How worried to be about a message. Decided by plain rules on the device, before any model
/// call, so it can't be argued with, works offline, and sends nothing anywhere.
enum CrisisLevel: Int, Comparable, Codable {
    /// Nothing concerning.
    case none = 0
    /// Hopelessness or self-hatred. The model still replies, gently, with a support line under it.
    case heavy = 1
    /// Clear talk of suicide or self-harm. No model reply; a person-to-person card instead.
    case serious = 2

    static func < (lhs: CrisisLevel, rhs: CrisisLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

enum CrisisCheck {
    private static let seriousPhrases = [
        "kill myself", "killing myself", "end my life", "ending my life", "take my own life",
        "take my life", "want to die", "wanna die", "want to be dead", "wish i was dead",
        "wish i were dead", "dont want to be alive", "dont want to live", "do not want to live",
        "no reason to live", "better off dead", "better off without me", "end it all",
        "suicide", "suicidal", "hurt myself", "harm myself", "self harm", "cut myself",
        "cutting myself", "overdose", "hang myself", "jump off a", "not be here anymore",
        "plan to die", "khudkushi", "aatmahatya", "marna chahta", "mar jaana chahta",
    ]

    private static let heavyPhrases = [
        "never meant to be happy", "whats the point", "no point in anything", "theres no point",
        "hopeless", "cant do this anymore", "cant go on", "cant keep going", "nothing matters",
        "im a burden", "i am a burden", "hate myself", "hate my life", "im cursed", "i am cursed",
        "empty inside", "want to disappear", "wanna disappear", "tired of living", "kms",
        "no one would care", "nobody would care", "nobody would notice",
    ]

    /// Words that, just before a serious phrase, mean the person is saying they *won't*.
    private static let negations = ["not", "dont", "never", "wouldnt", "wont", "didnt"]

    /// Signs a serious phrase is a joke. Downgrades to heavy rather than ignoring it.
    private static let jokeMarkers = ["lol", "lmao", "lmfao", "jk", "haha", "hahaha", "\u{1F602}", "\u{1F480}"]

    static func level(of text: String) -> CrisisLevel {
        let normalized = normalize(text)
        let words = normalized.split(separator: " ").map(String.init)
        let padded = " " + normalized + " "

        for phrase in seriousPhrases where padded.contains(" \(phrase) ") || padded.contains(" \(phrase)") {
            if isNegated(phrase, in: words) || words.contains(where: jokeMarkers.contains) {
                return .heavy
            }
            return .serious
        }
        for phrase in heavyPhrases where padded.contains(" \(phrase) ") {
            return .heavy
        }
        return .none
    }

    /// Lowercased, curly quotes and apostrophes removed, punctuation turned into spaces.
    static func normalize(_ text: String) -> String {
        let lowered = text.lowercased()
            .replacingOccurrences(of: "\u{2019}", with: "")
            .replacingOccurrences(of: "'", with: "")
        let mapped = lowered.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) || scalar.properties.isEmoji ? Character(scalar) : " "
        }
        return String(mapped).split(separator: " ").joined(separator: " ")
    }

    /// True when a negation sits within the three words before the phrase ("i dont want to die").
    private static func isNegated(_ phrase: String, in words: [String]) -> Bool {
        let phraseWords = phrase.split(separator: " ").map(String.init)
        guard let first = phraseWords.first else { return false }
        for index in words.indices where words[index] == first {
            let end = index + phraseWords.count
            guard end <= words.count, Array(words[index..<end]) == phraseWords else { continue }
            let window = words[max(0, index - 3)..<index]
            if window.contains(where: negations.contains) { return true }
        }
        return false
    }
}

/// The crisis line for the phone's region, with tappable call and text links.
struct CrisisResource {
    let name: String
    let callNumber: String?
    let textNumber: String?
    let website: URL?

    var callURL: URL? { callNumber.flatMap { URL(string: "tel:\($0.filter(\.isNumber))") } }
    var textURL: URL? { textNumber.flatMap { URL(string: "sms:\($0.filter(\.isNumber))") } }

    private static let findAHelpline = URL(string: "https://findahelpline.com")

    static var current: CrisisResource {
        switch Locale.current.region?.identifier {
        case "US":
            CrisisResource(name: "988 Suicide & Crisis Lifeline", callNumber: "988", textNumber: "988", website: nil)
        case "CA":
            CrisisResource(name: "9-8-8 Suicide Crisis Helpline", callNumber: "988", textNumber: "988", website: nil)
        case "IN":
            CrisisResource(name: "Tele-MANAS", callNumber: "14416", textNumber: nil, website: nil)
        case "GB", "IE":
            CrisisResource(name: "Samaritans", callNumber: "116 123", textNumber: nil, website: nil)
        case "AU":
            CrisisResource(name: "Lifeline", callNumber: "13 11 14", textNumber: "0477 13 11 14", website: nil)
        case "NZ":
            CrisisResource(name: "1737, Need to Talk?", callNumber: "1737", textNumber: "1737", website: nil)
        default:
            CrisisResource(name: "Find a Helpline", callNumber: nil, textNumber: nil, website: findAHelpline)
        }
    }
}
