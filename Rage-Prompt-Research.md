# Rage prompting for game development
## What to study
- [xQc KICK archive](https://kick.com/xqc/videos). Start with the [11h38m HYPERCODING broadcast](https://kick.com/xqc/videos/01a270cd-fac8-71fa-94f6-f3f3c0af0ee8) for the long-form context or [the late-night development broadcast](https://kick.com/xqc/videos/01a2819f-75e8-7a5f-aa76-bbb6d787dd5f).
- [Official edited game-development highlight](https://www.youtube.com/watch?v=xn62VNS-IsM): [5:58 playtest](https://youtu.be/xn62VNS-IsM?t=358), [13:27 new game](https://youtu.be/xn62VNS-IsM?t=807), [33:56 motion capture](https://youtu.be/xn62VNS-IsM?t=2036), [43:39 overhaul](https://youtu.be/xn62VNS-IsM?t=2619). These are chapter entry points, not a line-by-line audit.
- [Roblox session on switching the lead coding agent](https://www.youtube.com/watch?v=6PB11HC_pzA), [extended Unreal Engine session](https://www.youtube.com/watch?v=9Ua34HrWjXc), [prompting highlight](https://www.youtube.com/watch?v=C3nuKQN_JUE).
- Full captions, where available: open the original YouTube video, expand its description and select **Show transcript**. [YouTube help](https://support.google.com/youtube/answer/15930243). This brief does not include copied transcripts, an xQc audio dataset or claims that every livestream has full captions.

## What to implement
1. **Lead with the failure.** One punchy, original reaction. Swearing can be fun, but it cannot replace the observed symptom.
2. **Keep the player action concrete.** Given an input and a starting state, what does the player see now? What should happen instead?
3. **Keep the change narrow.** Preserve any stated engine, platforms, timings, commands, files, controls, appearance, scope and do-not-change constraints. If an implementation detail wasn't provided, leave it open.
4. **Ask for a replayable check.** Run the same input before and after the fix when feasible. Distinguish a test actually run from a proposed test.
5. **Give two tracks.** The comedic render is for the person; the clean build instructions are for the coding agent. Both must preserve the same requirements.

## Original example scripts
These are newly written demo scripts, not quotes. The fictional speaker is angry at the software, not a person.

**Input:** “The jump buffer should be 120 ms. Don't change jump height.”
**Rage:** “The jump button isn't a goddamn suggestion. Buffer it for 120 milliseconds. Leave the jump height alone. Now replay a press just before landing and show me that it fires once.”
**Clean:** “Set the jump buffer to 120 ms. Do not alter jump height. Verify an input inside the buffer triggers one jump on landing, and an input outside does not.”

**Input:** “On mobile the Start button is under the notch. Keep the desktop layout.”
**Rage:** “Why the hell is Start hiding in the notch? Put it where a thumb can actually hit it. Don't touch desktop. Show me portrait and landscape.”
**Clean:** “Keep Start within the mobile safe area without changing the desktop layout. Check portrait and landscape and confirm that Start remains visible and tappable.”

**Input:** “In the pause menu Resume plays twice and the game speeds up. Only fix resume.”
**Rage:** “One Resume click, one resume. Who the hell ordered a second game loop? Fix Resume and leave the rest of the menu alone. Pause and resume three times and make sure the game doesn't speed up.”
**Clean:** “Fix the pause menu's Resume behavior so one activation resumes the game once. Do not modify other menu actions. Repeat pause/resume three times and verify game speed is unchanged.”

## Voice choice
- **Prototype:** Browser speech synthesis can vary pace, pitch and pauses. An OS voice isn't an expressive actor. Whether voices are available depends on the device and browser.
- **Mac Studio upgrade:** [Qwen3-TTS VoiceDesign](https://github.com/QwenLM/Qwen3-TTS) creates a voice from a description rather than a reference recording. [MLX-Audio's Qwen integration](https://github.com/Neywa-Labs/mlx-audio/blob/main/mlx_audio/tts/models/qwen3_tts/README.md) describes an Apple Silicon route. No model installation or synthesis benchmark was performed.
- **Cloud alternative:** [ElevenLabs Voice Design](https://elevenlabs.io/docs/eleven-creative/voices/voice-design/) for an original character. [Professional Voice Cloning](https://elevenlabs.io/docs/eleven-creative/voices/voice-cloning/professional-voice-cloning) requires verification by the owner; they may choose to share a verified voice privately. Do not present a synthetic narrator as an authentic recording.

**Voice-design prompt:** “Original adult game-dev commentator, dry mid-low timbre, microphone close enough to hear each sharp consonant. Start with a clipped burst of frustration, briefly pause, then snap into unusually specific instructions. Hit one or two words per sentence hard, with occasional sarcastic drops in volume. Intense but intelligible. No recognizable real-person resemblance.”
