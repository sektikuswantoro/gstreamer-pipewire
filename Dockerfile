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
