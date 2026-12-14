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
managed="$HOME/.config/cheip-tube-browse/plugins/cheip-sirius-hd/init.lua"
test -L "$managed"
cmp phone.lua "$managed"
legacy="$HOME/.config/cheip-tube-browse/plugins/cheip-sirius/init.lua"
mkdir -p "${legacy%/*}"
if git show 27d2ab4:apps/tube-browse/phone.lua > "$work/legacy.lua" 2>/dev/null; then
    cp "$work/legacy.lua" "$legacy"
    sh "$work/launch" test-flag
    test ! -e "$legacy"
    cmp "$work/legacy.lua" "$legacy".alpha1.*
fi
printf '%s\n' '-- user changes' > "$legacy"
printf '%s\n' '{"autoplay":true}' > "$HOME/.config/cheip-tube-browse/settings.json"
sh "$work/launch" test-flag 2>"$work/warning"
grep -q "Custom 0.2" "$work/warning"
grep -Fxq -- "-- user changes" "$legacy"
grep -Fxq '{"autoplay":true}' "$HOME/.config/cheip-tube-browse/settings.json"
printf '%s\n' 'PASS: isolated profile, assets seeded, existing user settings retained.'
