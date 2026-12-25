# GStreamer PipeWire Raspberry Pi

Minimal ARM64 GStreamer image for Raspberry Pi audio pipelines. It sends audio to **PipeWire running on the Raspberry Pi host** through `pipewire-pulse`'s PulseAudio-compatible Unix socket. The container does not run a second PipeWire server and does not need direct ALSA hardware access for this mode.

## Pull image

```bash
docker pull ghcr.io/sektikuswantoro/gstreamer-pipewire-raspberry:trixie
```

The GitHub Actions workflow publishes `linux/arm64` tags `trixie` and `latest` to GHCR.

## Included audio elements

- Debian Trixie slim and GStreamer 1.26.x (Debian package version)
- `pulsesink` for PulseAudio protocol output to host `pipewire-pulse`
- `audioconvert`, `audioresample`, `volume`
- `equalizer-10bands`, `audiodynamic`, `audioamplify`
- RTP/UDP and Opus elements included by Debian's GStreamer good/base packages

This image is audio-focused. It is not intended as a full video codec stack. Check any extra element required by your pipeline with `gst-inspect-1.0 <element>`.

## Raspberry Pi host requirements

Install and start PipeWire's PulseAudio compatibility service on the host. Replace UID `1000` if needed.

```bash
sudo apt update
sudo apt install -y pipewire pipewire-pulse wireplumber
systemctl --user enable --now pipewire pipewire-pulse wireplumber
test -S /run/user/1000/pulse/native && echo "PipeWire Pulse socket ready"
```

For Raspberry Pi OS Lite/headless, enable lingering:

```bash
sudo loginctl enable-linger "$USER"
```

## Test a local audio file

```bash
docker run --rm   --user 1000:1000   -e PULSE_SERVER=unix:/tmp/pulse/native   -v /run/user/1000/pulse/native:/tmp/pulse/native   -v "$PWD:/audio:ro"   ghcr.io/sektikuswantoro/gstreamer-pipewire-raspberry:trixie   gst-launch-1.0 -v filesrc location=/audio/test.mp3 ! decodebin ! audioconvert ! audioresample ! pulsesink
```

The file must exist at `./test.mp3`. `decodebin` uses available GStreamer decoders; add a codec plugin package in a custom build if your format is unsupported.

## RTP Opus receiver example

```bash
docker run --rm   --network host   --user 1000:1000   -e PULSE_SERVER=unix:/tmp/pulse/native   -v /run/user/1000/pulse/native:/tmp/pulse/native   ghcr.io/sektikuswantoro/gstreamer-pipewire-raspberry:trixie   gst-launch-1.0 -v     udpsrc port=5000 caps="application/x-rtp,media=audio,encoding-name=OPUS,payload=97,clock-rate=48000" !     rtpjitterbuffer latency=150 ! rtpopusdepay ! opusdec !     audioconvert ! audioresample ! pulsesink sync=false
```

## Docker Compose example

```yaml
services:
  gstreamer-speaker:
    image: ghcr.io/sektikuswantoro/gstreamer-pipewire-raspberry:trixie
    container_name: gstreamer-speaker
    restart: unless-stopped
    network_mode: host
    user: "1000:1000"
    environment:
      PULSE_SERVER: unix:/tmp/pulse/native
    volumes:
      - /run/user/1000/pulse/native:/tmp/pulse/native
    command: >-
      gst-launch-1.0 -v
      udpsrc port=5000 caps="application/x-rtp,media=audio,encoding-name=OPUS,payload=97,clock-rate=48000" !
      rtpjitterbuffer latency=150 ! rtpopusdepay ! opusdec !
      audioconvert ! audioresample ! pulsesink sync=false
```

The socket must exist on the host before the container starts. The process UID should match the socket-owning host user. `/dev/snd` is not required for PulseAudio-socket output.

## Troubleshooting

- **`no element pulsesink`:** inspect `gstreamer1.0-pulseaudio` and `libpulse0` inside the image.
- **Cannot connect to PulseAudio:** verify `pipewire-pulse` is active and both `PULSE_SERVER` and the mount target point to `/tmp/pulse/native`.
- **No sound:** check the host's default PipeWire sink with `wpctl status` or `pactl info`.
- **Pipeline element missing:** run `gst-inspect-1.0 <element>` inside the image; not every codec/plugin is included in an audio-focused image.

## Build locally

```bash
docker build -t local/gstreamer-pipewire-raspberry:trixie .
```

GitHub Actions builds ARM64 and pushes `trixie` and `latest` tags to GHCR on every push to `main`.
