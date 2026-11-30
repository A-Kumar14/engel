//
//  SDEntry.swift
//  engel
//

import Foundation
import SwiftData

@Model
final class SDEntry {
    var content: String
    var source: String
    var globe: String
    var aiConfidence: Double?
    var createdAt: Date
    var pointers: [String]
    // When true, this entry has not yet been auto-tagged by the backend.
    // Existing entries (created before auto-tagging) keep their manually-picked tags and default to false.
    var needsTagging: Bool
    // Embedding vector for semantic similarity. nil when backend was unreachable at save time.
    var embedding: [Float]?

    init(
        content: String,
        source: String,
        globe: GlobeType,
        aiConfidence: Double? = nil,
        pointers: [String] = [],
        needsTagging: Bool = false,
        createdAt: Date = Date()
    ) {
        self.content = content
        self.source = source
        self.globe = globe.rawValue
        self.aiConfidence = aiConfidence
        self.createdAt = createdAt
        self.pointers = pointers
        self.needsTagging = needsTagging
    }

    var globeType: GlobeType {
        get { GlobeType(rawValue: globe) ?? .unsorted }
        set { globe = newValue.rawValue }
    }
}
