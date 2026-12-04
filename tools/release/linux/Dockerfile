# The Linux builder of the release's native libraries (FEAT.418, ADR 0182): Ubuntu 22.04, so the libraries need glibc
# 2.35 or newer and run on the Linux systems of the last few years; Qt 6 Core built static with nothing the core does
# not use (no GUI, ICU, glib or D-Bus), so mume_core carries its Qt inside and the release ships no Qt files; godot-cpp
# and the headers MMapper's core takes from the system (glm, immer). tools/release/native.sh builds and runs it.
FROM ubuntu:22.04
LABEL org.opencontainers.image.source="https://github.com/lachupe/indemma"
ARG QT_VERSION=6.12.0
ARG GODOT_CPP=10.0.0-stable
ARG JOBS=4
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends build-essential g++-12 gcc-12 python3-pip ninja-build \
      python3 git perl xz-utils curl ca-certificates pkg-config zlib1g-dev libglm-dev \
    && rm -rf /var/lib/apt/lists/* \
    && pip3 install --no-cache-dir 'cmake>=3.25,<4'
ENV CC=gcc-12 CXX=g++-12
RUN curl -fsSL "https://github.com/arximboldi/immer/archive/v0.8.1.tar.gz" | tar xz -C /tmp \
    && cp -r /tmp/immer-0.8.1/immer /usr/include/ && rm -rf /tmp/immer-0.8.1
RUN git clone --depth 1 --branch "$GODOT_CPP" https://github.com/godotengine/godot-cpp /opt/godot-cpp
RUN series="${QT_VERSION%.*}" \
    && curl -fsSL "https://download.qt.io/official_releases/qt/$series/$QT_VERSION/submodules/qtbase-everywhere-src-$QT_VERSION.tar.xz" \
       | tar xJ -C /tmp \
    && cd "/tmp/qtbase-everywhere-src-$QT_VERSION" \
    && ./configure -static -release -prefix /opt/qt -nomake examples -nomake tests \
       -no-gui -no-widgets -no-dbus -no-icu -no-glib -no-opengl -no-openssl -qt-pcre -system-zlib \
       -- -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    && cmake --build . --parallel "${JOBS:-4}" && cmake --install . \
    && cd / && rm -rf "/tmp/qtbase-everywhere-src-$QT_VERSION"
