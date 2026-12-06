import SwiftUI

private let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map { $0.map(String.init) }
private let radicals: [String: String] = [
    "q": "手", "w": "田", "e": "水", "r": "口", "t": "廿", "y": "卜", "u": "山", "i": "戈", "o": "人", "p": "心",
    "a": "日", "s": "尸", "d": "木", "f": "火", "g": "土", "h": "竹", "j": "十", "k": "大", "l": "中",
    "z": "重", "x": "難", "c": "金", "v": "女", "b": "月", "n": "弓", "m": "一",
]
private let symbolRows = [
    "1234567890".map(String.init),
    ["，", "。", "、", "？", "！", "：", "；", "「", "」", "…"],
    ["-", "/", "(", ")", "$", "&", "@", "\"", "'"],
]

/// Function-style dark palette. Always dark, whatever the system appearance.
enum Palette {
    static let background = Color(white: 0.15)
    static var key: Color { .white.opacity(Tweaks["keys.fillOpacity"]) }
    static let special = Color.clear  // Function's "transparent function keys"
    static let text = Color.white
    static let dim = Color.white.opacity(0.45)
}

/// A tweak value as a size.
func T(_ k: String) -> CGFloat { CGFloat(Tweaks[k]) }
/// Key and bar font, rounded like Function unless `type.rounded = off`.
func kfont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: Tweaks.on("type.rounded") ? .rounded : .default)
}

private struct KeyFrames: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

struct KeyboardView: View {
    @ObservedObject var model: KeyboardModel
    @State private var emojiCategory = "recent"

    var body: some View {
        VStack(spacing: 0) {
            topBar.frame(height: T("bar.height"))
            Spacer().frame(height: T("bar.gap"))
            switch model.mode {
            case .emoji: emojiGrid
            case .symbols: KeyPad(model: model, rows: symbolRows, swipe: false)
            default: KeyPad(model: model, rows: rows, swipe: true)
            }
            Spacer().frame(height: T("keyboard.rowGap"))
            bottomRow
        }
        .padding(.horizontal, T("keyboard.sideInset"))
        .padding(.top, T("keyboard.topInset"))
        .padding(.bottom, T("keyboard.bottomInset"))
        .background(Palette.background)
        .foregroundStyle(Palette.text)
        .environment(\.colorScheme, .dark)
    }

    // MARK: Top bar: polish ⚡︎ · candidates · voice

    private var topBar: some View {
        HStack(spacing: 6) {
            circle(model.polishing ? "ellipsis" : "bolt.fill") { model.polish() }
            middle.frame(maxWidth: .infinity)
            circle(model.listening ? "stop.fill" : "waveform") { model.toggleVoice() }
        }
    }

    private func circle(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(kfont(T("disc.glyphSize"), .medium))
                .foregroundStyle(Tweaks.on("disc.background") ? Palette.text : Palette.dim)
                .frame(width: T("disc.size"), height: T("disc.size"))
                .background(Tweaks.on("disc.background") ? Palette.key : .clear, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var middle: some View {
        if model.listening || !model.voiceText.isEmpty {
            Text(model.voiceText.isEmpty ? "講嘢啦…" : model.voiceText)
                .font(.system(size: 17)).foregroundStyle(Palette.dim)
                .lineLimit(1).truncationMode(.head)
        } else if let err = model.voiceError {
            Text(err).font(.footnote).foregroundStyle(.red).lineLimit(2)
        } else if !model.code.isEmpty {
            candidates
        } else if !model.swipeAlternatives.isEmpty {
            HStack {
                ForEach(model.swipeAlternatives.prefix(3), id: \.self) { w in
                    Button(w) { model.replaceSwipe(with: w) }
                        .buttonStyle(.plain).font(kfont(T("suggestions.size")))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        } else if !model.predictions.isEmpty {
            HStack(spacing: 0) {
                ForEach(model.predictions.prefix(6), id: \.self) { c in
                    Button(c) { model.pick(c) }
                        .buttonStyle(.plain).font(.system(size: T("candidates.size")))
                        .frame(maxWidth: .infinity, minHeight: 38)
                }
            }
        } else {
            Color.clear
        }
    }

    private var candidates: some View {
        HStack(spacing: 2) {
            Text(model.code.count <= 2 ? model.code.map { radicals[String($0).lowercased()] ?? "" }.joined() : model.code)
                .font(.system(size: 14, weight: .medium)).foregroundStyle(Palette.dim)
                .padding(.horizontal, 6)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(Array(model.candidates.prefix(60).enumerated()), id: \.offset) { i, c in
                        Button(c) { model.pick(c) }
                            .buttonStyle(.plain)
                            .font(.system(size: T("candidates.size")))
                            .frame(minWidth: 40, minHeight: 40)
                            .padding(.horizontal, 4)
                            .background(i == 0 ? Palette.key : .clear, in: Capsule())
                    }
                }
            }
            .noEdgeBlur()
        }
    }

    // MARK: Emoji

    /// iPhone-style: one sideways strip of all categories; tabs jump to a category.
    private var emojiGrid: some View {
        let sections = [Emoji.Category(id: "recent", icon: "clock", items: Emoji.recents)] + Emoji.categories
        return ScrollViewReader { proxy in
            VStack(spacing: 4) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(sections.filter { !$0.items.isEmpty }) { sec in
                            LazyHGrid(rows: Array(repeating: GridItem(.fixed(T("emoji.size") + 4), spacing: 4), count: 5), spacing: 4) {
                                ForEach(sec.items, id: \.self) { e in
                                    Button(e) { model.emoji(e) }.buttonStyle(.plain)
                                        .font(.system(size: T("emoji.size"))).frame(width: T("emoji.size") + 10)
                                }
                            }
                            .id(sec.id)
                        }
                    }
                }
                .noEdgeBlur()
                .frame(height: 3 * T("keyboard.rowHeight") + 2 * T("keyboard.rowGap") - 32)
                HStack {
                    ForEach(sections) { sec in
                        Button {
                            emojiCategory = sec.id
                            withAnimation { proxy.scrollTo(sec.id, anchor: .leading) }
                        } label: {
                            Image(systemName: sec.icon).font(.system(size: 16))
                                .foregroundStyle(emojiCategory == sec.id ? Palette.text : Palette.dim)
                                .frame(maxWidth: .infinity, minHeight: 28)
                        }
                        .buttonStyle(.plain)
                    }
                    Button { model.backspace() } label: { Image(systemName: "delete.left") }
                        .buttonStyle(.plain).frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: Bottom row: 123 · emoji · space · return

    private var bottomRow: some View {
        GeometryReader { g in
            let gap = T("keyboard.keyGap"), unit = (g.size.width - 9 * gap) / 10
            HStack(spacing: gap) {
                Key(title: model.mode == .symbols ? "ABC" : "123", special: true, width: unit * T("widths.123")) {
                    model.mode = model.mode == .symbols ? .chinese : .symbols
                }
                Key(systemImage: model.mode == .emoji ? "keyboard" : "face.smiling", special: true, width: unit * T("widths.emoji")) {
                    model.mode = model.mode == .emoji ? .chinese : .emoji
                }
                Key(title: "", special: false) { model.space() }
                Key(systemImage: "return", special: true, width: unit * T("widths.return")) { model.enter() }
            }
        }
        .frame(height: T("keyboard.rowHeight"))
    }
}

/// Letter/symbol keys as plain views under ONE drag gesture: a short touch types the key it
/// started on, a longer one is a swipe. Buttons fought the swipe and re-rendered every key.
private struct KeyPad: View {
    @ObservedObject var model: KeyboardModel
    let rows: [[String]]
    let swipe: Bool
    @State private var frames: [String: CGRect] = [:]
    @State private var path: [CGPoint] = []
    @State private var pressed: String?

    var body: some View {
        let gap = T("keyboard.keyGap"), rowH = T("keyboard.rowHeight"), rowGap = T("keyboard.rowGap")
        GeometryReader { g in
            let unit = (g.size.width - 9 * gap) / 10
            VStack(spacing: rowGap) {
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: gap) {
                        if r == 2 && swipe {
                            cap("shift", icon: model.mode == .english ? "capslock.fill" : model.shift ? "shift.fill" : "shift", special: true)
                                .frame(width: unit * T("widths.shift"))
                            Spacer(minLength: 0)
                        }
                        ForEach(rows[r], id: \.self) { k in
                            if swipe { cap(k).frame(width: unit) } else { cap(k) }
                        }
                        if r == 2 {
                            Spacer(minLength: 0)
                            cap("delete", icon: "delete.left", special: true).frame(width: unit * T("widths.shift"))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(height: 3 * rowH + 2 * rowGap)
        .coordinateSpace(name: "pad")
        .onPreferenceChange(KeyFrames.self) { frames = $0 }
        .contentShape(Rectangle())
        .gesture(touch)
        .overlay {
            Path { p in p.addLines(path) }
                .stroke(Color.white.opacity(0.35), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                .allowsHitTesting(false)
        }
    }

    private func cap(_ id: String, icon: String? = nil, special: Bool = false) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: T("keys.cornerRadius"), style: .continuous)
                .fill(pressed == id ? Color.white.opacity(Tweaks["keys.pressedOpacity"]) : special ? Palette.special : Palette.key)
            if let icon {
                Image(systemName: icon).font(kfont(T("symbols.size"), .medium))
            } else {
                Text(model.shift ? id.uppercased() : id)
                    .font(kfont(!swipe ? T("labels.numberSize") : model.shift ? T("labels.capitalSize") : T("labels.lowercaseSize")))
                    .offset(y: swipe ? (model.shift ? T("labels.capitalOffset") : T("labels.lowercaseOffset")) : 0)
                if model.mode == .chinese, let r = radicals[id] {
                    Text(r).font(.system(size: T("radicals.size"))).foregroundStyle(.white.opacity(Tweaks["radicals.opacity"]))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(.top, 3).padding(.trailing, 5)
                }
            }
        }
        .frame(height: T("keyboard.rowHeight"))
        .frame(maxWidth: .infinity)
        .background(GeometryReader { g in
            Color.clear.preference(key: KeyFrames.self, value: [id: g.frame(in: .named("pad"))])
        })
    }

    private func key(at p: CGPoint) -> String? {
        if let hit = frames.first(where: { $0.value.insetBy(dx: -4, dy: -6).contains(p) }) { return hit.key }
        return frames.min { $0.value.center.dist(p) < $1.value.center.dist(p) }?.key
    }

    private var touch: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("pad"))
            .onChanged { v in
                let moved = v.startLocation.dist(v.location)
                if path.isEmpty, moved < T("swipe.threshold") { pressed = key(at: v.startLocation); return }
                guard swipe, pressed != "shift", pressed != "delete" else { return }
                if path.isEmpty { path = [v.startLocation]; pressed = nil }
                path.append(v.location)
            }
            .onEnded { v in
                defer { path = []; pressed = nil }
                if path.count > 2 {
                    let letters = frames.filter { $0.key.count == 1 }.mapValues(\.center)
                    model.swipeEnded(points: path, keys: letters, keyWidth: frames["q"]?.width ?? 32)
                    return
                }
                guard let id = key(at: v.startLocation) else { return }
                switch id {
                case "shift": model.tapShift()
                case "delete": model.backspace()
                default: model.mode == .symbols ? model.insert(id) : model.letter(id)
                }
            }
    }
}

private struct Key: View {
    var title: String? = nil
    var systemImage: String? = nil
    var special = true
    var width: CGFloat? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let systemImage { Image(systemName: systemImage).font(kfont(T("symbols.size"), .medium)) }
                else { Text(title ?? "").font(kfont(T("labels.wordSize"))) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(special ? Palette.special : Palette.key,
                        in: RoundedRectangle(cornerRadius: T("keys.cornerRadius"), style: .continuous))
        }
        .buttonStyle(.plain)
        .frame(width: width)
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}

private extension View {
    /// iOS 26 blurs scroll edges by default, which smeared the candidate bar.
    @ViewBuilder func noEdgeBlur() -> some View {
        if #available(iOS 26.0, *) { scrollEdgeEffectHidden(true, for: .all) } else { self }
    }
}
