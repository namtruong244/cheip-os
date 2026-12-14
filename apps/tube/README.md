# Cheip Tube 0.1 Alpha

A first native public-link player for the Xiaomi Mi 8 SE Debian Sirius port.
The small launcher is written in Rust; playback is delegated to
[mpv](https://github.com/mpv-player/mpv) with its
[yt-dlp](https://github.com/yt-dlp/yt-dlp) YouTube extractor. The link prompt
uses the native GTK dialog provided by Zenity. No Waydroid, browser front end,
account login, cookie extraction, subscriptions, playlists or offline downloads.
The player opens the video stream rather than the YouTube page and its ad UI.
It does not remove sponsor segments baked into the video or unlock restricted videos.
Live availability depends on YouTube and the installed extractor.

## Run on Debian Sirius (ARM64)

Install the package with `sudo apt install ./cheip-tube_0.1.0~alpha1_arm64.deb`
from the phone shell; this adds an app package, not a firmware update.
Find **Cheip Tube** in the GNOME Linux app menu. If your Cheip shell has a
curated app list and does not show the tile, use Console instead:

```sh
cheip-tube --doctor
cheip-tube 'https://youtu.be/VIDEO_ID'
cheip-tube --720p 'https://youtu.be/VIDEO_ID'
```

Use public links. Default is a 480p/30 fps cap; 720p is opt-in. H.264/AAC
is preferred to reduce decoding load, not guaranteed. mpv attempts safe hardware
decoding when the installed FFmpeg/driver supports it. If its Wayland output
does not open on Cheip, test `--software-output` at 480p; this is a compatibility
fallback, not a speed boost. When YouTube extraction fails, follow the
[yt-dlp EJS guide](https://github.com/yt-dlp/yt-dlp/wiki/EJS) for a supported runtime
(Node 22+ or Deno 2.3+) and the EJS scripts. This package does
not bundle a third-party runtime or fetch scripts at installation time.

## Build and check

```sh
cargo test --locked
cargo build --release --locked
./packaging/smoke.sh
rustup target add aarch64-unknown-linux-musl
./packaging/build-deb.sh
```

On the phone, test a public 480p clip for one minute and inspect mpv's
statistics overlay (press `i`) for decoder and dropped frames. Repeat the
same clip at 720p before increasing the default. Do not treat a successful
package build as confirmation of playback, hardware decoding or touch behavior.
