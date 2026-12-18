# Rage Prompt

**Give the Send button a temper.** A macOS companion for Codex and Claude Code.

[![CI](https://github.com/ba703863/xqc-prompt/actions/workflows/ci.yml/badge.svg)](https://github.com/ba703863/xqc-prompt/actions/workflows/ci.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-54d8ae)](LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-ff693f)](macOS/README.md)

[Watch MEGA COOK / SWARM](https://github.com/ba703863/xqc-prompt/raw/refs/heads/main/media/mega-cook-swarm.mp4) · [15-second cut](https://github.com/ba703863/xqc-prompt/raw/refs/heads/main/media/rage-prompt.mp4) · [Get the source installer](https://github.com/ba703863/xqc-prompt/releases/latest) · [Setup and privacy](macOS/README.md)

<p align="center"><a href="https://github.com/ba703863/xqc-prompt/raw/refs/heads/main/media/rage-prompt.mp4"><img src="https://raw.githubusercontent.com/ba703863/xqc-prompt/main/media/demo.gif" width="392" alt="A pixel game keeps dealing damage while paused. Rage Prompt turns a six-word bug report into a spoken gamer reaction and preserves the original task."></a></p>

You type six words.

> Fix pause. Enemies still hit me.

Your Mac has a few more.

> I hit pause and I'm still taking damage! What the hell, bot, did you put the enemies on a different clock? — Fix pause. Enemies still hit me.

That line came from Codex. The demos use the unofficial synthetic xQc · AI fan preset, an illustrated editor, and a fictional drama leaderboard. No coding benchmark was run.

For a bigger reaction, try **“Mega cook the boss entrance”** or **“A swarm of bees just followed me into the shop.”**

## Try it

1. Use a Mac running macOS 14 or later with a Swift compiler and the macOS 26 SDK or newer. Sign in to the Codex or Claude CLI for the corresponding desktop app.
2. Unzip the [source installer](https://github.com/ba703863/xqc-prompt/releases/latest) and run `macOS/Install.command`. Or build from a checkout.

   ```sh
   git clone https://github.com/ba703863/xqc-prompt.git
   cd xqc-prompt
   ./macOS/Install.command
   ```

3. Enter a throwaway line under **Try a rewrite**. Click **Try Codex** or **Try Claude**, then **Play**. A Mac voice works out of the box.
4. Enable **Accessibility** for Rage Prompt to rewrite in the desktop composer. Try **Preview only** first. Check for the solid flame before pressing Send. Unrecognized fields and gestures pass through to the original app.

On supported drafts, the app generates a reaction, puts the exact original request after it, verifies the editor contents and presses Send once. Press Esc while rewriting to cancel. Choose the full message, just the reaction, or silence. Close the window to keep the app running in the Dock and menu bar.

## What leaves the Mac?

In **Matching app** mode the draft goes to the corresponding signed-in CLI for an extra model request. This uses your account quota, including for preview. **On-device model** uses Apple Foundation Models where available. The coding app still sends the final message to its usual service. Speech synthesis runs locally. Use Pause for sensitive drafts.

AI-generated text can get details wrong and can contain profanity. Review important messages. [Read the permission and data flow guide](macOS/README.md#language-models).

## Voices and updates

The optional [neural voice setup](macOS/README.md#install-from-source) includes an original Streamer voice, a custom reference option and an unofficial synthetic xQc fan preset. This is an independent fan project. It has no affiliation with or endorsement from xQc, OpenAI or Anthropic. No voice model weights or personal recordings are included in the source installer.

Quit Rage Prompt and rerun the installer to update. Local builds reuse a per-user signing identity in Keychain to retain Accessibility access. [See signing details](macOS/README.md#keeping-accessibility-permission-across-updates).

## Contribute

Found a bug that deserves a rant? [Open an issue](https://github.com/ba703863/xqc-prompt/issues/new) with a harmless example. For changes, [submit a PR](https://github.com/ba703863/xqc-prompt/blob/main/CONTRIBUTING.md). Start with the [test record](macOS/TESTING.md), [style examples](macOS/Sources/StyleGuide.swift) or [demo source](https://github.com/ba703863/xqc-prompt/tree/main/promo).

The [standalone web prototype](index.html) runs offline with preset lines and browser voices. It is separate from the Mac companion.

[MIT license](LICENSE) · [Security reports](https://github.com/ba703863/xqc-prompt/blob/main/SECURITY.md) · [Project background](Rage-Prompt-Research.md)
