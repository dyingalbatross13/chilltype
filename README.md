# 速成 Keyboard

iOS keyboard for Hong Kong typing: 速成 (Quick Cangjie) and English in one layout, like Mac 速成.
Dark, Function-style design. Everything runs on the phone.

- 速成: 1–2 letters list Chinese, ranked by common HK usage, then by what you pick.
- 中英夾雜: more than 2 letters, or a swipe, types English. Tap ⇧ for Caps Lock (English).
- Learns your characters and 聯想 (next character), and your English corrections.
- Emoji panel, numbers and symbols.
- Voice: Cantonese / 中英夾雜 with SenseVoice through sherpa-onnx, in the app
  (the model is too big for a keyboard). The model is downloaded at first setup.
- Tweaks: Advanced › Tweaks takes Function-style `key = value` lines.

## Build

```bash
brew install xcodegen
xcodegen generate
open Sucheng.xcodeproj
```

Set your own team and bundle IDs in `project.yml`.

## Data and licences

- `SuchengKeyboard/quick.json`: from Rime quick5 / cangjie5 tables, LGPL-3.0 (see `quick.LICENSE.txt`).
  Rebuild with `tools/build_dict.py`.
- `SuchengKeyboard/words.json`: from `/usr/share/dict/words`, rebuilt with `tools/build_words.py`.
- Voice model: SenseVoice (FunAudioLLM, FunASR Model License), Cantonese fine-tune WSYue-ASR,
  run with sherpa-onnx (Apache-2.0). Not stored in this repo.
