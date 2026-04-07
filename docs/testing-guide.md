# Testing Guide

## Current Goal

At this stage, the most important thing is proving the loop is fast, predictable, and trustworthy:

1. start recording
2. stop recording
3. transcribe locally
4. generate a prompt
5. auto-paste only when it is safe

## Automated Checks

Run these after meaningful code changes:

```bash
swift build
swift test
```

## Manual Test Pass

### 1. Launch and permissions

- Run the app from Xcode or with `swift run`.
- Open the menu bar extra and settings window.
- Verify microphone permission can be requested.
- Verify speech recognition permission can be requested.
- Verify accessibility permission can be requested for paste.

### 2. Recording loop

- Press `Option+Space`.
- Speak one or two simple sentences.
- Press the hotkey again to stop.
- Confirm the transcript appears in the composer.
- Confirm a prompt is generated automatically.

### 3. Known-target auto-paste

- Focus a supported target such as Terminal or iTerm.
- Save the current app mapping if needed.
- Record a prompt.
- Confirm the generated prompt pastes into the active input.

### 4. Unknown-target review gating

- Focus an unmapped app.
- Record a short prompt.
- Confirm the app does not auto-paste.
- Confirm the review reasons explain why.

### 5. Safety heuristics

- Try a transcript that is only one or two words.
- Try a transcript with uncertain language like `maybe do something like...`.
- Confirm review gating triggers instead of blind paste.

### 6. Correction dictionary

- Add a correction such as `codex=Codex`.
- Record speech containing that phrase.
- Confirm the corrected form appears in the transcript-derived prompt.

## What To Pay Attention To

- latency from stop-recording to pasted prompt
- whether the transcription feels accurate enough
- whether cleanup mode preserves your intent
- whether structured mode adds helpful structure without bloating
- whether the app ever feels too eager to paste

## Good Bug Reports

When something goes wrong, capture:

- the frontmost app
- whether the app was known or unknown
- the spoken phrase
- the transcript result
- the generated prompt
- whether it pasted or stayed in review
- any error text shown in the UI
