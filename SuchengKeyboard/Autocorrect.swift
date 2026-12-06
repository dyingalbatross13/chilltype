import UIKit

/// English autocorrect that learns from you, like Function:
/// - your own corrections ("teh" -> "the" you picked) win over the spell checker;
/// - undoing a correction (⌫ right after it) keeps that word as typed from then on.
/// Stored in this keyboard's UserDefaults, on the phone only.
@MainActor
enum Autocorrect {
    private static let mapKey = "learnedCorrections"   // [typed: wanted]
    private static let keepKey = "keepAsTyped"         // [typed]
    private static let checker = UITextChecker()
    private static var defaults: UserDefaults { .standard }

    static var learned: [String: String] { defaults.dictionary(forKey: mapKey) as? [String: String] ?? [:] }
    static var kept: Set<String> { Set(defaults.stringArray(forKey: keepKey) ?? []) }

    /// The word to type instead of `word`, or nil to leave it.
    static func correction(for word: String) -> String? {
        let key = word.lowercased()
        guard word.count > 1, word.allSatisfy(\.isLetter), !kept.contains(key) else { return nil }
        if let wanted = learned[key] { return matchCase(wanted, like: word) }
        let range = NSRange(location: 0, length: (word as NSString).length)
        let bad = checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0, wrap: false, language: "en_US")
        guard bad.location != NSNotFound,
              let guess = checker.guesses(forWordRange: range, in: word, language: "en_US")?.first,
              guess.lowercased() != key else { return nil }
        return guess
    }

    /// You picked `wanted` for `typed`: use it next time.
    static func learn(_ typed: String, means wanted: String) {
        let key = typed.lowercased()
        guard key != wanted.lowercased() else { return }
        var map = learned
        map[key] = wanted.lowercased()
        defaults.set(map, forKey: mapKey)
        defaults.set(Array(kept.subtracting([key])), forKey: keepKey)
    }

    /// You undid a correction: never correct `typed` again.
    static func keep(_ typed: String) {
        let key = typed.lowercased()
        var map = learned
        map[key] = nil
        defaults.set(map, forKey: mapKey)
        defaults.set(Array(kept.union([key])), forKey: keepKey)
        checker.ignoreWord(typed)
    }

    private static func matchCase(_ w: String, like typed: String) -> String {
        typed.first?.isUppercase == true ? w.prefix(1).uppercased() + w.dropFirst() : w
    }
}
