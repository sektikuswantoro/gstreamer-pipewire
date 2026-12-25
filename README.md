# GStreamer PipeWire Docker Image

Custom GStreamer Docker image dengan dukungan PipeWire/PulseAudio untuk Raspberry Pi ARM64.

## Fitur

- **Base**: Debian Trixie Slim
- **GStreamer**: 1.26.2 dengan plugin lengkap (base, good, bad, ugly)
- **Audio Output**: PulseAudio/PipeWire native support via `pulsesink`
- **Architecture**: ARM64/aarch64 (Raspberry Pi 4/5)
- **Size**: ~900 MB

## Plugin GStreamer Tersedia

### Audio
- `pulsesink`, `alsasink` - Audio output
- `opusdec`, `opusenc` - Opus codec
- `audiodynamic` - Dynamic range compression
- `audioamplify` - Audio amplification
- `equalizer-10bands` - 10-band graphic equalizer
- `audioconvert`, `audioresample` - Audio format conversion

### Network
- `udpsrc`, `udpsink` - UDP streaming
- `rtpjitterbuffer` - RTP jitter buffer
- `rtpopusdepay`, `rtpopuspay` - RTP Opus payloader/depayloader

### Video (tersedia tapi tidak teroptimasi untuk Pi)
- H.264, H.265, VP8, VP9, AV1 decoders

## Quick Start

### Pull dari GHCR

```bash
docker pull ghcr.io/sektikuswantoro/gstreamer-pipewire:trixie
```

### Build Lokal

```bash
docker build -t gstreamer-pipewire:trixie .
```

### Jalankan Container

```bash
docker run -d \
  --name gstreamer-speaker \
  --net=host \
  --user 1000:1000 \
  --device /dev/snd:/dev/snd \
  -e PULSE_SERVER=unix:/run/user/1000/pulse/native \
  -v /run/user/1000/pulse:/run/user/1000/pulse \
  -v /etc/machine-id:/etc/machine-id:ro \
  --restart unless-stopped \
  ghcr.io/sektikuswantoro/gstreamer-pipewire:trixie \
  gst-launch-1.0 -v \
    udpsrc port=5000 ! \
    application/x-rtp,media=audio,encoding-name=OPUS,payload=97,clock-rate=48000 ! \
    rtpjitterbuffer latency=150 ! \
    rtpopusdepay ! \
    opusdec ! \
    audioconvert ! \
    pulsesink sync=false
```

## Docker Compose

```yaml
services:
  speaker:
    image: ghcr.io/sektikuswantoro/gstreamer-pipewire:trixie
    container_name: gstreamer-speaker
    restart: unless-stopped
    network_mode: host
    user: "1000:1000"
    
    devices:
      - /dev/snd:/dev/snd
    
    environment:
      - GST_DEBUG=1
      - PULSE_SERVER=unix:/run/user/1000/pulse/native
    
    volumes:
      - /run/user/1000/pulse:/run/user/1000/pulse
      - /etc/machine-id:/etc/machine-id:ro
    
    command: >
      gst-launch-1.0 -v 
      udpsrc port=5000 caps="application/x-rtp,media=audio,encoding-name=OPUS,payload=97,clock-rate=48000" ! 
      rtpjitterbuffer latency=150 drop-on-latency=false ! 
      rtpopusdepay ! 
      opusdec ! 
      audioconvert ! 
      audioresample ! 
      pulsesink sync=false
```

Deploy dengan:

```bash
docker compose up -d
```

## Use Cases

### 1. RTP Audio Streaming Receiver

Terima stream audio UDP RTP dari sumber lain dan play melalui speaker lokal:

```bash
gst-launch-1.0 -v \
  udpsrc port=5000 caps="application/x-rtp,media=audio,encoding-name=OPUS,payload=97,clock-rate=48000" ! \
  rtpjitterbuffer latency=150 ! \
  rtpopusdepay ! \
  opusdec ! \
  audioconvert ! \
  pulsesink sync=false
```

### 2. Audio Processing Pipeline

Stream dengan audio processing (compressor, amplify, EQ):

```bash
gst-launch-1.0 -v \
  udpsrc port=5000 caps="application/x-rtp,media=audio,encoding-name=OPUS,payload=97,clock-rate=48000" ! \
  rtpjitterbuffer latency=150 ! \
  rtpopusdepay ! \
  opusdec ! \
  queue max-size-time=100000000 ! \
  audioconvert ! \
  audioresample ! \
  audiodynamic mode=compressor threshold=0.2 ratio=1.5 ! \
  audioamplify amplification=1.15 ! \
  equalizer-10bands band0=1.0 band1=1.5 band2=2.0 band3=1.5 band4=0.5 band5=-0.5 band6=-1.0 band7=-1.0 band8=0.0 band9=0.5 ! \
  volume volume=1.1 ! \
  pulsesink sync=false
```

### 3. File Playback

Play file audio lokal:

```bash
docker run --rm \
  --device /dev/snd:/dev/snd \
  -v /run/user/1000/pulse:/run/user/1000/pulse \
  -v /path/to/audio:/audio:ro \
  -e PULSE_SERVER=unix:/run/user/1000/pulse/native \
  ghcr.io/sektikuswantoro/gstreamer-pipewire:trixie \
  gst-launch-1.0 filesrc location=/audio/music.opus ! opusdec ! audioconvert ! pulsesink
```

## Persyaratan Host

### PipeWire (Recommended)

```bash
# Install PipeWire
sudo apt install pipewire pipewire-pulse

# Enable PipeWire user service
systemctl --user enable --now pipewire pipewire-pulse

# Verify socket exists
ls -l /run/user/$(id -u)/pulse/native
```

### PulseAudio (Alternative)

```bash
# Install PulseAudio
sudo apt install pulseaudio

# Start PulseAudio
pulseaudio --start

# Verify socket
ls -l /run/user/$(id -u)/pulse/native
```

### Device Access

User yang menjalankan container harus masuk group `audio`:

```bash
sudo usermod -aG audio $USER
```

## Troubleshooting

### Error: "no element pulsesink"

Plugin PulseAudio tidak dimuat. Verifikasi `libpulse0` terpasang di image.

### Error: "Failed to connect to PulseAudio"

- Pastikan PipeWire/PulseAudio berjalan di host
- Cek socket: `ls /run/user/$(id -u)/pulse/native`
- Restart PipeWire: `systemctl --user restart pipewire-pulse`

### Audio stuttering/crackling

Tambahkan buffer lebih besar:

```bash
queue max-size-time=200000000 ! # 200ms buffer
```

### Fontconfig warnings (aman, bisa diabaikan)

```text
Fontconfig error: No writable cache directories
```

Ini normal di container read-only. Tidak mempengaruhi audio.

## Build from Source

### Dockerfile

```dockerfile
FROM debian:trixie-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    gstreamer1.0-tools \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-ugly \
    gstreamer1.0-pulseaudio \
    gstreamer1.0-alsa \
    libpulse0 \
    && rm -rf /var/lib/apt/lists/*

USER 1000:1000
ENV PULSE_SERVER=unix:/run/user/1000/pulse/native
```

### Local Build

```bash
docker build -t gstreamer-pipewire:trixie .
```

### Multi-platform Build (amd64 + arm64)

```bash
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t ghcr.io/sektikuswantoro/gstreamer-pipewire:trixie \
  --push .
```

## GitHub Actions CI/CD

Workflow otomatis build dan push ke GHCR saat push ke `main`:

```yaml
name: Build & Push Docker Image

on:
  push:
    branches: [ "main" ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write
    
    steps:
      - name: Checkout
        uses: actions/checkout@v4
      
      - name: Set up QEMU
        uses: docker/setup-qemu-action@v3
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3
      
      - name: Log in to GHCR
        uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      
      - name: Build and Push
        uses: docker/build-push-action@v6
        with:
          context: .
          platforms: linux/arm64
          push: true
          tags: |
            ghcr.io/${{ github.repository }}:trixie
            ghcr.io/${{ github.repository }}:latest
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

## Versi

- **Debian**: Trixie (testing/13)
- **GStreamer**: 1.26.2
- **Image Tag**: `trixie`, `latest`

## Lisensi

MIT License

## Contributing

Pull requests welcome! Untuk perubahan besar, buka issue terlebih dahulu.

## Resources

- [GStreamer Documentation](https://gstreamer.freedesktop.org/documentation/)
- [PipeWire Wiki](https://gitlab.freedesktop.org/pipewire/pipewire/-/wikis/home)
- [Debian Trixie Packages](https://packages.debian.org/trixie/)
