import CoreGraphics
import Foundation

/// Swipe decoder: candidates share the path's first and last key, then are scored by how
/// closely their letters sit along the path, in order. Common words get a small bonus.
enum Swipe {
    private static let raw: [String: String] = {
        guard let url = Bundle(for: KeyboardViewController.self).url(forResource: "words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return t
    }()
    private static let common: [String: Int] = {
        let list = (raw["_common"] ?? "").split(separator: " ").map(String.init)
        return Dictionary(list.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
    }()

    /// - points: drag path. - keys: letter -> key center. - keyWidth: for normalising distance.
    static func decode(points: [CGPoint], keys: [String: CGPoint], keyWidth: CGFloat) -> [String] {
        guard points.count > 1, keyWidth > 0, !keys.isEmpty else { return [] }
        func nearest(_ p: CGPoint) -> String {
            keys.min { $0.value.dist(p) < $1.value.dist(p) }!.key
        }
        let first = nearest(points.first!), last = nearest(points.last!)
        // Keys the path passes near, in order: a word's letters must be a subsequence of these.
        var passed: [String] = []
        for p in points {
            let k = nearest(p)
            if passed.last != k, keys[k]!.dist(p) < keyWidth * 0.75 { passed.append(k) }
        }
        let pool = (raw[first + last] ?? "").split(separator: " ")
        var scored: [(String, CGFloat)] = []
        for sub in pool {
            let w = String(sub)
            guard isSubsequence(w, of: passed) else { continue }
            var idx = 0, total: CGFloat = 0
            for ch in w {
                let c = keys[String(ch)]!
                var best = CGFloat.infinity, bestI = idx
                for i in idx..<points.count {
                    let d = points[i].dist(c)
                    if d < best { best = d; bestI = i }
                }
                total += best; idx = bestI
            }
            var score = total / keyWidth / CGFloat(w.count)
            // Unused path length means the word skips keys the finger went over.
            score += CGFloat(max(0, passed.count - w.count)) * 0.12
            if let rank = common[w] { score -= 0.6 - CGFloat(rank) * 0.001 }
            scored.append((w, score))
        }
        return scored.sorted { $0.1 < $1.1 }.prefix(6).map(\.0)
    }

    private static func isSubsequence(_ w: String, of keys: [String]) -> Bool {
        var i = 0
        var prev: Character? = nil
        for ch in w {
            if ch == prev { continue }  // doubled letters ("hello") need the key once
            prev = ch
            while i < keys.count, keys[i] != String(ch) { i += 1 }
            if i == keys.count { return false }
            i += 1
        }
        return true
    }
}

extension CGPoint {
    func dist(_ o: CGPoint) -> CGFloat { hypot(x - o.x, y - o.y) }
}
