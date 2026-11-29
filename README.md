# Golem

A prompt-first Android chat app where every new chat gets its own small golem. Everything runs on the phone: chats are stored locally and the Qwen3 model is downloaded once, then used offline.

## What it does

- Fresh launch and every new chat create a new golem with a unique body, colour and temperament.
- Old chats keep the golem they were created with.
- The golem is drawn in code, with a soft body and two filled eyes. No emoji and no image assets.
- Empty chats show the golem at the bottom. It hides while you type, appears at the top while replying, then sits beside the reply.
- Sidebar with history and search, plus settings for theme and motion.
- Pure white or pure black backgrounds that follow the device theme.

## Model

- `qwen3-0.6b/dynamic-int4` from `flutter_edge_ai_litertlm`
- About 345 MB, installed on first launch
- CPU backend, 2048-token context, 512-token replies, thinking off

## Development

Requires Flutter 3.50.1.

```bash
flutter pub get
flutter analyze
flutter test
```

Android builds are produced by GitHub Actions in `.github/workflows/android.yml`. The workflow runs analysis and tests, decodes the release signing key from repository secrets, builds a signed `arm64-v8a` APK, and uploads it as an artifact. Tags beginning with `v` also publish a GitHub release.

## Signing

The release keystore is not committed. Four repository secrets are required:

- `KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_PASSWORD`

Keep these safe. Losing them means future updates can no longer replace the same app on a phone.
