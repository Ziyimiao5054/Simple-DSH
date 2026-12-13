<p align="center">
  <img src="docs/logo.svg" width="96" alt="SimpleDSH icon">
</p>

<h1 align="center">SimpleDSH</h1>

<p align="center"><a href="README.md">简体中文</a> · <b>English</b></p>

DeepSeek Harness on an Android phone. Flutter UI, the engine runs inside a PRoot
Linux environment, one APK to install.

- Android 8.0 and up
- Permissions: notifications, foreground service, file access; phone control
  also wants accessibility, and the privileged display wants Shizuku
- A model API key to start, DeepSeek or any compatible provider

<table>
<tr>
<td align="center"><img src="docs/logo.svg" width="230" alt="Home"><br/><sub>Home</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="Model menu"><br/><sub>Model &amp; effort</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="Session drawer"><br/><sub>Session drawer</sub></td>
<td align="center"><img src="docs/logo.svg" width="230" alt="Settings"><br/><sub>Settings</sub></td>
</tr>
</table>

Screenshots are not in yet; drop them into `docs/screenshots/` as `1-home.png`,
`2-model.png`, `3-drawer.png` and `4-settings.png`.

## What changed from dsh-go

A standalone rewrite of [dsh-go](https://github.com/ccch1mneyyy/dsh-Go): companion,
social and STT/TTS features are gone, only agent work remains, the original fake-glass
pages are replaced with real liquid glass, and performance was redone.

Removed: tavern, forum, community page, porch social, whale island, share codes,
desk pet, update check, the iOS and HarmonyOS targets, and the golden-image
tests.

Still in the tree: the dynamic island code (`ui/plugins/islands/`), theme packs
(`themes/theme_pack.dart`, picker already off), and the speech-call protocol the
UI no longer exposes.

## Interface

Visuals follow [FlClash](https://github.com/chen08209/FlClash): liquid glass with a
flat fallback, buttons that swell on press and stretch when dragged. Segmented
switches can be dragged. Every enumerated setting opens as a menu from its
current value; models are listed flat with the reasoning effort one level down. The
drawer no longer carries the "This phone · running" row, and the empty chat keeps the
greeting from dsh-go.

## Features

- Chat: streaming answers, foldable reasoning, tool calls, quoting, copying
- Attachments: images, audio and video, documents, workspace files
- Sessions: grouped by workspace, pin, archive, multi-select, full-text search
- Engine: bundled under PRoot, or a remote host; failures say why
- Phone control: accessibility reading and tapping, screenshots, app rules,
  do-not-disturb, Android shell, phone skills
- Also: scheduled tasks, plugins, skills, subagents, usage stats, built-in web UI

## Building

Flutter 3.50+, JDK 21+; SDK and NDK versions are in
`SimpleDSH/app/android/app/build.gradle.kts`.

```bash
cd SimpleDSH/app
flutter pub get
flutter analyze
flutter test

cd ..
bash tooling/build-apk.sh -f arm64 --no-companion
# SimpleDSH/app/build/app/outputs/flutter-apk/app-arm64-release.apk
```

The Linux runtime (Ubuntu rootfs, Node, proot) has to be assembled on an x86_64
Linux host into `SimpleDSH/runtime/out/arm64-v8a/`; those binaries stay out of
the repository.

## Known limitations

- The bundled engine no longer supports building an armv7a package (Node 24
  stopped shipping armv7l binaries).

## Contributing

If something breaks, open a GitHub issue. If you want to help, send a pull
request.

House rule: this project keeps its original intent. Please do not ask for
entertainment features in an issue, and do not send a PR that adds one.

## Credits

- [FlClash](https://github.com/chen08209/FlClash) — interface reference; its
  `prism_ui` (GPL-3.0) is vendored at `SimpleDSH/packages/prism_ui/`
- [dsh-go](https://github.com/ccch1mneyyy/dsh-Go) — the project this came from
- [DeepSeek Harness](https://github.com/deepseek-ai) — the engine
- Phase (MIT, by permission) — accessibility and the virtual display

## License

[AGPL-3.0](LICENSE). The vendored `prism_ui` is GPL-3.0; GPLv3 and AGPLv3 combine
under GPLv3 §13.

## Disclaimer

A personal project, not affiliated with DeepSeek. DeepSeek, DeepSeek Harness and dsh-go
belong to their respective owners.

---

Use it at your own risk.
