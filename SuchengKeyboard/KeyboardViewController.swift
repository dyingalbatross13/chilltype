import SwiftUI
import UIKit

final class KeyboardViewController: UIInputViewController {
    private lazy var model = KeyboardModel(controller: self)

    override func viewDidLoad() {
        super.viewDidLoad()
        // Always dark, like Function: ignore the system appearance.
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = UIColor(white: 0.15, alpha: 1)
        let host = UIHostingController(rootView: KeyboardView(model: model))
        host.overrideUserInterfaceStyle = .dark
        host.view.backgroundColor = .clear
        addChild(host)
        view.addSubview(host.view)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Tweaks.reload()
        model.objectWillChange.send()
        model.insertPendingDictation()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        model.showGlobe = needsInputModeSwitchKey
    }
}

enum Mode { case chinese, english, symbols, emoji }

@MainActor
final class KeyboardModel: ObservableObject {
    static let table: [String: [String]] = {
        guard let url = Bundle(for: KeyboardViewController.self).url(forResource: "quick", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode([String: [String]].self, from: data) else { return [:] }
        return t
    }()

    weak var controller: UIInputViewController?
    @Published var mode: Mode = .chinese
    @Published var code = ""
    @Published var shift = false
    @Published var showGlobe = true

    init(controller: UIInputViewController) { self.controller = controller }

    var proxy: UITextDocumentProxy? { controller?.textDocumentProxy }
    /// Like Mac 速成: 1–2 letters list Chinese, then the typed letters as an English word;
    /// past 2 letters only the English word is offered, so 中英 mix without switching.
    var candidates: [String] {
        guard !code.isEmpty else { return [] }
        let chinese = code.count <= 2 ? Learn.rank(Self.table[code.lowercased()] ?? []) : []
        return chinese.isEmpty ? [code] : chinese + [code]
    }

    func letter(_ k: String) {
        lastSwipe = nil; swipeAlternatives = []; lastFix = nil; predictions = []
        switch mode {
        case .chinese:
            code += shift ? k.uppercased() : k
            shift = false
        default:
            proxy?.insertText(shift ? k.uppercased() : k)
            shift = false
        }
    }

    @Published var predictions: [String] = []
    /// Last Chinese character typed, for 聯想; nil after English, space or punctuation.
    private var lastChinese: String?

    func pick(_ s: String) {
        proxy?.insertText(s)
        code = ""
        if s.count == 1, let u = s.unicodeScalars.first, u.properties.isIdeographic {
            Learn.record(s, after: lastChinese)
            lastChinese = s
            predictions = Learn.predictions(after: s)
        } else {
            lastChinese = nil
            predictions = []
        }
    }

    func commitFirst() {
        if let c = candidates.first { pick(c) } else { code = "" }
    }

    func space() {
        guard !code.isEmpty else { proxy?.insertText(" "); lastChinese = nil; predictions = []; return }
        guard candidates.first == code else { commitFirst(); return }  // Chinese
        // English word: autocorrect, and learn from a word you deleted and retyped.
        let typed = code
        code = ""
        if let old = retyping, old.lowercased() != typed.lowercased() { Autocorrect.learn(old, means: typed) }
        retyping = nil
        if let fix = Autocorrect.correction(for: typed) {
            proxy?.insertText(fix + " ")
            lastFix = (typed, fix)
        } else {
            proxy?.insertText(typed + " ")
            lastWord = typed
        }
    }

    // MARK: Autocorrect memory

    /// The last autocorrection, while ⌫ can still undo it.
    private var lastFix: (typed: String, fix: String)?
    /// The last English word typed as-is, and the word being deleted to retype it.
    private var lastWord: String?
    private var retyping: String?

    func backspace() {
        if !code.isEmpty { code.removeLast(); return }
        let before = proxy?.documentContextBeforeInput ?? ""
        // ⌫ right after an autocorrection: put back what you typed and stop correcting it.
        if let f = lastFix, before.hasSuffix(f.fix + " ") {
            for _ in 0...f.fix.count { proxy?.deleteBackward() }
            proxy?.insertText(f.typed)
            Autocorrect.keep(f.typed)
            lastFix = nil
            return
        }
        // Deleting into the word you just typed: if you retype it differently, remember that.
        // ponytail: only the last word; a full edit history would catch fixes further back.
        if let w = lastWord, before.hasSuffix(w + " ") || before.hasSuffix(w) { retyping = w; lastWord = nil }
        lastFix = nil
        proxy?.deleteBackward()
    }

    func enter() {
        if !code.isEmpty { proxy?.insertText(code); code = "" }  // like Mac: Return types the raw letters
        else { proxy?.insertText("\n") }
    }

    func insert(_ s: String) {
        if !code.isEmpty { commitFirst() }
        proxy?.insertText(s)
        lastSwipe = nil; lastChinese = nil; predictions = []
    }

    func emoji(_ e: String) { insert(e); Emoji.used(e) }

    // MARK: Swipe (English mode)

    @Published var swipeAlternatives: [String] = []
    private var lastSwipe: String?

    func swipeEnded(points: [CGPoint], keys: [String: CGPoint], keyWidth: CGFloat) {
        let words = Swipe.decode(points: points, keys: keys, keyWidth: keyWidth)
        guard var word = words.first else { return }
        if !code.isEmpty { commitFirst() }
        if shift { word = word.prefix(1).uppercased() + word.dropFirst(); shift = false }
        let before = proxy?.documentContextBeforeInput ?? ""
        let needsSpace = !before.isEmpty && !before.hasSuffix(" ") && !before.hasSuffix("\n")
        proxy?.insertText((needsSpace ? " " : "") + word)
        lastSwipe = word
        swipeAlternatives = words
    }

    /// Swaps the word the last swipe typed for another candidate.
    func replaceSwipe(with word: String) {
        guard let last = lastSwipe else { return }
        for _ in last { proxy?.deleteBackward() }
        proxy?.insertText(word)
        lastSwipe = word
    }

    // MARK: Voice

    @Published var listening = false
    @Published var voiceText = ""
    @Published var voiceError: String?

    /// Voice runs in the 速成 app (the model is too big for a keyboard): open it to record,
    /// then the text it leaves in the App Group is typed when you come back.
    func toggleVoice() {
        guard hasFullAccess else { voiceError = "要喺設定開「完全取用」先用到語音"; return }
        voiceError = nil
        // Extensions cannot call UIApplication.open; walk the responder chain to the app (as Hex does).
        var r: UIResponder? = controller
        while let next = r {
            if let app = next as? UIApplication {
                app.perform(NSSelectorFromString("openURL:options:completionHandler:"),
                            with: URL(string: "sucheng://dictate")!, with: [:] as NSDictionary)
                return
            }
            r = next.next
        }
        voiceError = "開唔到速成 App"
    }

    /// Types text the app transcribed while you were away.
    func insertPendingDictation() {
        let group = UserDefaults(suiteName: "group.com.hn7c2b48mt.sucheng")
        guard let text = group?.string(forKey: "pendingDictation"), !text.isEmpty else { return }
        group?.removeObject(forKey: "pendingDictation")
        insert(text)
    }

    // MARK: Polish

    @Published var polishing = false

    func polish() {
        guard !polishing else { return }
        guard #available(iOS 26.0, *) else { voiceError = "Polish 要 iOS 26"; return }
        if !code.isEmpty { commitFirst() }
        // ponytail: the proxy only exposes text near the cursor (usually the current paragraph).
        let text = proxy?.documentContextBeforeInput ?? ""
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        polishing = true
        voiceError = nil
        Task {
            do {
                let polished = try await Polish.run(text)
                // Only replace if nothing was typed meanwhile.
                if proxy?.documentContextBeforeInput == text, !polished.isEmpty {
                    for _ in text { proxy?.deleteBackward() }
                    proxy?.insertText(polished)
                }
            } catch { voiceError = error.localizedDescription }
            polishing = false
        }
    }

    private var hasFullAccess: Bool { (controller as? KeyboardViewController)?.hasFullAccess ?? false }

    /// Like Mac 速成 Caps Lock: one tap = English (swipe on), tap again = back to 速成.
    /// ponytail: no capitals yet; add long-press ⇧ for Shift if needed.
    func tapShift() {
        if !code.isEmpty { commitFirst() }
        mode = mode == .english ? .chinese : .english
        shift = false
    }
}
