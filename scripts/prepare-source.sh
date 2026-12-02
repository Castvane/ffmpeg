#!/bin/sh
set -eu

version=${1:-9.1}
case "$version" in
    9.1) sha=1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433 ;;
    *) echo "Unsupported FFmpeg version: $version" >&2; exit 1 ;;
esac
repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
archive="ffmpeg-$version.tar.xz"
curl --fail --silent --show-error --location --retry 3 "https://ffmpeg.org/releases/$archive" -o "$archive"
printf '%s  %s\n' "$sha" "$archive" | sha256sum -c -
tar -xJf "$archive"
cd "ffmpeg-$version"
if [ "${2:-}" = musl ]; then
    patch --batch --forward --fuzz=0 -p1 < "$repo/contrib/posix-ioctl.patch"
fi
for name in ffmpeg-jsonstats ffmpeg-hls ffmpeg-playout; do
    patch --batch --forward --fuzz=0 -p1 < "$repo/contrib/$name.patch"
done
