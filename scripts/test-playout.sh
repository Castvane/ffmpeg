#!/bin/sh
set -eu

ffmpeg=${1:-ffmpeg}
ffprobe=${2:-ffprobe}
case "${3:-mpeg2video}" in
    mpeg2video) codec=mpeg2video; set -- -c:v mpeg2video ;;
    h264) codec=h264; set -- -c:v libx264 -preset ultrafast ;;
    *) echo "Unsupported test codec" >&2; exit 2 ;;
esac
work=$(mktemp -d)
pid=
cleanup() {
    if [ -n "$pid" ]; then
        kill -TERM "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
mkdir "$work/control"
for pattern in 'testsrc2=s=96x64:r=10' 'color=blue:s=96x64:r=10' 'testsrc2=s=128x64:r=10'; do
    case "$pattern" in testsrc2*s=96*) name=first;; color*) name=second;; *) name=incompatible;; esac
    "$ffmpeg" -hide_banner -loglevel error -f lavfi -i "$pattern" -t 3 -threads 1 \
        "$@" -g 5 -bf 0 -f mpegts "$work/$name.ts" >"$work/generate.log" 2>&1 || {
            cat "$work/generate.log" >&2
            exit 1
        }
done

"$ffmpeg" -hide_banner -loglevel info -re -f castvane_playout -playout_control "$work/control" \
    -i "$work/first.ts" -c copy -f mpegts "$work/result.ts" >"$work/log" 2>&1 &
pid=$!

expect() {
    text=$1
    tries=0
    until grep -Fq "$text" "$work/control/status" 2>/dev/null; do
        tries=$((tries+1))
        if [ "$tries" -ge 120 ] || ! kill -0 "$pid" 2>/dev/null; then
            cat "$work/control/status" "$work/log" >&2
            exit 1
        fi
        sleep 0.1
    done
}
send() {
    printf '%s\n%s\n' "$1" "$2" > "$work/control/command.new"
    mv "$work/control/command.new" "$work/control/command"
}
expect '"state":"running"'
send 1 "$work/incompatible.ts"
expect '"result":"incompatible"'
send 2 "$work/second.ts"
expect '"generation":2,"applied":2'
send 3 ""
expect '"generation":3,"applied":3'
tries=0
until [ -s "$work/control/keyframe.mkv" ]; do
    tries=$((tries+1))
    if [ "$tries" -ge 60 ] || ! kill -0 "$pid" 2>/dev/null; then
        cat "$work/control/status" "$work/log" >&2
        exit 1
    fi
    sleep 0.1
done
"$ffprobe" -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 \
    "$work/control/keyframe.mkv" | grep -q "$codec"
sleep 1
kill -TERM "$pid"
wait "$pid" || test "$?" -eq 255
pid=
"$ffprobe" -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 \
    "$work/result.ts" | grep -q "$codec"
grep -q 'ffmpeg.inputs:' "$work/log"
grep -q 'ffmpeg.progress:' "$work/log"
if grep -i 'non.monoton' "$work/log"; then
    exit 1
fi
printf '%s\n' 'Playout switch, reopen, incompatible input, keyframe and telemetry passed.'
