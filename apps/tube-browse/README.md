# Cheip Tube Browse 0.2 Alpha

Native GTK4/libadwaita client for the Debian 13 ARM64 Sirius test route.
Uses the unchanged [shinyvision/yt-rs v1.1.0](https://github.com/shinyvision/yt-rs/releases/tag/v1.1.0)
Rust ARM64 executable (MIT, source commit `5ea47a240c2b1d7635145cbd8a84cf53263030bc`).
This is a repackaged upstream build and a Cheip profile, not a recompiled fork,
official Google client, or an Android/ReVanced build. No paste-link workflow needed:
browse Home, search, open channels and, after signing in, browse subscriptions and history.

The Cheip profile asks for a 390×760 starting window, turns off ambient effects,
autoplay, and the independent notification sign-in on a fresh profile. It
prefers a stream at or below 480p/30fps if offered (prefers H.264), without
removing the manual quality menu. This profile is reversible and does not alter
an existing yt-rs installation. It does not force GPU decoding. No mobile frame
rate, live login, or third-party playback compatibility is implied by packaging.

## Install on Debian 13 arm64

```sh
sudo apt install './cheip-tube-browse_0.2.0~alpha1+yt-rs1.1.0_arm64.deb'
cheip-tube-browse
```

GNOME also shows **Cheip Tube Browse**. If the Cheip shell has a curated app list
and the tile is absent, open it from Console. This does not flash or modify the
system image. Use a desktop session with an unlocked Secret Service keyring
for sign-in. Start signed out, then select Sign in and enter the displayed code
on Google's device authorization page yourself. The upstream identifies as
“YouTube on TV”; check that consent screen and do not share the code, your
password, or any tokens. App settings and account identity use a separate
Cheip profile. You can sign out inside the app or revoke consent in Google Account.
YouTube may limit third-party playback or sign-in, and can delay the start while
it holds the stream. No guarantee against every ad or in-video sponsorship.

## Build and first test

Run `./build-deb.sh ./dist` on Debian with curl, binutils and dpkg. The script
checks the published ARM64 artifact against its pinned SHA-256 and repackages
only the expected executable and license. It does not run the downloaded program.
First test the same clip at 480p under GNOME, then in Cheip, and check audio,
touch controls and dropped frames; only then test sign-in with a test account.
