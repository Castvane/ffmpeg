#!/bin/sh
set -eu

ffmpeg=${1:-ffmpeg}
ffprobe=${2:-ffprobe}
port=${3:-19565}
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
address="srt://127.0.0.1:$port"
crypto='passphrase=castvane-local-fixture&pbkeylen=16&enforced_encryption=1'
"$ffmpeg" -v error -f lavfi -i testsrc2=s=96x64:r=10 -t 3 -threads 1 \
    -c:v mpeg2video -g 5 -bf 0 -f mpegts "$work/source.ts"
timeout 20 "$ffmpeg" -v error -i "$address?mode=listener&$crypto" -c copy \
    -t 1 -f mpegts "$work/result.ts" >"$work/recv.log" 2>&1 &
pid=$!
sleep 0.3
if ! timeout 16 "$ffmpeg" -v error -re -i "$work/source.ts" -c copy \
    -f mpegts "$address?mode=caller&$crypto" >"$work/send.log" 2>&1 ||
    ! wait "$pid"; then
    cat "$work/send.log" "$work/recv.log" >&2
    exit 1
fi
pid=
"$ffprobe" -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 \
    "$work/result.ts" | grep -q mpeg2video
printf '%s\n' 'Encrypted SRT transport passed.'
