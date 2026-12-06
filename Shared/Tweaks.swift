import Foundation

/// Function-style developer tweaks: `key = value` lines, same names as Function where they mean
/// the same thing, so a Function tweaks export can be pasted in. Shared by the app and keyboard
/// through the App Group. Portrait and dark only: `@landscape` / `@light` lines are ignored.
/// ponytail: numbers and on/off only; colours, easing names and animation keys are skipped.
enum Tweaks {
    /// Defaults = Function 1.4.0 values on iPhone, plus 速成-only keys.
    static let defaults: [String: Double] = [
        "bar.height": 36, "bar.gap": 11,
        "disc.size": 36, "disc.glyphSize": 16, "disc.background": 1,
        "suggestions.size": 17, "candidates.size": 21,
        "keyboard.topInset": 7, "keyboard.bottomInset": 7, "keyboard.rowHeight": 56,
        "keyboard.rowGap": 11, "keyboard.keyGap": 6, "keyboard.sideInset": 6.67,
        "widths.shift": 1.305, "widths.123": 1.25, "widths.emoji": 1, "widths.return": 2.5,
        "keys.cornerRadius": 8.12, "keys.fillOpacity": 0.17, "keys.pressedOpacity": 0.45,
        "labels.lowercaseSize": 25, "labels.capitalSize": 21, "labels.lowercaseOffset": -2.33,
        "labels.capitalOffset": -1, "labels.wordSize": 18, "labels.numberSize": 22, "symbols.size": 19, "type.rounded": 1,
        "radicals.size": 11, "radicals.opacity": 0.45,
        "swipe.threshold": 24, "emoji.size": 30,
    ]

    private static let store = UserDefaults(suiteName: "group.com.hn7c2b48mt.sucheng") ?? .standard
    private static let key = "tweaks"
    private(set) static var values = load()

    static func reload() { values = load() }
    static subscript(_ k: String) -> Double { values[k] ?? defaults[k] ?? 0 }
    static func on(_ k: String) -> Bool { self[k] != 0 }

    private static func load() -> [String: Double] {
        defaults.merging(store.dictionary(forKey: key) as? [String: Double] ?? [:]) { $1 }
    }

    /// Reads a tweaks export. Returns how many known keys were set.
    @discardableResult static func apply(_ text: String) -> Int {
        let parsed = parse(text).filter { defaults[$0.key] != nil }
        var saved = store.dictionary(forKey: key) as? [String: Double] ?? [:]
        saved.merge(parsed) { $1 }
        store.set(saved, forKey: key)
        reload()
        return parsed.count
    }

    static func reset() { store.removeObject(forKey: key); reload() }

    static var text: String {
        "# 速成 tweaks (portrait, dark)\n" + values.keys.sorted().map { k in
            let v = values[k]!
            return "\(k) = " + (v == v.rounded() ? String(Int(v)) : String(v))
        }.joined(separator: "\n")
    }

    static func parse(_ text: String) -> [String: Double] {
        var out: [String: Double] = [:]
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.hasPrefix("#"), let eq = line.firstIndex(of: "=") else { continue }
            var k = line[..<eq].trimmingCharacters(in: .whitespaces)
            let v = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)
            if k.hasSuffix("@landscape") || k.hasSuffix("@light") { continue }
            for s in ["@portrait", "@dark"] where k.hasSuffix(s) { k.removeLast(s.count) }
            switch v {
            case "on": out[k] = 1
            case "off": out[k] = 0
            default: if let d = Double(v) { out[k] = d }
            }
        }
        return out
    }
}

#if DEBUG
/// Self-check: Function lines parse, landscape and colours are dropped.
enum TweaksCheck {
    static func run() {
        let p = Tweaks.parse("# x\nkeyboard.rowHeight@portrait = 56\nkeyboard.rowHeight@landscape = 40\ndisc.background = on\ncolors.returnKey@dark = #0091FFFF")
        assert(p == ["keyboard.rowHeight": 56, "disc.background": 1], "\(p)")
    }
}
#endif
