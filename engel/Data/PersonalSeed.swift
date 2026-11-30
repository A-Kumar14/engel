//
//  PersonalSeed.swift
//  engel
//

import Foundation
import SwiftData

#if DEBUG
/// Loads personal test data from `Data/Private/personal-seed.json` when that file exists locally.
/// The folder is gitignored and Release builds exclude the file, so this only ever runs on
/// the developer's own Debug builds. Without the file, Settings falls back to generic samples.
enum PersonalSeed {
    private struct SeedFile: Decodable {
        let entries: [Seed]
    }

    private struct Seed: Decodable {
        let createdAt: Date
        let globe: String
        let pointers: [String]
        let content: String
        let source: String
    }

    static var isAvailable: Bool { url != nil }

    private static var url: URL? {
        Bundle.main.url(forResource: "personal-seed", withExtension: "json")
    }

    /// Inserts every seed entry. Returns the number inserted, or nil when there's no seed file.
    @discardableResult
    static func load(into context: ModelContext) -> Int? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let file = try? decoder.decode(SeedFile.self, from: data) else { return nil }

        for seed in file.entries {
            context.insert(SDEntry(
                content: seed.content,
                source: seed.source,
                globe: GlobeType(rawValue: seed.globe) ?? .unsorted,
                pointers: seed.pointers,
                createdAt: seed.createdAt
            ))
        }
        return file.entries.count
    }
}
#endif
