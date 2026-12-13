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
