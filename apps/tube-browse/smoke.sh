#!/bin/sh
# Validate first launch and repeat launch without executing the upstream app.
set -eu
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
export HOME="$work/home"
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
mkdir -p "$HOME" "$work/lib"
sed "s@^lib=/usr/lib/cheip-tube-browse\$@lib='$work/lib'@" cheip-tube-browse > "$work/launch"
cp default-settings.json phone.lua "$work/lib"
cat > "$work/lib/yt-rs" <<'EOM'
#!/bin/sh
test "$YT_RS_APP_ID" = io.cheip.TubeBrowse
test "$YT_RS_CONFIG_DIR" = "$HOME/.config/cheip-tube-browse"
test "$YT_RS_DATA_DIR" = "$HOME/.local/share/cheip-tube-browse"
test "$YT_RS_CACHE_DIR" = "$HOME/.cache/cheip-tube-browse"
test "$1" = test-flag
EOM
chmod 755 "$work/lib/yt-rs"
sh "$work/launch" test-flag
cmp default-settings.json "$HOME/.config/cheip-tube-browse/settings.json"
cmp phone.lua "$HOME/.config/cheip-tube-browse/plugins/cheip-sirius/init.lua"
printf '%s\n' '{"autoplay":true}' > "$HOME/.config/cheip-tube-browse/settings.json"
sh "$work/launch" test-flag
grep -Fxq '{"autoplay":true}' "$HOME/.config/cheip-tube-browse/settings.json"
printf '%s\n' 'PASS: isolated profile, assets seeded, existing user settings retained.'
