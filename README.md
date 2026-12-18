# Rage Prompt

## macOS companion

[Install and use the Dock and menu bar app](macOS/README.md) to generate a fresh reaction with the matching signed-in Codex or Claude CLI in the Codex or Claude Code desktop composer, submit it and play a local voice. The macOS app includes an optional unofficial AI voice preset. The separate browser prototype below uses device voices.

To install or update from source, quit Rage Prompt and run [macOS/Install.command](macOS/Install.command). The installer reuses one local signing identity per Mac user. Grant Accessibility on first use. Switching from an older ad hoc build may require one final approval. See [signing and release instructions](macOS/README.md#keeping-accessibility-permission-across-updates) for prebuilt distribution.

## Browser prototype v2

An original rage-streamer-inspired game development prompt tool. Open index.html in a browser. No keys, install, or server needed. Input is preserved in the generated prompt. All three heat levels directly roast the fictional coding AI with uncensored profanity. Heat changes intensity, not whether it swears. The play button reads the rage prompt, and a separate clean coding brief can be copied. English and Chinese inputs get matching roast text. Speech uses only voices that the browser reports as local. No available voices? Try desktop Chrome or another installed voice.

## Research
- [Official full stream](https://kick.com/xqc/videos/01a270cd-fac8-71fa-94f6-f3f3c0af0ee8)
- [Official edited video](https://www.youtube.com/watch?v=xn62VNS-IsM): 5:58 playtest, 13:27 new game, 33:56 motion capture, 43:39 overhaul.
- [YouTube transcript instructions](https://support.google.com/youtube/answer/15930243), where captions exist.
- Takeaway: Playtest, name the visible issue, demand a concrete correction, replay. Keep the energetic performance separate from the exact request. No transcripts or voice likeness assets are bundled.

## Optional browser voice or LLM upgrade
For a more dramatic original voice, try [Qwen3-TTS VoiceDesign](https://github.com/QwenLM/Qwen3-TTS) locally or [ElevenLabs Voice Design](https://elevenlabs.io/docs/eleven-creative/voices/voice-design/) as a hosted option. Neither is integrated into the browser prototype. Original performance direction: "Fast arcade playtester, sharply clipped emphasis, sudden irritated pauses, brief incredulous bursts. Keep the actionable instructions clear. No imitation of a real person." Use any actual person's recognizable voice only with authorization.

Optional LLM system instruction: "Rewrite the user task as a heated game playtest note, then include the exact unmodified task as a separate block. Direct an unmistakable insult and at least one uncensored swear word at the fictional coding AI in every output. Do not direct it at real people or protected groups. Do not add requirements, drop constraints, claim a test passed, or act on the task. End with one concrete retest. Use an original voice and phrasing."

Run node test.cjs from this directory for the local rewrite tests.
