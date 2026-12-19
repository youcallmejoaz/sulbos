# SulbOS image. Phase 1: still nearly stock (base, health checks, single update path).
# See docs/SPEC.md section 6.1 and DECISIONS.md D-001.

# The base lives in one build argument so it can be swapped if Universal Blue retires it (D-001).
# Pinned to the Fedora 45 tag plus digest, checked on 18 Dec 2026. Renovate keeps the digest current.
ARG BASE_IMAGE="ghcr.io/ublue-os/kinoite-main:45@sha256:08cc3f3e053c2a045bb4da417708f555df7d22953d66d81ab329038aae274902"

# Build scripts, files and sources, mounted where needed and never copied into the final image.
# Each step on the full base costs minutes (every layer copies the whole system), so every stage
# below is a single RUN with its inputs mounted, and the final image is one RUN.
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files
COPY components /components

# Our native components, compiled against the exact Plasma, KDE Frameworks and Qt
# of the base (spec 6.1). If they do not compile, the build fails and nothing ships.
FROM ${BASE_IMAGE} AS components
RUN --mount=type=bind,from=ctx,source=/components,target=/src \
    --mount=type=cache,dst=/var/cache \
    dnf5 install -y cmake extra-cmake-modules gcc-c++ \
        qt6-qtbase-devel qt6-qtdeclarative-devel \
        kf6-kcmutils-devel kf6-ki18n-devel kf6-kcoreaddons-devel && \
    cmake -S /src/updater -B /build/updater -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF && \
    cmake --build /build/updater -j"$(nproc)" && \
    DESTDIR=/out cmake --install /build/updater && \
    cmake -S /src/tabletinput -B /build/tabletinput -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release && \
    cmake --build /build/tabletinput -j"$(nproc)" && \
    DESTDIR=/out cmake --install /build/tabletinput

# KWin effect for rounded window corners on all four sides (spec 7.1, D-011), built against
# the base's exact KWin. If it stops compiling on a new Plasma, the build fails and nothing ships.
FROM ${BASE_IMAGE} AS effects
RUN --mount=type=bind,from=ctx,source=/,target=/ctx --mount=type=cache,dst=/var/cache /ctx/rounded-corners.sh

# Darkly widget style for frosted app sidebars (D-034), built against the base's exact Qt and KF6.
FROM ${BASE_IMAGE} AS style
RUN --mount=type=bind,from=ctx,source=/,target=/ctx --mount=type=cache,dst=/var/cache /ctx/darkly.sh

# Small, fail-loud patches to stock Plasma files (D-033): the phone-style lock screen layout.
FROM ${BASE_IMAGE} AS patches
RUN --mount=type=bind,from=ctx,source=/,target=/ctx --mount=type=cache,dst=/var/cache \
    PATCH_DIR=/ctx/patches /ctx/patches.sh

# Base icon theme from a pinned commit, Apple look-alikes removed (spec 7.7, D-011)
FROM ${BASE_IMAGE} AS icons
RUN --mount=type=bind,from=ctx,source=/,target=/ctx --mount=type=cache,dst=/var/cache \
    (command -v git >/dev/null || dnf5 install -y git-core) && /ctx/icons.sh

# The image: one step that adds the built parts and runs the build script.
FROM ${BASE_IMAGE}
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=components,source=/out,target=/parts/components \
    --mount=type=bind,from=icons,source=/out,target=/parts/icons \
    --mount=type=bind,from=effects,source=/out,target=/parts/effects \
    --mount=type=bind,from=patches,source=/out,target=/parts/patches \
    --mount=type=bind,from=style,source=/out,target=/parts/style \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    for p in components icons effects patches style; do cp -a "/parts/$p/usr/." /usr/; done && \
    /ctx/build.sh

# Verify the final image (spec section 12, gate 1)
RUN bootc container lint
