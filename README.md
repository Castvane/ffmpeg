# Castvane FFmpeg

Build recipes for FFmpeg 9.1 container images for Alpine Linux, Raspberry Pi, NVIDIA CUDA, and VAAPI. The images run `ffmpeg` as their entrypoint and show the version when started without arguments.

## Container images

The publishing workflows target `ghcr.io/castvane/ffmpeg` with the following tags. Check [GitHub Actions](https://github.com/Castvane/ffmpeg/actions?query=branch%3Amain) for build and publication status.

| Variant | Image tag | Target platforms |
| --- | --- | --- |
| [Alpine 3.23](.github/workflows/build_base_alpine.yaml) | `ffmpeg9.1-alpine3.23` | `linux/amd64`, `linux/arm64`, `linux/arm/v7` |
| [Raspberry Pi on Alpine 3.23](.github/workflows/build_base_alpine-rpi.yaml) | `ffmpeg9.1-rpi-alpine3.23` | `linux/arm64`, `linux/arm/v7` |
| [CUDA 12.9.1 on Ubuntu 24.04](.github/workflows/build_base_ubuntu-cuda.yaml) | `ffmpeg9.1-cuda-ubuntu24.04-cuda12.9.1` | `linux/amd64` |
| [CUDA 13.3.0 on Ubuntu 26.04](.github/workflows/build_base_ubuntu-cuda.yaml) | `ffmpeg9.1-cuda-ubuntu26.04-cuda13.3.0` | `linux/amd64` |
| [VAAPI on Ubuntu 26.04](.github/workflows/build_base_ubuntu-vaapi.yaml) | `ffmpeg9.1-vaapi-ubuntu26.04` | `linux/amd64` |

Once the Alpine image is available to your account, check its version with:

```sh
docker run --rm ghcr.io/castvane/ffmpeg:ffmpeg9.1-alpine3.23 -version
```

The Raspberry Pi image enables V4L2 M2M on both target platforms and MMAL on `linux/arm/v7`.

## Build locally

Install Docker with Buildx, then build and check the default Alpine image:

```sh
git clone https://github.com/Castvane/ffmpeg.git
cd ffmpeg
./Build.sh default
docker run --rm castvane/ffmpeg:ffmpeg9.1-alpine3.23 -version
```

| `Build.sh` target | Build configuration |
| --- | --- |
| `default` | Alpine 3.23 for `linux/amd64` |
| `default_native` | Alpine 3.23 for the Docker builder's default platform |
| `rpi` | Raspberry Pi on Alpine 3.23, using the builder's default platform |
| `cuda12` | Ubuntu 24.04. Set `CUDA_VERSION=12.9.1` when invoking the script to match CI. |
| `cuda13` | Ubuntu 26.04. Set `CUDA_VERSION=13.3.0` when invoking the script to match CI. |
| `vaapi` | Ubuntu 26.04 for `linux/amd64` |

See the [build script](Build.sh) for image tags and the Dockerfile for each variant for its FFmpeg configuration. The [binary export workflow](.github/workflows/build_base_alpine_static.yaml) exports FFmpeg, FFprobe, and their bundled Alpine runtime libraries for each platform. Use the matching musl runtime or the container image.

## Patches

The builds include FFmpeg and FFprobe, HLS playlist bandwidth estimation, JSON stream statistics, and the Castvane live playout input. Each image build checks playout switching, keyframes, and encrypted SRT over loopback. The Alpine container builds also apply the musl V4L2 ioctl patch. See the [patch documentation](contrib/README.md) for the available log prefixes and options.

## Publishing

Pushes to `main` trigger the four container publishing workflows. You can also dispatch them from [GitHub Actions](https://github.com/Castvane/ffmpeg/actions). They authenticate to GHCR with the workflow's `GITHUB_TOKEN`. Pulling a private package requires authenticated access to that package.

For optional Docker Hub publishing, add the `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` Actions secrets and set the `PUBLISH_TO_DOCKERHUB` Actions variable to `true`. The token needs write access to `docker.io/castvane/ffmpeg`. The workflows use the same tags in both registries.

## Licensing

See [LICENSE](LICENSE) for Castvane's MIT license. FFmpeg and its dependencies have their own license terms. The recipes build FFmpeg under GPL version 3 or later and use FFmpeg’s native AAC encoder. CUDA recipes expose NVENC and NVDEC through the host driver. The builds omit the nonfree CUDA compiler option. The images carry the pinned FFmpeg release archive, build recipe, and patches under `/usr/share/castvane-ffmpeg`. Use `ffmpeg -L` and `ffmpeg -buildconf` to check the license and exact configure options.
