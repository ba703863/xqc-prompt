# Contributing to Rage Prompt

Reproduce the problem with an invented draft. Keep private chats, voices, keys and account details out of issues and screenshots.

1. Fork the repository, clone your fork and create a branch from the latest `main`.
2. Make one focused change. Include a regression test for a bug fix.
3. Run `node test.cjs` for the browser prototype. On macOS run `./macOS/test.sh`. For packaging changes run `./macOS/build.sh` and `./macOS/test-signing.sh`.
4. Open a pull request against `main`. Include the macOS version, what you checked, and any steps you could not run.

Both CI checks must pass and review conversations must be resolved before squash merging. Keep your branch up to date. Direct pushes to `main` are blocked, including for administrators.

The [macOS guide](macOS/README.md) explains the optional live model tests. They use your account quota. For a physical Send test, use a disposable conversation and a harmless prompt. Avoid recording other windows or personal information.
