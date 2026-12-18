# macOS 2.3.0 DMG and voice setup

Tested on Apple silicon with macOS 27.2.1. Intel was cross-compiled and signature-checked only.

- Built a universal app, checked signing compatibility against 2.2.3 and mounted the compressed image read-only. Checked the Applications shortcut, app contents and signatures of both architectures after copying the app out.
- Installed the private runtime and prebuilt dependencies in an empty test location with developer tools disabled in the test environment. Resolved the pinned wheels for a macOS 14 arm64 target. A physical Mac running macOS 14 was not tested.
- Used the Swift setup controller with an isolated preference domain. Paused a live model download at 5%, recreated the controller, resumed it and checked local synthesis and reuse on the next launch.
- Tested English, Chinese, interruption and restart with the actual speech worker and a silent output device. Tested damaged downloads, interrupted transfers, ignored byte ranges and cached files with offline fixtures.

Run `./macOS/test.sh` and `python3 macOS/Tests/download_test.py` (Python 3.11+) for the offline checks. For a live first launch, pass the packaged app's `Contents/Resources` and a new empty test directory as the two arguments to `macOS/.build/setup-tests` after running the native checks. This downloads about 2.5 GB and leaves the test installation in that directory.

# macOS signing and update tests

Checked on macOS 27.2.1 on December 17, 2026.

| Check | Result |
| --- | --- |
| 2.1 to 2.2 | Installed a locally signed replacement for the ad hoc build. The old grant was tied to the previous executable and the signed app requested Accessibility. |
| 2.2 to 2.2.1 | Changed the executable and version, installed the update, verified identical designated requirements and checked both versions against each other's requirements with `codesign`. |
| Fresh account simulation | Used a temporary Keychain and home directory. The first build created a distinct signing identity and the next build reused it. Both installations passed. The temporary Keychain was removed and the original search list was unchanged. |
| Update guards | Rejected a different signer, a damaged bundle, a changed certificate pin, ad hoc signing and release mode without a publisher identity. The old installation survived the rejected update. |
| Other Macs | Built and signature-verified a universal arm64 and x86_64 app. Rebuilt an unpacked source ZIP at a different path. No Intel runtime, Developer ID or notarization test was performed. |
| 2.2.1 to 2.2.2 · Live Accessibility | **Passed.** Version 2.2.1 (build 5) showed Codex · Return ready. After quitting it, the installer replaced the app with version 2.2.2 (build 6). The new process showed Accessibility granted from `AXIsProcessTrusted()` without opening System Settings, removing the entry, or granting access again. Both client switches remained on. |
| 2.2.1 to 2.2.2 · Signing | The executable hash changed (`ed7140c9…` to `1e9c2ffa…`). The signed apps had identical designated requirements. The installed replacement passed strict verification against the old requirement. |

To rerun the isolated checks, run `./macOS/build.sh`, then `./macOS/test-signing.sh`. To verify actual permission retention, approve the signed app once. Change the build number, quit the app, run `./macOS/Install.command` and verify that the controls show the client status without a new prompt.

# macOS 2.1 test record

Checked on Apple silicon with macOS 27.2.1 on December 17, 2026.

| Check | Result | Scope |
| --- | --- | --- |
| Build and installation | Passed | Signature verified, installed bundle matches the build, macOS reports a regular Dock-enabled application. |
| Switches | Passed | Independently disabled Codex and Claude Code and restored both. Preview toggled on and off. |
| Model routing | Passed | Five real Codex CLI requests and five real Claude CLI requests in the final test. Every response passed validation and preserved the original task in a simulated editor. |
| Timing | Measured | 3.36–4.01 seconds for Codex and 2.54–7.29 seconds for Claude in the final ten samples. |
| Repetition | Passed for the samples | Ten different lines including repeated inputs. Some reused imagery. The guard checks recent openings and rejects copied examples. |
| Unicode and formatting | Passed | Chinese, emoji, tabs, newlines, and a 120 ms constraint. Nonbreaking spaces are accepted only in the generated prefix. |
| Repeated Send | Passed in simulation | 100 batches of five attempts. 25 canceled, 75 dispatched once, zero duplicate submissions. |
| Failures | Passed in simulation | Focus loss, changed draft, malformed model responses, timeout, delayed readback, incomplete editor updates, failed write, failed Send and uncleared editor. |
| Local voice | Passed | English, Chinese, interruption and restart with silent output. Recorded actual app playback of the Claude example and checked the first words after padding the voice reference. |
| Codex desktop after restoring Accessibility | Passed for the observed submission | A user-initiated message reached this conversation with a new contextual reaction, an em dash, and the original request. The companion showed **Codex · Return ready**, **Preview only** off, **xQc · AI**, **Full prompt**, and **Playback complete**. Playback was confirmed from app status. The physical trigger was not independently recorded. |
| Other desktop paths | Partial | The earlier Claude Code build submitted a rewritten greeting and reported completed playback. The 2.1 Claude Code physical trigger and a separate Codex mouse click still need independent verification. App-targeted automation can bypass the macOS event tap. |

## Reproduce

Run `./macOS/test.sh` for the local tests. The optional `./macOS/test-live.sh` consumes ten model requests using the signed-in accounts. It never submits messages in the desktop clients. For the installed voice worker use the command in [the guide](README.md#checks).

For a physical check, close Settings, focus a blank composer in the selected client, and enter a harmless test phrase. Press Return once, keeping the same field focused. Confirm that the floating status appears, that a specific reaction precedes the unchanged phrase in the sent message, and that the voice matches the message. Check the final text received by the client. Repeat with a click on Send and while a turn is running. Shift-Return must insert a newline without sending. Esc during generation should cancel. Avoid sending private material as test data.
