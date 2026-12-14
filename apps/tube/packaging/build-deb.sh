#!/bin/sh
# Build on Linux; rustup target add aarch64-unknown-linux-musl first.
set -eu
umask 022
cd "$(dirname "$0")/.."
out="${1:-$PWD/dist}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
target=aarch64-unknown-linux-musl
# Use the Rust toolchain's native cross linker with its bundled musl target.
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=rust-lld
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$PWD/target}"
cargo build --locked --release --target "$target"
pkg=$(mktemp -d)
chmod 0755 "$pkg"
trap 'rm -rf "$pkg"' EXIT HUP INT TERM
install -m 0644 -D packaging/cheip-tube.control "$pkg/DEBIAN/control"
install -m 0755 -D "$CARGO_TARGET_DIR/$target/release/cheip-tube" "$pkg/usr/bin/cheip-tube"
install -m 0644 -D packaging/io.cheip.Tube.desktop "$pkg/usr/share/applications/io.cheip.Tube.desktop"
install -m 0644 -D README.md "$pkg/usr/share/doc/cheip-tube/README.md"
install -m 0644 -D ../../LICENSE "$pkg/usr/share/doc/cheip-tube/copyright"
dpkg-deb --root-owner-group --build "$pkg" "$out/cheip-tube_0.1.0~alpha1_arm64.deb"
