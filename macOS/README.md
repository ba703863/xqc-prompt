# Rage Prompt for macOS

Click Rage Prompt in the Dock or the flame in the menu bar to open the controls. The companion works with the Codex desktop client and the Code view in Claude Desktop. Terminal sessions and browser tabs are outside its scope.

## Install the DMG

[Download Rage Prompt v2.3.0](https://github.com/ba703863/xqc-prompt/releases/download/v2.3.0/Rage-Prompt.dmg) for macOS 14 or later on Apple silicon or Intel. Open the disk image, drag the app onto **Applications**, eject the image, then launch **Rage Prompt** from **Applications**. You don't need Xcode, Homebrew, Python or a signing certificate. Quit earlier versions before replacing the app.

The app in this release is self-signed. Apple has not notarized it. To verify the download, save the [checksum file](https://github.com/ba703863/xqc-prompt/releases/download/v2.3.0/Rage-Prompt.dmg.sha256) next to the DMG and run the following in Terminal.

```sh
cd ~/Downloads
shasum -a 256 -c Rage-Prompt.dmg.sha256
```

Look for `Rage-Prompt.dmg: OK`. A match detects a corrupted download. It doesn't establish the developer's identity. If macOS says it can't verify the developer, only proceed if you trust the source. After the first attempt to open the installed app, use **System Settings → Privacy & Security → Open Anyway** and confirm. If the checksum fails or macOS reports damage or malware, stop. Leave Gatekeeper enabled. A managed Mac may require administrator approval. [Apple’s instructions](https://support.apple.com/en-us/102445)

## Automatic voice setup

On Apple silicon, the app starts setting up **xQc · AI** when it first opens. Budget about **2.5 GB of internet data** and **3.5 GB of free disk space**. The **Voice** section shows progress. **Pause download** keeps the partial model and stays paused across launches. **Resume** or **Retry** continues setup. On a metered connection, wait to launch the app until you're ready for this transfer.

- The installer checks the SHA-256 digest of a private [Python runtime](https://github.com/astral-sh/python-build-standalone), uses [pinned, hashed wheels](Voice/requirements-mac-arm64.txt) from PyPI, and verifies the [model files](Voice/model.json) from Hugging Face and the synthetic voice reference from GitHub Releases. It stores them under `~/Library/Application Support/Rage Prompt/Fan-v1/`.
- The worker runs a silent synthesis test before enabling the voice. New installations select the fan voice when ready. A saved voice preference is respected. Existing working fan installations are reused. The next launch uses the installed files.
- Click the speaker button for a local “MEGA COOK! SWARM!” test, even without Accessibility or a CLI login. Mac voices work during setup, after network failures and on Intel Macs. On Apple silicon, run the app natively for neural speech.

## First run

1. Open **Rage Prompt** in Applications. Enter a sample in **Try a rewrite**, then click **Try Codex** or **Try Claude** and **Play**. A sample calls the selected model without submitting a message to a desktop coding session.
2. In **Open Settings**, switch on **Rage Prompt**. For migration from an ad hoc build (2.1 or earlier), remove the old entry and add the signed application once if macOS still shows the access prompt. Routine updates signed with the same identity should retain your permission. Use **Show in Finder** to locate the running copy, or press ⌘⇧G in the file picker and enter `/Applications/Rage Prompt.app` (or `~/Applications/Rage Prompt.app` for a source install). Reopen the app if macOS asks.
3. Click **Resume** if paused. Enable **Preview only** for your first test. Use a harmless draft that you are comfortable sending. Wait for the menu bar flame to turn solid while the draft is focused.
4. Click the enabled **Send** button or press Return. On a detected draft, preview leaves the rewritten message in place and plays it. Press Send again to submit it unchanged. Turn preview off for automatic submission.

**An unrecognized editor or gesture passes through to the original app**, including in Preview mode. If the flame stays hollow, check the app switches, focus in the editor, the Accessibility entry and whether a Send button is enabled. For editors configured to insert newlines on Return, choose **Send + ⌘ Return** or **Send button only**. Shift-Return always passes through. Choose button-only mode if you use Return to accept IME suggestions.

## Language models

**Matching app** uses the matching signed-in CLI for each intercepted draft, including during preview. Codex uses [Codex exec](https://developers.openai.com/codex/noninteractive/) with GPT-6.1 Terra. Claude Code uses [Claude print mode](https://code.claude.com/docs/en/cli-reference) with Haiku. Install the CLIs in `~/.local/bin`, `/opt/homebrew/bin` or `/usr/local/bin` and sign in. Check account availability with `codex login status` and `claude auth status`. Rewriting consumes an extra model request before the usual desktop submission. It can take several seconds. Canceling delivery cannot undo a model request already sent.

**On-device model** uses Apple's Foundation Models when available. The input for that rewrite is limited to the first 1,200 characters. The original draft is preserved in full. If a CLI fails or returns an invalid or repetitive reaction, automatic delivery tries the on-device model within the same 12-second deadline. If no valid line arrives, the companion leaves the draft untouched. The sample buttons report the selected model's result directly.

**Style** comes from the 32 original examples in [StyleGuide.swift](Sources/StyleGuide.swift). The model generates the reaction each time. Try “Mega cook the boss entrance” or “A swarm of bees is chasing me.” These are spoken cheers, never requests to launch extra agents. The app rejects certain filler openings, recent duplicate openings, exact copies of examples, and malformed results. A generated line can still misinterpret a draft. Preview important prompts before submitting.

## Behavior

- A macOS event tap runs only when an enabled client is active. On a click, the app checks the actual button hit against the focused editor. In Codex a recognized prompt field can capture Return independently of whether the toolbar shows Send, Queue, or Steer. A short floating message shows when the rewrite starts. Claude Code detection uses the Code view's document title or URL. Desktop app updates, alternate layouts, and translations can change these controls.
- Drafts beginning with a slash, an exclamation mark, or an existing Rage Prompt opening pass through. Empty drafts, drafts containing an embedded-object marker, and drafts over 16,000 UTF-16 units also pass through. Use plain text. Rich mentions or inline content may lose formatting if the editor only supports whole-value replacement.
- Codex uses one line for the reaction followed by a separator to avoid stray rich-text line breaks. Claude uses a blank line between the reaction and the request. The app keeps short-lived hashes of recently generated openings in memory to detect repetitions and already rewritten drafts.
- After writing the draft through Accessibility, the app waits 450 ms, checks focus, the window, document and exact text and retries the readback for up to another 400 ms if needed. It presses the matched button once or forwards the original Codex Return key to the verified process. Escape, typing or switching away during the rewrite cancels the pending send. A changed draft can remain visible for review. The app never retries Send. A cleared or replaced editor triggers audio. This is a local UI acknowledgement and does not verify server delivery.
- **Full prompt** speaks your request aloud, including any private text. Use **Reaction only**, **Off** or **Pause** before working with sensitive material. **Stop** interrupts playback. Closing the window leaves the companion running in the Dock and menu bar. **Quit** stops it.

## Install from source

Use macOS 14 or later and a Swift compiler with the macOS 26 or newer SDK. The companion can use installed Mac voices with no Python packages. The automatic fan setup is the same as in the DMG. Only the optional manual voice installers below require [uv](https://docs.astral.sh/uv/). Quit an older copy before updating. Double-click [Install.command](Install.command) to build, install and launch, or run these commands from the repository root.

```sh
# Optional neural voices. Pick one installer command.
./macOS/Voice/install.sh            # Original Streamer
./macOS/Voice/install.sh --fan      # Streamer and the unofficial xQc AI preset
./macOS/Voice/install.sh --reference  # Streamer and the base model for a custom reference

./macOS/build.sh --install
open "$HOME/Applications/Rage Prompt.app"
```

Without `--install`, the build stays in `macOS/.build/`. Set `UNIVERSAL=1` for a local build containing both Apple silicon and Intel executables.

## Keeping Accessibility permission across updates

macOS uses the app's [designated requirement](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements) to recognize updates. The old ad hoc signature identified one specific executable. All builds now use a certificate and the stable bundle ID `local.rageprompt.companion`. Grant Accessibility once on each Mac account. The installer never changes macOS privacy settings or grants access itself.

### Local source installs

- The first build on each account creates a self-signed, code-signing-only identity named **Rage Prompt Local App Signing** in the default user Keychain. The system may ask to unlock the Keychain or let `codesign` use this key. The certificate does not need to be trusted as a root.
- The private key is imported as non-exportable. Only its public certificate fingerprint is pinned in `~/Library/Application Support/Rage Prompt/Signing/identity.sha1`. Keep the Keychain item when updating or reinstalling. Moving the source checkout or cleaning the build directory has no effect on this identity.
- Sign with a specific existing identity by setting `SIGN_IDENTITY`. Use the same identity for every update. If the pinned key goes missing, the build stops. If the new and installed signatures fail each other's requirements, the installer leaves the current copy in place. Never share a local private key with other users.
- If you intentionally change signing identities or switch between a local build and a publisher build, quit and move the old app out of `~/Applications` before installing the new copy. A new identity requires a new grant. If a lost local key cannot be restored, archive the fingerprint file and remove any orphaned certificate with this name before creating a new one.

To send the source installer to another Mac, run `./macOS/package-source.sh` and share the resulting source ZIP. It includes the installation scripts and sources. Each recipient compiles and signs locally. The archive excludes local Keychain material, models, previous builds and test output.

### Packaging the community DMG

The current DMG uses a persistent maintainer signing identity. It does not grant any trust or Accessibility privileges on a recipient's Mac. Switching from a locally compiled app to the DMG typically changes the signer and requires granting Accessibility again.

For maintainers, run the following with Xcode and [uv](https://docs.astral.sh/uv/) installed. The packager checks both architectures and signatures, mounts the image read-only, compares the copied app and validates the Applications link. It writes the DMG and its checksum into `macOS/.build/`. Publish both as release assets for the corresponding reviewed tag. Keep the [pinned reference asset](Voice/Reference/README.md) available to all versions that use it. Keep the signing key private. CI uses a disposable key for tests and publishes only the source archive and its checksum.

```sh
UNIVERSAL=1 ./macOS/build.sh
./macOS/package-dmg.sh
```

### Developer ID distribution

Use one publisher's **Developer ID Application** identity and keep the same Apple Developer team and bundle ID. End users of a signed release can install it directly without creating signing keys or installing Xcode.

```sh
export SIGN_IDENTITY='Developer ID Application: Publisher Name (TEAMID)'
# For updates, point to the earlier published copy to check compatibility.
export PREVIOUS_RELEASE_APP='/path/to/previous/Rage Prompt.app'
./macOS/build.sh --release
```

Omit `PREVIOUS_RELEASE_APP` for the first release. The release target builds a universal app under `macOS/.build/release/`, uses the hardened runtime and a secure timestamp, and checks the Developer ID signature. It does not upload anything. Follow [Apple's notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) to notarize and staple the app before distribution. Ship that signed bundle unchanged. To check and install a prebuilt upgrade with the bundled scripts, use `./macOS/install.sh "/path/to/Rage Prompt.app"`. This preserves the publisher signature and runs the compatibility checks without re-signing.

## Audio and privacy

Neural voices run through [MLX Audio](https://github.com/Neywa-Labs/mlx-audio) on this Mac. The installer downloads dependencies and model weights. At runtime the app passes speech text to an offline local process through a pipe. Speech stays on the Mac. For matching-app rewrites, the full draft goes to the matching model via standard input, never to both services. The CLI runs in a new temporary directory with session persistence disabled. Codex uses a read-only sandbox with shell, app integrations, plugins and hooks disabled. Claude runs in restricted mode with its tool list empty and MCP servers excluded. The companion does not use the clipboard or write prompt history. CLI and service data policies still apply. The coding client sends the resulting message to its normal destination.

- **Streamer** uses [Qwen3-TTS VoiceDesign](https://huggingface.co/mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-4bit) with an original performance description.
- **xQc · AI** is an unofficial synthetic impression. The [synthetic reference](Voice/Reference/README.md) was generated with [enlyth/baj-tts](https://huggingface.co/enlyth/baj-tts). [Qwen3-TTS Base](https://huggingface.co/mlx-community/Qwen3-TTS-12Hz-1.7B-Base-4bit) reads new prompts locally using that reference. No stream recordings are included or downloaded. No model is trained during installation. No speaker approval is implied. Keep the generated nature of the voice clear.
- **Custom** appears after installing the base model, placing an authorized mono WAV and its exact UTF-8 transcript in `~/Library/Application Support/Rage Prompt/profiles/custom/` as `voice.wav` and `transcript.txt`, and reopening the app. Use a short, clean single-speaker clip.
- **Mac voice** is also the fallback if neural synthesis cannot start. The optional manual multi-model installation uses roughly 5 GB plus caches, in addition to any automatic installation.

## Checks

```sh
./macOS/test.sh
# After a local build, exercise fresh signing and upgrades with a temporary Keychain.
./macOS/test-signing.sh
# Optional online run with ten synthetic requests using your signed-in accounts
./macOS/test-live.sh
# After the automatic setup. Uses a silent output device.
export RAGE_VOICE_ROOT="$HOME/Library/Application Support/Rage Prompt/Fan-v1"
"$RAGE_VOICE_ROOT/python/bin/python3" -IB macOS/Tests/voice_test.py "/Applications/Rage Prompt.app/Contents/Resources/streamer.py"
```

The native tests simulate the editor and model without sending data to a service. The optional live CLI tests send invented drafts to the real models and use a simulated editor for submission. The voice test runs the installed Python worker in English and Chinese.

To remove the companion, quit it, remove its Accessibility entry and move the app to the Trash. The models and optional voice references live in `~/Library/Application Support/Rage Prompt/`. Save any custom files you want to keep before removing that folder.
