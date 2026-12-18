# Rage Prompt

**Give the Send button a temper.** A macOS companion for Codex and Claude Code.

[![CI](https://github.com/ba703863/xqc-prompt/actions/workflows/ci.yml/badge.svg)](https://github.com/ba703863/xqc-prompt/actions/workflows/ci.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-54d8ae)](LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-ff693f)](macOS/README.md)

[Watch MEGA COOK / SWARM](https://github.com/ba703863/xqc-prompt/raw/refs/heads/main/media/mega-cook-swarm.mp4) · [15-second cut](https://github.com/ba703863/xqc-prompt/raw/refs/heads/main/media/rage-prompt.mp4) · **[Download the Mac app](https://github.com/ba703863/xqc-prompt/releases/download/v2.3.0/Rage-Prompt.dmg)** · [Setup and privacy](macOS/README.md)

<p align="center"><a href="https://github.com/ba703863/xqc-prompt/raw/refs/heads/main/media/rage-prompt.mp4"><img src="https://raw.githubusercontent.com/ba703863/xqc-prompt/main/media/demo.gif" width="392" alt="A pixel game keeps dealing damage while paused. Rage Prompt turns a six-word bug report into a spoken gamer reaction and preserves the original task."></a></p>

You type six words.

> Fix pause. Enemies still hit me.

Your Mac has a few more.

> I hit pause and I'm still taking damage! What the hell, bot, did you put the enemies on a different clock? — Fix pause. Enemies still hit me.

That line came from Codex. The demos use the unofficial synthetic xQc · AI fan preset, an illustrated editor, and a fictional drama leaderboard. No coding benchmark was run.

For a bigger reaction, try **“Mega cook the boss entrance”** or **“A swarm of bees just followed me into the shop.”**

## Install on Mac

**[Download Rage Prompt v2.3.0 for macOS](https://github.com/ba703863/xqc-prompt/releases/download/v2.3.0/Rage-Prompt.dmg)** · [SHA-256](https://github.com/ba703863/xqc-prompt/releases/download/v2.3.0/Rage-Prompt.dmg.sha256) · [Release notes](https://github.com/ba703863/xqc-prompt/releases/tag/v2.3.0)

1. Open the DMG, drag **Rage Prompt** into **Applications**, then open it from Applications. Requires macOS 14 or later. No Xcode, Homebrew or Python installation needed.
2. On Apple silicon, **xQc · AI** downloads automatically on first launch. Allow about **2.5 GB of data** and **3.5 GB of free space**. You can pause and resume in **Voice**. Use the speaker button to test without a coding account. A Mac voice works during setup and on Intel Macs.
3. For **Matching app**, sign in to the [Codex or Claude CLI](macOS/README.md#language-models) that goes with your desktop app. Try a sample under **Try a rewrite**. You can also choose **On-device model** on supported Macs.
4. Allow **Rage Prompt** in **System Settings → Privacy & Security → Accessibility** to edit drafts. Try **Preview only** first. Check for the solid flame before pressing Send. Unrecognized fields and gestures pass through to the original app.

**This release is self-signed and hasn’t been notarized by Apple.** If macOS can’t verify the developer, follow [Apple’s guide](https://support.apple.com/en-us/102445). Only if you trust the download and have checked its [checksum](macOS/README.md#install-the-dmg), try opening the app once, then use **System Settings → Privacy & Security → Open Anyway**. Stop if macOS reports malware or a damaged app. [Build from source](macOS/README.md#install-from-source)

On supported drafts, the app generates a reaction, puts the exact original request after it, verifies the editor contents and presses Send once. Press Esc while rewriting to cancel. Choose the full message, just the reaction, or silence. Close the window to keep the app running in the Dock and menu bar.

## What leaves the Mac?

In **Matching app** mode the draft goes to the corresponding signed-in CLI for an extra model request. This uses your account quota, including for preview. **On-device model** uses Apple Foundation Models where available. The coding app still sends the final message to its usual service. Speech synthesis runs locally. Use Pause for sensitive drafts.

AI-generated text can get details wrong and can contain profanity. Review important messages. [Read the permission and data flow guide](macOS/README.md#language-models).

## Voices and updates

The [xQc · AI voice](macOS/README.md#automatic-voice-setup) is an unofficial synthetic impression. Speech runs locally after setup. The project is independent of xQc, OpenAI and Anthropic. The app downloads a short synthetic voice reference and model weights on first launch.

Quit Rage Prompt before replacing it with a new DMG build. Keep the same installation method to help preserve Accessibility access. [See signing details](macOS/README.md#keeping-accessibility-permission-across-updates).

## Contribute

Found a bug that deserves a rant? [Open an issue](https://github.com/ba703863/xqc-prompt/issues/new) with a harmless example. For changes, [submit a PR](https://github.com/ba703863/xqc-prompt/blob/main/CONTRIBUTING.md). Start with the [test record](macOS/TESTING.md), [style examples](macOS/Sources/StyleGuide.swift) or [demo source](https://github.com/ba703863/xqc-prompt/tree/main/promo).

The [standalone web prototype](index.html) runs offline with preset lines and browser voices. It is separate from the Mac companion.

[MIT license](LICENSE) · [Security reports](https://github.com/ba703863/xqc-prompt/blob/main/SECURITY.md) · [Project background](Rage-Prompt-Research.md)
