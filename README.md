# SpeechToPrompt

Speech-to-Prompt is a macOS-native utility that turns spoken stream-of-consciousness into a polished prompt for AI tools.

## Current Scaffold

This repo now contains:

- a native SwiftUI menubar app shell
- a review/composer window
- settings for permissions, default mode, and correction dictionary
- frontmost-app detection for target-aware behavior
- deterministic `Cleanup` and `Structured` rewrite modes
- menu-driven local audio recording
- on-device transcription via Apple's Speech framework
- a default global shortcut for record/stop: `Option+Space`
- clipboard and accessibility-based paste plumbing
- service protocols for audio capture, transcription, hotkeys, and rewrite backends

The next likely upgrade is swapping the first-pass Apple speech recognizer for WhisperKit once we want more control over model quality and packaging.

## Project Layout

```text
Sources/SpeechToPromptApp/
  App/
  Features/
  Models/
  Services/
  Support/
docs/
```

## Run Notes

This project is scaffolded as a Swift Package so we can iterate on the architecture immediately.

To turn it into a fully packaged macOS app in Xcode, the machine should have full Xcode selected instead of Command Line Tools only:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

Then you can open the package in Xcode and run the `SpeechToPrompt` executable target.

## Product Spec

The working v1 product spec lives in [docs/v1-spec.md](docs/v1-spec.md).

## Testing

Use [docs/testing-guide.md](docs/testing-guide.md) for the current manual and automated testing loop.
