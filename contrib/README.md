# FFmpeg patches

The Dockerfiles download FFmpeg source and apply these patches before running `configure`.

| Patch | Behavior |
| --- | --- |
| [`ffmpeg-hls.patch`](ffmpeg-hls.patch) | Estimates bandwidth for HLS master playlists and logs a variant-to-stream map as `hls.streammap:`. |
| [`ffmpeg-jsonstats.patch`](ffmpeg-jsonstats.patch) | Adds JSON input, mapping, output, and per-stream progress records to the FFmpeg CLI. |
| [`ffmpeg-playout.patch`](ffmpeg-playout.patch) | Adds the Castvane live-source demuxer and a private file-based control channel. |
| [`posix-ioctl.patch`](posix-ioctl.patch) | Defines the POSIX ioctl macro for libv4l2 where needed on musl. The Alpine and Raspberry Pi container Dockerfiles apply this patch. |

## JSON statistics

JSON statistics are enabled by default in the patched CLI. Use `-jsonstats` to enable them explicitly, or `-nojsonstats -stats` to use FFmpeg's conventional progress display.

```sh
ffmpeg -jsonstats -i input.mp4 -f null -
```

JSON records are prefixed with `ffmpeg.inputs:`, `ffmpeg.mapping:`, `ffmpeg.outputs:`, or `ffmpeg.progress:`. Strip the prefix from each matching line before parsing the JSON. Applying the patch also adds `README.PROGRESS.md` to the FFmpeg source tree with examples.

## Live playout control

`ffmpeg-playout.patch` adds the `castvane_playout` input format. The format
reopens a failed source, accepts replacement sources with compatible codecs
and stream layouts, keeps packet timestamps continuous across switches, and
publishes the latest video keyframe. It is an opt-in input format.

```sh
control=$(mktemp -d)
ffmpeg -re -f castvane_playout -playout_control "$control" -i input.ts -c copy -f mpegts output.ts
```

The controller owns a private directory for one active input. Publish a
command by atomically replacing its `command` file. The file has two
newline-terminated lines. The first is a positive, strictly increasing
decimal generation. The second is a new source address or an empty line to
reopen the active input. Addresses are limited to 2,048 bytes. Use absolute
paths for local files. The parent protocol allowlist and blocklist also
apply to FFmpeg's nested opens.

`status` is an atomically replaced JSON object. Version 1 reports the last
seen `generation`, successful `applied` generation, input `state`,
command `result`, packet and byte totals, and elapsed media time in
`time_us`. Results are `idle`, `opening`, `ok`, `invalid`,
`incompatible`, or `unavailable`. It excludes source URLs and
credentials. The optional `keyframe.mkv` contains one recent video
keyframe for supported codecs. Polling, opens, and retained files are
bounded. The demuxer requires compatible, ordered audio/video streams and
supports keyframe-aligned switching. Image-based fallback encoding and the
Restreamer-specific AVstream debug counters remain outside this interface.
