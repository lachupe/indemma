# syntax=docker/dockerfile:1
FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09 AS certificates
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends ca-certificates

FROM ghcr.io/lachupe/indemma-builder:linux-qt6.12.0@sha256:7e91016a9bc29da636f14267e273c8631f7a733690003a3523c234a7bb79ef4f AS qt

FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09 AS system
LABEL org.opencontainers.image.source="https://github.com/lachupe/indemma"
ARG SNAPSHOT=20261230T000000Z
COPY --from=certificates /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY apt.list /opt/indemma/apt.list
RUN printf 'Types: deb\nURIs: https://snapshot.ubuntu.com/ubuntu/%s\nSuites: noble noble-updates noble-security\nComponents: main universe\nSigned-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n' "$SNAPSHOT" > /etc/apt/sources.list.d/ubuntu.sources \
    && apt-get update -qq \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends --allow-downgrades $(cat /opt/indemma/apt.list) \
    && rm -rf /var/lib/apt/lists/* \
    && locale-gen en_US.UTF-8 \
    && ln -s /etc/vulkan/icd.d/nvidia_icd.json /usr/share/vulkan/icd.d/nvidia_icd.json

FROM system AS bubblewrap
ADD --checksum=sha256:0e85c8702248b8dd64144f594147553650cdd0e4c951690345faace79c217c4d https://github.com/containers/bubblewrap/releases/download/v0.13.1/bubblewrap-0.13.1.tar.xz /opt/bubblewrap.tar.xz
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends meson libcap-dev \
    && tar xJf /opt/bubblewrap.tar.xz -C /opt \
    && meson setup --prefix=/usr/local --buildtype=release -Dman=disabled -Dtests=false /opt/bubblewrap-0.13.1/build /opt/bubblewrap-0.13.1 \
    && meson install -C /opt/bubblewrap-0.13.1/build

FROM system
COPY --from=bubblewrap /usr/local/bin/bwrap /usr/local/bin/bwrap
ADD --checksum=sha256:5fb0ad8fb10728de5e0edc7d70b816263cbeed6760cea9d0bcd9846fd2039589 https://github.com/astral-sh/python-build-standalone/releases/download/20261201/cpython-3.14.10%2B20261201-x86_64-unknown-linux-gnu-install_only_stripped.tar.gz /opt/python.tar.gz
COPY python.lock /opt/indemma/python.lock
RUN tar xzf /opt/python.tar.gz -C /opt && rm /opt/python.tar.gz \
    && /opt/python/bin/python3 -m pip install -q --no-cache-dir --no-deps --require-hashes --only-binary=:all: -r /opt/indemma/python.lock
COPY pins.py /opt/python/lib/python3.14/sitecustomize.py

COPY --from=qt /opt/qt /opt/qt
COPY --from=qt /opt/godot-cpp /opt/godot-cpp
COPY --from=qt /usr/include/immer /usr/include/immer
RUN touch /opt/godot-cpp/.gdignore && chmod a+w /opt/godot-cpp/.gdignore

ADD --checksum=sha256:cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4 https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip /opt/godot.zip
RUN mkdir -p /opt/godot && unzip -q /opt/godot.zip -d /opt/godot && rm /opt/godot.zip

ENV PATH=/opt/python/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    LANG=en_US.UTF-8 \
    GODOT_BIN=/opt/godot/Godot_v4.7.2-stable_linux.x86_64 \
    GODOT_CPP_DIR=/opt/godot-cpp \
    CMAKE_PREFIX_PATH=/opt/qt \
    NVIDIA_DRIVER_CAPABILITIES=all
RUN for name in PATH LANG GODOT_BIN GODOT_CPP_DIR CMAKE_PREFIX_PATH; do printf '%s="%s"\n' "$name" "$(printenv "$name")"; done > /etc/environment
COPY fingerprint.py fingerprint.json start_check.py /opt/indemma/
ARG IMAGE_NAME=unnamed
RUN echo "$IMAGE_NAME" > /opt/indemma/name
CMD ["bash"]
