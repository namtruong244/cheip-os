#!/bin/sh
# Verify the CLI and GTK dialog handoff with local test doubles. No network.
set -eu
bin=${1:-./target/release/cheip-tube}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export TUBE_TRACE="$tmp/mpv-args"
cat > "$tmp/mpv" <<'EOM'
#!/bin/sh
printf '%s\n' "$@" > "$TUBE_TRACE"
exit "${TUBE_TEST_MPV_STATUS:-0}"
EOM
cat > "$tmp/zenity" <<'EOM'
#!/bin/sh
case "$1" in
    --entry)
        if [ "${TUBE_TEST_CANCEL:-0}" = 1 ]; then exit 1; fi
        printf '%s\n' 'https://youtu.be/AbcDef123_-?si=ignored'
        ;;
    --error) exit 0 ;;
    *) exit 99 ;;
esac
EOM
chmod +x "$tmp/mpv" "$tmp/zenity"
export PATH="$tmp:$PATH"
"$bin"
grep -Fxq 'https://www.youtube.com/watch?v=AbcDef123_-' "$TUBE_TRACE"
grep -q -- 'height<=480' "$TUBE_TRACE"
"$bin" --720p --software-output 'https://m.youtube.com/watch?v=AbcDef123_-&list=ignored'
grep -q -- 'height<=720' "$TUBE_TRACE"
grep -Fxq -- '--vo=wlshm' "$TUBE_TRACE"
rm -f "$TUBE_TRACE"
TUBE_TEST_CANCEL=1 "$bin"
test ! -e "$TUBE_TRACE"
if "$bin" 'https://www.youtube.com.example/watch?v=AbcDef123_-' 2>"$tmp/error"; then exit 1; fi
test ! -e "$TUBE_TRACE"
if TUBE_TEST_MPV_STATUS=2 "$bin" 'https://youtu.be/AbcDef123_-' 2>"$tmp/error"; then exit 1; fi
grep -q 'Video did not open' "$tmp/error"
printf '%s\n' 'PASS: GUI and CLI handoff, quality cap, cancellation, rejected host and playback error.'
