import AVFAudio
import SwiftUI

@main
struct SuchengApp: App {
    @State private var text = ""
    @StateObject private var dictation = Dictation()

    init() {
        #if DEBUG
        TweaksCheck.run()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Form {
                    Section("啟用鍵盤") {
                        Text("設定 › 一般 › 鍵盤 › 鍵盤 › 新增鍵盤… › 速成，再開「允許完全取用」")
                        Button("打開設定") {
                            UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
                        }
                    }
                    Section("語音（廣東話・中英夾雜，全部喺本機）") {
                        if dictation.ready {
                            Label("語音 model 已裝好", systemImage: "checkmark.circle")
                        } else if dictation.downloading {
                            HStack { ProgressView(); Text("下載緊（約 230MB）…") }
                        } else {
                            Button("下載語音 model（約 230MB，建議用 Wi-Fi）") { Task { await dictation.download() } }
                        }
                        Button("允許麥克風") { AVAudioApplication.requestRecordPermission { _ in } }
                        if dictation.ready { recorder }
                        if let e = dictation.error { Text(e).foregroundStyle(.red) }
                    }
                    Section("Advanced") {
                        NavigationLink("Tweaks") { TweaksView() }
                    }
                    Section("試打") {
                        TextField("喺度試下", text: $text, axis: .vertical)
                    }
                    Section {
                        Text("語音辨識：SenseVoice（FunAudioLLM / 阿里巴巴，FunASR Model License），廣東話微調版 WSYue-ASR，經 sherpa-onnx 運行。速成碼表：Rime quick5（LGPL-3.0）。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("速成")
            }
            .preferredColorScheme(.dark)
            // The keyboard's voice key opens sucheng://dictate: start recording straight away.
            .onOpenURL { url in if url.host == "dictate" { dictation.start() } }
        }
    }

    @ViewBuilder private var recorder: some View {
        Button {
            dictation.recording ? dictation.stop() : dictation.start()
        } label: {
            Label(dictation.recording ? "停（講完）" : "開始講嘢",
                  systemImage: dictation.recording ? "stop.circle.fill" : "mic.circle.fill")
                .font(.title3)
        }
        if !dictation.text.isEmpty {
            Text(dictation.text)
            Text("撳左上角「◀」返去，鍵盤會自動打出嚟。").font(.footnote).foregroundStyle(.secondary)
        }
    }
}

/// Function-style tweaks: edit `key = value` lines, paste an export, copy, or reset.
/// The keyboard picks changes up the next time it appears.
struct TweaksView: View {
    @State private var text = Tweaks.text
    @State private var note = ""

    var body: some View {
        Form {
            Section {
                Button("Paste from Clipboard") { load(UIPasteboard.general.string ?? "") }
                Button("Copy") { UIPasteboard.general.string = Tweaks.text; note = "已複製" }
                Button("Reset to defaults", role: .destructive) { Tweaks.reset(); text = Tweaks.text; note = "已還原" }
            } footer: { Text(note) }
            Section {
                TextEditor(text: $text)
                    .font(.system(.footnote, design: .monospaced))
                    .frame(minHeight: 420)
                Button("Apply") { load(text) }
            } footer: {
                Text("同 Function 一樣嘅 key 名，例如 keyboard.rowHeight = 56。淨係用直向同 dark；顏色同動畫嘅 key 會略過。改完收埋鍵盤再叫出嚟就生效。")
            }
        }
        .navigationTitle("Tweaks")
    }

    private func load(_ input: String) {
        let n = Tweaks.apply(input)
        text = Tweaks.text
        note = "套用咗 \(n) 個"
    }
}
