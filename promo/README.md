# Launch films

[MEGA COOK / SWARM · 19 seconds](../media/mega-cook-swarm.mp4) opens with the bee arena, then cuts to the pause bug. [Pause · 15 seconds](../media/rage-prompt.mp4) goes straight to the bug with a spoken double “SWARM!” Both contain the app’s **xQc · AI** fan preset. The voice is synthetic and unofficial. No real streamer recorded or endorsed these lines.

The composer and pixel games illustrate the interaction with time compressed. The settings view is rendered from the companion’s SwiftUI source using sample state. Codex generated the reactions to “Mega cook, swarm! Make an arena for the bees.” and “Fix pause. Enemies still hit me.” The chart is a joke with explicitly fictional scores, not a performance test.

## Render

Use Node.js, npm, FFmpeg and the [optional fan voice installation](../macOS/README.md#install-from-source) on Apple silicon. Run these commands from this directory.

```sh
npm ci
./generate-voice.sh
python_voice="$HOME/Library/Application Support/Rage Prompt/venv/bin/python"
"$python_voice" sound.py
npm run render
npm run swarm
"$python_voice" check_mix.py
```

The generator uses the same offline voice worker as the app. It requires the xQc profile and stops if that profile is missing. The soundtrack uses original synthesized arcade sounds. The mix preserves the timing and pitch of the speech. The verification script compares the decoded audio in each MP4 against the source takes. If another machine produces different speech durations, align the caption timings and mix offsets before rendering.

Remotion outputs a 1080 × 1350 H.264 file under `out/`. To use a locally installed browser, append `-- --browser-executable="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"` to the render command.

The project uses Remotion, React, and Fontsource packages under their respective licenses. The MIT license for this repository covers the project’s original code. See the [Remotion license](https://www.remotion.dev/license) before using its renderer commercially.

## Publishing notes

The opening frame has to work on mute. The [X video guide](https://business.x.com/en/advertising/campaign-types/video-views) recommends a short running time and captions. The first scene shows the game and the draft, and the sentence stays visible during the punchline. X’s guidance is for paid creative, so these are editing choices. Organic reach will vary.

[LinkedIn’s publishing guide](https://www.linkedin.com/business/talent/blog/talent-acquisition/how-to-write-engaging-post-in-linkedin-feed) and [video guide](https://www.linkedin.com/business/talent/blog/talent-acquisition/how-create-videos-for-linkedin-feed) informed the opening, captions and invitation to share a real example. A developer post can add the lesson from testing macOS Accessibility grants. Link to the source and keep the synthetic audio disclosure visible.
