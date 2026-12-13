<p align="center">
  <img src="docs/logo.svg" width="96" alt="SimpleDSH icon">
</p>

<h1 align="center">SimpleDSH · DeepSeek Harness in your pocket</h1>

<p align="center"><a href="README.md">简体中文</a> · <b>English</b></p>

An Android app that ships DeepSeek Harness together with the Linux runtime it
needs: a Flutter UI, a Dart client, and an engine running under PRoot — one APK,
installed and ready.

- Target: Android phones and tablets (arm64-v8a verified on a real device); x64 for emulators only
- Minimum: Android 8.0 (`minSdk 26`)
- Permissions: notifications, foreground service, file access; phone control also needs accessibility and optionally Shizuku
- Requirement: a model API key (DeepSeek or any compatible provider)

<table>
<tr>
<td align="center"><img src="docs/logo.svg" width="230" alt="Home (screenshot pending)"><br/><sub>Home · pending</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="Model menu (screenshot pending)"><br/><sub>Model &amp; effort · pending</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="Session drawer (screenshot pending)"><br/><sub>Session drawer · pending</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="Settings (screenshot pending)"><br/><sub>Settings · pending</sub></td>
</tr>
</table>

## Differences from dsh-go

This repository is a rewrite of [dsh-go](https://github.com/ccch1mneyyy/dsh-Go):
the companion and social features, STT/TTS and the iOS/HarmonyOS targets are
gone, only agent capability remains, with a new UI and a second pass on
performance. Leftovers are listed too, not glossed over.

### Removed

| Feature | State |
|---|---|
| Tavern (酒馆) | Dart package and every entry point removed |
| Forum / community page | Pages and their entries in "all features" deleted |
| Porch social, 鲸屿 (Whale Isle), share codes | No files, no entry points |
| Desk pet | No render path left (a seam adapter remains, unused by the UI) |
| Update check | No page or entry point |
| iOS and HarmonyOS | `app/ios`, `app/ohos`, `tooling/ios`, `tooling/ohos` removed |
| UI tests and screenshots | `app/goldens`, `app/test/goldens` deleted |

### Leftovers (to be cleaned up)

`runtime/ios` (78 files) and `runtime/ohos` (328) are runtime scripts only and
unreferenced by the UI; the dynamic island (`ui/plugins/islands/*`), theme packs
(`themes/theme_pack.dart`), the speech-call entries, and 精简模式's logic in
`feature_catalog.dart` are still present.

### Optimised

- **One capture per frame**: glass no longer blurs per surface; the whole tree is
  captured once and every pane samples that texture. Only one `BackdropFilter`
  remains in `lib` (Skia fallback).
- **Drawer stops stuttering**: the full-screen drawer panel is no longer glass
  (`blurSigma: 0`), so sliding and scrolling no longer recapture the screen —
  that was the 10fps.
- **Settings cards cost nothing**: plain fills, no pane, no sampling, no shadow.
- **Segmented control**: the thumb is painted instead of being a glass pane, and
  dragging no longer calls `setState`.
- **Press physics**: growth is derived from the button's own side, the release
  waits for the lift to reach its snap, and buttons no longer wait 90ms in lists.
- **Refresh rate** stays at 120Hz instead of falling back to 60Hz when idle.
- **No extra layer** on enabled buttons (`Opacity` removed).

### UI

FlClash's visual language (liquid glass, flat fallback, hairline only, press and
drag stretch), draggable segmented pills, menus everywhere instead of pages or
sheets (language, text size, refresh rate, glass mode, startup mode, Linux proxy,
engine fields, new-chat preset and permission), a model menu listing models flat
with the effort level one level down, a drawer without the host status row, and
an empty state without the greeting line.

### Kept

Sessions and streaming, tool calls and permission approval, terminal and files,
phone control (accessibility overlay, Shizuku, Android shell, skills), remote
hosts, model and provider management, plugins, skills, subagents, schedules, the
web UI, and every other native DeepSeek Harness feature.

## Features

- **Chat**: streaming answers, foldable reasoning, tool calls and step details, quoting and copying.
- **Attachments**: images, audio/video, documents, workspace files.
- **Sessions**: grouped by workspace, pin/archive, multi-select move and delete, full-text search.
- **Model menu**: models are listed flat in the first level; the reasoning effort is a second level.
- **Engine**: bundled and running under PRoot, or connect to a remote host. Field forms follow the host's schema.
- **Phone control**: accessibility driven reading and tapping, screenshots, app rules, do-not-disturb (Shizuku), Android shell, phone skills.
- **Interface**: liquid glass with a flat fallback, press-and-drag stretch on buttons, draggable iOS-style segmented control, unified motion language.
- **Also**: scheduled tasks, plugins, skills, subagents, usage stats, and a built-in web UI.

## Usage

1. Install the APK and pick how to connect (bundled engine or remote host).
2. For the bundled engine, finish runtime initialisation, then add a model API key.
3. Pick a model and reasoning effort from the header capsule and start chatting.
4. Phone-control features need the accessibility permission granted in system settings; do-not-disturb also needs Shizuku.

## Compatibility

| Item | Notes |
|---|---|
| Verified device | arm64-v8a Android phone (Redmi K60 / HyperOS, 1440×3200 @120Hz) |
| Android | 8.0 and above |
| Distribution | Not Google Play (`targetSdk 28` is deliberate) |
| Other ABIs | x64 for emulator debugging only |

## Build

Requires Flutter 3.50+ (Dart SDK `^3.13.4`), JDK 21+, Android SDK and NDK.

```bash
cd SimpleDSH/app
flutter pub get
flutter analyze
flutter test

cd ..
bash tooling/build-apk.sh -f arm64 --no-companion
# app/build/app/outputs/flutter-apk/app-arm64-release.apk
```

The engine's Linux runtime bundle (Ubuntu rootfs + Node + proot) must be
assembled on x86_64 Linux into `runtime/out/arm64-v8a/`; those binaries are not
in this repository.

## Credits

- **UI reference: [FlClash](https://github.com/chen08209/FlClash)** — the visual
  language, liquid glass and press physics follow this project. Its `prism_ui`
  package (GPL-3.0) is vendored at `SimpleDSH/packages/prism_ui/`.
- **Original project: [dsh-go](https://github.com/ccch1mneyyy/dsh-Go)** — this
  repository is its slimmed-down Android-only rewrite.

## License

[AGPL-3.0](LICENSE). Vendored third-party code keeps its own license; see
`SimpleDSH/THIRD_PARTY_NOTICES.md`.

## Disclaimer

An independent project, not affiliated with or endorsed by DeepSeek.
