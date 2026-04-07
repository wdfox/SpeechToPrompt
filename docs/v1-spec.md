# Speech-to-Prompt v1 Spec

## Summary

Speech-to-Prompt is a macOS-native menubar utility that turns spoken stream-of-consciousness input into a polished prompt and pastes it into the currently focused AI tool or terminal.

The user flow should feel close to dictation tools like Superwhisper:

1. User triggers a global hotkey.
2. App records speech.
3. Audio is transcribed locally.
4. App detects the frontmost target app, or falls back to a default preset.
5. Transcript is rewritten into a prompt style appropriate for the target.
6. App auto-pastes into the focused input when the target is known.
7. App shows a lightweight review UI before paste when the target is unknown or confidence is low.

## Product Goals

- Make it faster to turn messy spoken intent into a usable AI prompt.
- Keep the workflow nearly invisible for the happy path.
- Prefer local-first inference to reduce cost and improve privacy.
- Preserve user intent rather than over-interpreting or hallucinating structure.

## Non-Goals for v1

- Cloud accounts or sync
- Prompt history as a core product feature
- Deep app-specific integrations beyond focus detection and paste
- Perfect provider-specific prompting for every model
- Browser-tab-level detection for every web AI tool

## Target Platform

- macOS only
- Native Swift/SwiftUI app
- Menubar-first experience with a minimal transient review window

## Core User Flows

### Flow A: Known Target, Fast Path

1. User presses hotkey to start recording.
2. User speaks naturally.
3. User stops recording.
4. App identifies the frontmost app as a known target.
5. App transcribes and rewrites the text.
6. App pastes the generated prompt directly into the active text field or terminal.

### Flow B: Unknown Target, Safe Path

1. User records speech.
2. App cannot confidently map the frontmost app to a preset.
3. App shows a small review window with:
   - raw transcript
   - selected preset
   - generated prompt
   - paste / copy / cancel actions

### Flow C: Manual Override

1. User triggers the app from the menubar or review window.
2. User selects a preset manually.
3. App rewrites using that preset regardless of frontmost app.

## v1 Presets

### 1. Cleanup

Light editing only. Preserve the user's wording and intent while improving readability.

Expected behavior:

- remove filler words when obviously unnecessary
- fix transcription punctuation and sentence boundaries
- preserve ambiguity instead of inventing details
- keep the result compact and natural

### 2. Structured

Transform the transcript into a clearer prompt with explicit sections when helpful.

Expected structure:

- Goal or task
- Relevant context
- Constraints
- Desired output

The app should not force every heading into every prompt. The rewrite should stay faithful to the spoken intent and only add structure that improves execution.

## Initial Target Support

### Primary

- Codex

### Secondary

- Terminal apps with user-selected prompt style per app

## Target Resolution Rules

The app should use a layered approach:

1. Detect the frontmost macOS app.
2. If that app has a saved preset mapping, use it.
3. If it is a known first-party target, use its default preset.
4. Otherwise fall back to the default preset and show review before paste.

### Important v1 Constraint

Differentiating a terminal running Codex versus Claude Code should not depend on reading terminal content in v1. That is possible in theory but brittle and risky. v1 should prefer app-level mappings plus user override.

Example:

- Terminal -> use last selected preset for Terminal
- iTerm -> use last selected preset for iTerm
- Codex native app, if present -> use Codex preset

## Data and Persistence

v1 should be mostly ephemeral.

Persist only:

- app settings
- hotkey choice
- target app -> preset mappings
- custom speech correction dictionary
- preferred default preset

Do not persist full recording history or prompt history in v1.

## Permissions

The app will likely require:

- microphone permission
- accessibility permission for paste automation and focused UI interaction

The product should guide users through granting permissions in a clear onboarding flow.

## Technical Architecture

### App Shell

- SwiftUI for UI
- AppKit integration where needed for global hotkeys, menubar behavior, and system APIs

### Core Services

- `AudioCaptureService`
- `TranscriptionService`
- `TargetResolver`
- `PresetResolver`
- `PromptRewriteService`
- `PasteService`
- `ReviewCoordinator`
- `CorrectionDictionaryStore`
- `SettingsStore`

### Suggested Module Boundaries

- `SpeechToPromptApp`
- `Features/MenuBar`
- `Features/Review`
- `Features/Settings`
- `Services/Audio`
- `Services/Transcription`
- `Services/Rewrite`
- `Services/Targeting`
- `Services/Paste`
- `Models`
- `Support`

## Inference Strategy

### Transcription

Use a local-first speech-to-text engine.

Recommended first choice:

- WhisperKit for native Swift integration on Apple Silicon

Fallback candidate:

- whisper.cpp if we need more control over packaging, model variants, or performance tuning

### Rewrite

Use a pluggable rewrite backend:

- local rewrite backend first
- API backend optional later
- deterministic cleanup fallback available even if no model is loaded

Recommended direction:

- use MLX-based local model inference on Apple Silicon
- keep the rewrite service behind a protocol so local and API backends can be swapped without UI changes

## Quality Strategy

The rewrite layer must optimize for intent preservation.

Failure modes to avoid:

- inventing missing requirements
- turning a quick note into a bloated prompt
- stripping away useful nuance
- pasting unsafe or obviously low-confidence output without review

## Key Risks

### 1. Latency

If hotkey-to-paste is too slow, the product loses its value. We should optimize the happy path for speed and allow smaller local rewrite models when needed.

### 2. Paste Safety

Auto-paste into the wrong field is a trust-breaking event. Known targets should be explicit and preview should appear when confidence is low.

### 3. Target Detection

App-level detection is feasible. Fine-grained detection inside browsers or terminals is less reliable and should not be a hard dependency for v1.

### 4. Local Rewrite Quality

Small local models may not always outperform a strong template-driven cleanup pass. We should benchmark local rewrite against a deterministic fallback before committing fully.

### 5. Model Distribution

Downloading and managing local models can complicate onboarding. v1 should keep this simple and guide the user through first-run model setup.

## Recommended Build Phases

### Phase 0: Prove the Core Loop

- menubar app shell
- global hotkey
- audio capture
- local transcription
- review window
- copy to clipboard

### Phase 1: True Utility

- target app detection
- known-target auto-paste
- cleanup and structured presets
- per-app preset mapping
- correction dictionary

### Phase 2: Better Intelligence

- local rewrite model tuning
- optional API rewrite backend
- confidence-based review behavior
- improved terminal and app heuristics

## Working Assumptions

- Primary target user is the developer running the app on Apple Silicon.
- v1 should feel optimized for Codex, even if the internal architecture remains model-agnostic.
- Local-first matters more than full offline support.
- The right v1 benchmark is not "best prompt quality in the abstract." It is "faster than typing and trustworthy enough to use daily."

## Open Implementation Questions

- What minimum Mac hardware should we target for local rewrite to feel fast enough?
- Should the default hotkey be press-to-toggle or push-to-talk?
- Which exact known app bundle identifiers should ship in the first supported-target list?
- What confidence signals should trigger review instead of blind paste?

## References

- [WhisperKit](https://github.com/argmaxinc/WhisperKit)
- [whisper.cpp](https://github.com/ggml-org/whisper.cpp)
- [MLX Swift](https://github.com/ml-explore/mlx-swift)
- [MLX LM](https://github.com/ml-explore/mlx-lm)
