# The Windows builder of the release's native libraries (FEAT.418 R5a, ADR 0178, ADR 0182): band_body.dll,
# gag_index.dll and mume_core.dll for windows.x86_64, cross-compiled with MinGW-w64 on Linux. Qt 6 Core is built static
# for MinGW with the same reduced configure as the Linux builder (no GUI, widgets, ICU, glib, D-Bus, OpenGL or
# OpenSSL), so mume_core.dll carries its Qt inside and the release ships no Qt6Core.dll. tools/release/native.sh
# --platform=windows builds and runs it.
#
# Ubuntu 24.04, not 22.04 as for Linux: a DLL does not depend on the builder's C library, and 22.04's MinGW is gcc 10
# (not tried; likely too old for Qt 6.12 and the core's C++20), 24.04's gcc 13. The posix thread model (the *-posix
# compilers), so std::thread and friends come from winpthread, which the link takes static (-static), like libgcc and
# libstdc++.
#
# A Qt cross build needs host Qt tools (moc, rcc, ...) of the same version: stage `host` builds a host qtbase for them
# and the cross configure points at it with -qt-host-path, as Qt documents.
#
# zlib: MinGW's static libz.a (libz-mingw-w64-dev), for Qt (-system-zlib) and MMapper's core alike, so one zlib is in
# mume_core.dll. The package's import library libz.dll.a is deleted, so nothing can link zlib1.dll by accident;
# zlib1.dll itself stays only because MMapper's external/zlib/CMakeLists.txt refuses a Windows build without one to
# copy into its build folder (it is not linked, and the release does not ship it).
FROM ubuntu:24.04 AS base
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends build-essential cmake ninja-build python3 git perl \
      xz-utils curl ca-certificates pkg-config \
      gcc-mingw-w64-x86-64-posix g++-mingw-w64-x86-64-posix binutils-mingw-w64-x86-64 libz-mingw-w64-dev libglm-dev \
    && rm -rf /var/lib/apt/lists/*
ARG QT_VERSION=6.12.0
RUN series="${QT_VERSION%.*}" \
    && curl -fsSL "https://download.qt.io/official_releases/qt/$series/$QT_VERSION/submodules/qtbase-everywhere-src-$QT_VERSION.tar.xz" \
       | tar xJ -C /opt && mv "/opt/qtbase-everywhere-src-$QT_VERSION" /opt/qtbase-src

# Host Qt: only its tools are used (moc, rcc, syncqt, ...), built the same reduced way.
FROM base AS host
ARG JOBS=4
RUN mkdir /tmp/qt-host && cd /tmp/qt-host \
    && /opt/qtbase-src/configure -release -prefix /opt/qt-host -nomake examples -nomake tests \
       -no-gui -no-widgets -no-dbus -no-icu -no-glib -no-opengl -no-openssl -qt-pcre -qt-zlib \
    && cmake --build . --parallel "${JOBS:-4}" && cmake --install . \
    && cd / && rm -rf /tmp/qt-host

FROM base
LABEL org.opencontainers.image.source="https://github.com/lachupe/indemma"
ARG GODOT_CPP=10.0.0-stable
ARG JOBS=4
ENV MINGW=/usr/x86_64-w64-mingw32
RUN rm -f "$MINGW/lib/libz.dll.a" \
    && cp -r /usr/include/glm "$MINGW/include/" \
    && curl -fsSL "https://github.com/arximboldi/immer/archive/v0.8.1.tar.gz" | tar xz -C /tmp \
    && cp -r /tmp/immer-0.8.1/immer "$MINGW/include/" && rm -rf /tmp/immer-0.8.1
COPY mingw-w64-x86_64.cmake /opt/mingw-w64-x86_64.cmake
RUN git clone --depth 1 --branch "$GODOT_CPP" https://github.com/godotengine/godot-cpp /opt/godot-cpp
COPY --from=host /opt/qt-host /opt/qt-host
RUN mkdir /tmp/qt && cd /tmp/qt \
    && /opt/qtbase-src/configure -static -static-runtime -release -prefix /opt/qt -qt-host-path /opt/qt-host \
       -nomake examples -nomake tests \
       -no-gui -no-widgets -no-dbus -no-icu -no-glib -no-opengl -no-openssl -qt-pcre -system-zlib \
       -- -DCMAKE_TOOLCHAIN_FILE=/opt/mingw-w64-x86_64.cmake \
    && cmake --build . --parallel "${JOBS:-4}" && cmake --install . \
    && cd / && rm -rf /tmp/qt /opt/qtbase-src
