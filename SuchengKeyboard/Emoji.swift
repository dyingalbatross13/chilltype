import Foundation

/// Emoji from the system's own Unicode data (no bundled list), grouped by Unicode block.
enum Emoji {
    struct Category: Identifiable { let id: String; let icon: String; let items: [String] }

    private static func scan(_ ranges: [ClosedRange<UInt32>]) -> [String] {
        ranges.flatMap { $0 }.compactMap { v in
            guard let s = Unicode.Scalar(v), s.properties.isEmojiPresentation else { return nil }
            return String(s)
        }
    }

    // ponytail: block ranges approximate Apple's categories; no skin tones / ZWJ families.
    static let categories: [Category] = [
        Category(id: "smileys", icon: "face.smiling", items: scan([0x1F600...0x1F64F, 0x1F910...0x1F92F, 0x1F970...0x1F97F, 0x1F9D0...0x1F9DF])),
        Category(id: "people", icon: "hand.wave", items: scan([0x1F440...0x1F4AF, 0x1F930...0x1F94F, 0x1F9B0...0x1F9CF, 0x1FAF0...0x1FAFF])),
        Category(id: "nature", icon: "pawprint", items: scan([0x1F400...0x1F43F, 0x1F330...0x1F35F, 0x1F980...0x1F9AF, 0x1FAB0...0x1FABF])),
        Category(id: "food", icon: "fork.knife", items: scan([0x1F360...0x1F37F, 0x1F950...0x1F96F, 0x1FAD0...0x1FADF])),
        Category(id: "activity", icon: "soccerball", items: scan([0x1F380...0x1F3FF, 0x1F3C0...0x1F3FF, 0x1F94C...0x1F94F, 0x1FA70...0x1FA7F])),
        Category(id: "travel", icon: "car", items: scan([0x1F680...0x1F6FF, 0x1F300...0x1F32F])),
        Category(id: "objects", icon: "lightbulb", items: scan([0x1F4B0...0x1F4FF, 0x1F500...0x1F5FF, 0x1FA80...0x1FAAF])),
        Category(id: "symbols", icon: "heart", items: scan([0x2600...0x27BF, 0x1F7E0...0x1F7FF]) + ["❤️", "✅", "❌", "⭐️", "✨"]),
    ]

    private static let key = "recentEmoji"
    static var recents: [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }
    static func used(_ e: String) {
        var r = recents.filter { $0 != e }
        r.insert(e, at: 0)
        UserDefaults.standard.set(Array(r.prefix(32)), forKey: key)
    }
}
