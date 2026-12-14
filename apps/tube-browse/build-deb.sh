#!/bin/sh
set -eu
umask 022
cd "$(dirname "$0")"
out="${1:-$PWD/dist}"
mkdir -p "$out"; out=$(cd "$out" && pwd)
archive=yt-rs-v1.1.0-linux-arm64
hash=a7d944bc1aca76122a9cfe16df98dd24dda555f37800e06cbf9da996fe6f8aea
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
if [ "$#" -ge 2 ]; then
    cp -- "$2" "$work/release.tar.gz"
else
    curl --fail --silent --show-error --location --proto '=https' --max-time 90 \
        "https://github.com/shinyvision/yt-rs/releases/download/v1.1.0/$archive.tar.gz" -o "$work/release.tar.gz"
fi
printf '%s  %s\n' "$hash" "$work/release.tar.gz" | sha256sum -c -
pkg="$work/pkg"
mkdir -p "$pkg/DEBIAN" "$pkg/usr/lib/cheip-tube-browse" "$pkg/usr/share/doc/cheip-tube-browse"
install -m 0644 control "$pkg/DEBIAN/control"
install -D -m 0755 cheip-tube-browse "$pkg/usr/bin/cheip-tube-browse"
install -D -m 0644 io.cheip.TubeBrowse.desktop "$pkg/usr/share/applications/io.cheip.TubeBrowse.desktop"
install -m 0644 phone.lua default-settings.json "$pkg/usr/lib/cheip-tube-browse/"
install -m 0644 README.md "$pkg/usr/share/doc/cheip-tube-browse/"
tar -xOzf "$work/release.tar.gz" "$archive/yt-rs" > "$pkg/usr/lib/cheip-tube-browse/yt-rs"
chmod 0755 "$pkg/usr/lib/cheip-tube-browse/yt-rs"
tar -xOzf "$work/release.tar.gz" "$archive/LICENSE" > "$pkg/usr/share/doc/cheip-tube-browse/copyright"
LC_ALL=C readelf -h "$pkg/usr/lib/cheip-tube-browse/yt-rs" | grep -q 'Machine:.*AArch64'
dpkg-deb --root-owner-group --build "$pkg" "$out/cheip-tube-browse_0.2.0~alpha1+yt-rs1.1.0_arm64.deb"
