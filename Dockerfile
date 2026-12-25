FROM debian:trixie-slim

# Install hanya plugin audio essentials
RUN apt-get update && apt-get install -y --no-install-recommends \
    gstreamer1.0-tools \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-pulseaudio \
    libpulse0 \
    && rm -rf /var/lib/apt/lists/*

# Hapus plugin tidak terpakai (video, GUI, codec besar)
RUN cd /usr/lib/aarch64-linux-gnu/gstreamer-1.0 && \
    rm -f libgstx*.so libgstgtk*.so libgstgl*.so \
          libgstdv*.so libgstvpx*.so \
          libgstlibav*.so libgstv4l*.so libgstximagesrc*.so \
          libgstqt*.so libgstde265*.so libgstopenjpeg*.so \
          libgstcacasink.so libgstaasink.so

# Hapus docs, man, locales (hemat ~60MB)
RUN rm -rf /usr/share/doc /usr/share/man /usr/share/locale \
           /usr/share/icons /usr/share/fonts /usr/share/pixmaps

USER 1000:1000
ENV PULSE_SERVER=unix:/run/user/1000/pulse/native
