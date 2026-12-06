import Foundation

/// Learns how you type Chinese, on the phone only: which characters you pick (candidate order)
/// and which character you type after which (聯想 / next-character suggestions).
/// ponytail: learns from your own typing only; seed with a Hong Kong corpus for day-one 聯想.
@MainActor
enum Learn {
    private static let freqKey = "charFreq"
    private static let nextKey = "nextChar"
    private static var freq: [String: Int] = UserDefaults.standard.dictionary(forKey: freqKey) as? [String: Int] ?? [:]
    private static var next: [String: [String: Int]] = UserDefaults.standard.dictionary(forKey: nextKey) as? [String: [String: Int]] ?? [:]

    /// You typed `ch` right after `prev` (nil at the start or after English/space).
    static func record(_ ch: String, after prev: String?) {
        freq[ch, default: 0] += 1
        if let prev { next[prev, default: [:]][ch, default: 0] += 1 }
        UserDefaults.standard.set(freq, forKey: freqKey)
        UserDefaults.standard.set(next, forKey: nextKey)
    }

    /// Candidates you use most first; the rest keep the table's order.
    static func rank(_ chars: [String]) -> [String] {
        chars.enumerated()
            .sorted { (freq[$0.element] ?? 0, -$0.offset) > (freq[$1.element] ?? 0, -$1.offset) }
            .map(\.element)
    }

    /// What you usually type after `ch`.
    static func predictions(after ch: String) -> [String] {
        (next[ch] ?? [:]).sorted { $0.value > $1.value }.map(\.key)
    }
}
